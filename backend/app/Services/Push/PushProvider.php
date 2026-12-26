<?php

namespace App\Services\Push;

interface PushProvider
{
    public function enabled(): bool;

    // The only supported message is a generic request to refresh order history.
    public function orderChanged(#[\SensitiveParameter] int $sessionId): void;
}
