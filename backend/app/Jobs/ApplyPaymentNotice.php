<?php

namespace App\Jobs;

use App\Services\Payments\Payments;
use Illuminate\Contracts\Queue\ShouldBeEncrypted;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;

final class ApplyPaymentNotice implements ShouldBeEncrypted, ShouldQueue
{
    use Queueable;

    public int $tries = 3;

    public array $backoff = [2, 10];

    // No callback body, credentials, customer data or provider session in the job.
    public function __construct(public readonly int $paymentId, public readonly string $status) {}

    public function handle(Payments $payments): void
    {
        try {
            $payments->apply($this->paymentId, $this->status);
        } catch (\Throwable) {
            // Failed-job diagnostics must not contain SQL bindings or private payloads.
            throw new \RuntimeException('Payment notice application failed.');
        }
    }
}
