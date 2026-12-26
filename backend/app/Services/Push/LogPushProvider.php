<?php

namespace App\Services\Push;

use Illuminate\Support\Facades\Log;

final class LogPushProvider implements PushProvider
{
    public function enabled(): bool
    {
        return config('push.driver') === 'log' && app()->environment('local', 'staging', 'testing');
    }

    public function orderChanged(#[\SensitiveParameter] int $sessionId): void
    {
        if ($this->enabled()) {
            // Do not even retrieve the encrypted destination for a dry run.
            Log::info('Sandbox order update notification.');
        }
    }
}
