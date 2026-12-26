<?php

namespace App\Console\Commands;

use App\Enums\OrderStatus;
use App\Models\Order;
use App\Services\Payments\FakeProvider;
use App\Services\Payments\Payments;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use RuntimeException;
use Throwable;

final class SandboxRefund extends Command
{
    protected $signature = 'pilot:refund {restaurant} {order} {--approved-by= : Verified owner or manager user ID}
        {--reason= : unavailable, duplicate or guest_request} {--confirm-sandbox : Apply the full fake refund}';

    protected $description = 'Privileged operator only: record a manager-approved full sandbox refund';

    public function handle(): int
    {
        if (! app()->environment('local', 'staging', 'testing') || config('payments.provider') !== 'fake') {
            $this->error('Sandbox refunds are disabled.');

            return self::FAILURE;
        }
        $venue = (string) $this->argument('restaurant');
        $id = (string) $this->argument('order');
        $approver = (string) $this->option('approved-by');
        $reason = $this->option('reason');
        foreach ([$venue, $id, $approver] as $value) {
            if (! preg_match('/\A[1-9][0-9]{0,18}\z/', $value) || (string) (int) $value !== $value) {
                $this->error('Expected positive restaurant, order and approver IDs.');

                return self::INVALID;
            }
        }
        if (! $this->option('confirm-sandbox') || ! in_array($reason, ['unavailable', 'duplicate', 'guest_request'], true)) {
            $this->error('An approved reason and --confirm-sandbox are required.');

            return self::INVALID;
        }

        try {
            DB::transaction(function () use ($venue, $id, $approver, $reason): void {
                // OS access is the trust boundary. Cross-check the attested approver, not just a role string.
                $member = DB::table('restaurant_staff as s')->join('users as u', 's.user_id', '=', 'u.id')
                    ->where('u.id', $approver)->where('u.role', 'staff')->where('u.restaurant_id', $venue)
                    ->where('s.restaurant_id', $venue)->whereIn('s.role', ['manager', 'owner'])->sharedLock()->sole(['s.role']);
                $order = Order::query()->where('restaurant_id', $venue)->lockForUpdate()->findOrFail($id);
                if (! in_array($order->status, [OrderStatus::Paid, OrderStatus::Accepted], true)) {
                    throw new RuntimeException;
                }
                $payment = DB::table('payments')->where('order_id', $id)->where('provider', 'fake')
                    ->where('status', 'succeeded')->lockForUpdate()->sole();
                if (! Str::isUuid((string) $payment->provider_ref) || (int) $payment->amount_minor !== (int) $order->total_minor) {
                    throw new RuntimeException;
                }
                $posting = DB::table('payouts')->where('payment_id', $payment->id)->where('restaurant_id', $venue)
                    ->where('status', 'pending')->lockForUpdate()->sole();
                if ($posting->gross_minor - $posting->coupon_minor !== (int) $payment->amount_minor) {
                    throw new RuntimeException;
                }

                // Strictly the in-process fake, never a network call under a lock.
                $notice = (new FakeProvider)->refund($payment->provider_ref, (int) $payment->amount_minor);
                app(Payments::class)->apply($payment->id, $notice->status);
                if ($order->fresh()?->status !== OrderStatus::Refunded) {
                    throw new RuntimeException;
                }
                DB::table('sandbox_refunds')->insert([
                    'payment_id' => $payment->id, 'restaurant_id' => $venue, 'approved_by' => $approver,
                    'approver_role' => $member->role, 'prior_status' => $order->status->value,
                    'reason' => $reason, 'amount_minor' => $notice->amountMinor, 'created_at' => now(),
                ]);
            }, attempts: 3);
        } catch (Throwable) {
            $this->error('Refund not confirmed. Check approver, order state and journal before retrying.');

            return self::FAILURE;
        }
        $this->info('Full sandbox refund recorded. No funds moved.');

        return self::SUCCESS;
    }
}
