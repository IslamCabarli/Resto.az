<?php

namespace App\Providers;

use App\Events\PaymentSettled;
use App\Jobs\PublishKitchenOrder;
use App\Models\MenuItem;
use App\Models\Order;
use App\Models\User;
use App\Policies\MenuItemPolicy;
use App\Policies\OrderPolicy;
use App\Policies\UserPolicy;
use App\Services\Payments\FakeProvider;
use App\Services\Payments\PaymentProvider;
use App\Services\Push\LogPushProvider;
use App\Services\Push\OrderPush;
use App\Services\Push\PushProvider;
use App\Services\Sms\LogSmsSender;
use App\Services\Sms\NoneSmsProvider;
use App\Services\Sms\SmsProvider;
use App\Services\Sms\SmsSender;
use App\Support\DependencyHealth;
use App\Support\ProductionConfig;
use App\Support\SentrySignal;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Foundation\Http\Middleware\TrimStrings;
use Illuminate\Http\Request;
use Illuminate\Queue\Events\JobFailed;
use Illuminate\Queue\Events\Looping;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;
use Laravel\Sanctum\Sanctum;
use Symfony\Component\HttpKernel\Exception\ServiceUnavailableHttpException;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        $this->app->bind(PaymentProvider::class, function (): PaymentProvider {
            abort_unless(app()->environment('local', 'staging', 'testing'), 404);
            if (config('payments.provider') !== 'fake') {
                throw new ServiceUnavailableHttpException;
            }

            return new FakeProvider;
        });
        $this->app->bind(PushProvider::class, LogPushProvider::class);
        $this->app->bind(SmsSender::class, SmsProvider::class);
        $this->app->bind(SmsProvider::class, function (): SmsProvider {
            $driver = config('otp.sms_driver');
            if ($driver === 'none') {
                return new NoneSmsProvider;
            }
            if ($driver === 'log') {
                if (! app()->environment('local', 'staging')) {
                    throw new ServiceUnavailableHttpException;
                }

                return new LogSmsSender;
            }

            // Only installed adapters in this namespace, never a class name from configuration.
            if (! app()->environment('staging', 'production') || ! is_string($driver) || ! preg_match('/\A[a-z][a-z0-9]{0,31}\z/', $driver)) {
                throw new ServiceUnavailableHttpException;
            }
            $adapter = 'App\\Services\\Sms\\Drivers\\'.ucfirst($driver).'Provider';
            if (! is_subclass_of($adapter, SmsProvider::class)) {
                throw new ServiceUnavailableHttpException;
            }

            return $this->app->make($adapter);
        });
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        // Composer discovers package metadata before operators inject runtime secrets.
        if ($this->app->environment('production')
            && ! ($this->app->runningInConsole() && ($_SERVER['argv'][1] ?? null) === 'package:discover')) {
            ProductionConfig::check();
        }

        Event::listen(Looping::class, [DependencyHealth::class, 'worker']);
        Event::listen(JobFailed::class, static function (): void {
            SentrySignal::capture('queue');
        });
        Order::updated([OrderPush::class, 'updated']);
        RateLimiter::for('push-device', fn (Request $request) => Limit::perMinute(12)->by($request->user()->id));
        Gate::policy(User::class, UserPolicy::class);
        Gate::policy(Order::class, OrderPolicy::class);
        Gate::policy(MenuItem::class, MenuItemPolicy::class);
        RateLimiter::for('staff-menu-read', fn (Request $request) => Limit::perMinute(120)->by($request->user()->id));
        RateLimiter::for('staff-menu-write', fn (Request $request) => Limit::perMinute(60)->by($request->user()->id));
        Gate::define('kitchen-orders', [OrderPolicy::class, 'subscribe']);
        RateLimiter::for('kitchen-channel', fn (Request $request) => Limit::perMinute(60)->by($request->user()->id));
        Event::listen(PaymentSettled::class, static function (PaymentSettled $event): void {
            PublishKitchenOrder::enqueue($event->order);
        });
        RateLimiter::for('staff-order-read', fn (Request $request) => Limit::perMinute(120)->by($request->user()->id));
        RateLimiter::for('staff-order-update', fn (Request $request) => Limit::perMinute(60)->by($request->user()->id));
        RateLimiter::for('payment-open', fn (Request $request) => Limit::perMinute(20)->by($request->user()->id));
        RateLimiter::for('payment-notice', fn (Request $request) => Limit::perMinute(120)->by($request->ip()));
        RateLimiter::for('account-delete', fn (Request $request) => Limit::perMinute(3)->by($request->user()->id));
        RateLimiter::for('order-cancel', fn (Request $request) => Limit::perMinute(20)->by($request->user()->id));
        RateLimiter::for('order-create', fn (Request $request) => Limit::perMinute(20)->by($request->user()->id));
        RateLimiter::for('order-read', fn (Request $request) => Limit::perMinute(120)->by($request->user()->id));
        Sanctum::getAccessTokenFromRequestUsing(static function (Request $request): ?string {
            $token = $request->bearerToken();
            if (empty($token)) {
                return null;
            }
            if (! str_contains($token, '|')) {
                // Preserve Sanctum's native opaque-token hash lookup.
                return $token;
            }
            [$id, $secret] = explode('|', $token, 2);
            if (! ctype_digit($id) || empty($secret)) {
                return null;
            }

            // The official token migration uses a signed bigint in PostgreSQL.
            // Compare strings before lookup: integer casts can overflow, while
            // harmless leading zeroes remain valid native bearer credentials.
            $id = ltrim($id, '0');
            $maximum = '9223372036854775807';
            if (strlen($id) > strlen($maximum)
                || (strlen($id) === strlen($maximum) && strcmp($id, $maximum) > 0)) {
                return null;
            }

            return $token;
        });
        // Preserve exact E.164/ASCII OTP input; do not silently accept whitespace.
        TrimStrings::except(['phone', 'code']);
    }
}
