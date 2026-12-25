<?php

namespace App\Services\Payments;

use App\Enums\OrderStatus;
use App\Events\PaymentSettled;
use App\Jobs\ApplyPaymentNotice;
use App\Jobs\PublishKitchenOrder;
use App\Models\Order;
use App\Models\User;
use App\Services\Orders\Loyalty;
use App\Services\Orders\OrderTransitions;
use Illuminate\Support\Facades\Bus;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Str;
use stdClass;
use Symfony\Component\HttpKernel\Exception\ServiceUnavailableHttpException;
use Throwable;

final class Payments
{
    public function __construct(private readonly PaymentProvider $provider, private readonly OrderTransitions $transitions, private readonly Loyalty $loyalty, private readonly PayoutLedger $ledger) {}

    public function open(User $actor, string $orderId, string $key, string $method): stdClass
    {
        $id = ltrim($orderId, '0');
        abort_unless(ctype_digit($orderId) && filter_var($id, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]) !== false, 404);
        $key = strtolower($key);

        return DB::transaction(function () use ($actor, $id, $method, $key) {
            $actor->lockProfile();
            $order = Order::query()->where('user_id', $actor->id)->lockForUpdate()->findOrFail($id);
            Gate::forUser($actor)->authorize('view', $order);
            $payments = DB::table('payments')->where('order_id', $order->id);
            $existing = (clone $payments)->where('idempotency_key', $key)->first();
            if ($existing) {
                abort_unless($existing->method === $method && $existing->provider === $this->provider->name(), 409);

                return $existing;
            }
            abort_if($order->status !== OrderStatus::Created || $payments->where('status', '!=', 'failed')->exists(), 409);
            $ref = $this->provider->createSession($order->id, $order->total_minor, $method, $key);
            $now = now();
            $paymentId = DB::table('payments')->insertGetId([
                'order_id' => $order->id, 'provider' => $this->provider->name(), 'provider_ref' => $ref,
                'idempotency_key' => $key, 'method' => $method, 'amount_minor' => $order->total_minor,
                'status' => 'pending', 'created_at' => $now, 'updated_at' => $now,
            ]);

            return DB::table('payments')->find($paymentId);
        }, attempts: 3);
    }

    public function webhook(#[\SensitiveParameter] string $raw, #[\SensitiveParameter] string $signature): void
    {
        $this->enqueue($this->verifiedNotice($this->provider, $raw, $signature));
    }

    private function verifiedNotice(WebhookVerifier $verifier, #[\SensitiveParameter] string $raw, #[\SensitiveParameter] string $signature): PaymentNotice
    {
        $notice = $verifier->verifyWebhook($raw, $signature);
        abort_unless(trim($notice->sessionId) !== '' && $notice->amountMinor >= 0
            && in_array($notice->status, ['succeeded', 'failed', 'refunded'], true), 422);

        return $notice;
    }

    public function simulate(User $actor, string $session): void
    {
        abort_unless(app()->environment('local', 'staging') && $this->provider->name() === 'fake' && Str::isUuid($session), 404);
        $payment = DB::table('payments')->join('orders', 'orders.id', '=', 'payments.order_id')
            ->where('payments.provider', 'fake')->where('payments.provider_ref', strtolower($session))->where('orders.user_id', $actor->id)
            ->first(['payments.amount_minor', 'payments.status', 'orders.status as order_status']);
        abort_unless($payment, 404);
        abort_unless($payment->status === 'succeeded' || ($payment->status === 'pending' && $payment->order_status === 'created'), 409);
        $this->enqueue(new PaymentNotice(strtolower($session), $payment->amount_minor, 'succeeded'));
    }

    private function enqueue(PaymentNotice $notice): void
    {
        $payment = DB::table('payments')->where('provider', $this->provider->name())->where('provider_ref', $notice->sessionId)->first();
        abort_unless($payment && (int) $payment->amount_minor === $notice->amountMinor, 422);
        abort_if($notice->status === 'refunded' && $payment->status === 'pending', 422);
        try {
            Bus::dispatch(new ApplyPaymentNotice((int) $payment->id, $notice->status));
        } catch (Throwable) {
            throw new ServiceUnavailableHttpException;
        }
    }

    // Trusted worker entry only. Always lock order before payment; do not make
    // external provider calls inside this transaction.
    public function apply(int $paymentId, string $status): void
    {
        DB::transaction(function () use ($paymentId, $status) {
            $query = DB::table('payments')->where('provider', $this->provider->name())->where('id', $paymentId);
            $orderId = (clone $query)->value('order_id');
            if (! $orderId) {
                return;
            }
            $order = Order::query()->lockForUpdate()->findOrFail($orderId);
            $payment = (clone $query)->where('order_id', $orderId)->lockForUpdate()->first();
            if (! $payment || (int) $payment->amount_minor !== (int) $order->total_minor) {
                return;
            }
            if ($status === 'refunded') {
                if ($payment->status !== 'succeeded' || ! in_array($order->status, [OrderStatus::Paid, OrderStatus::Accepted], true)) {
                    return;
                }
                $target = OrderStatus::Refunded;
            } else {
                if ($payment->status !== 'pending' || ! in_array($status, ['succeeded', 'failed'], true)) {
                    return;
                }
                if ($status === 'failed' || $order->status !== OrderStatus::Created) {
                    $query->update(['status' => 'failed', 'updated_at' => now()]);

                    return;
                }
                $target = OrderStatus::Paid;
            }
            $this->transitions->assertAllowed($order->status, $target);
            $query->update(['status' => $status, 'updated_at' => now()]);
            $order->status = $target;
            $order->saveOrFail();
            $this->loyalty->synchronize($order->id);
            $this->ledger->record($order, $paymentId);
            if ($target === OrderStatus::Paid) {
                event(new PaymentSettled(clone $order, $paymentId));
            } else {
                $snapshot = clone $order;
                DB::afterCommit(static fn () => PublishKitchenOrder::enqueue($snapshot));
            }
        }, attempts: 3);
    }
}
