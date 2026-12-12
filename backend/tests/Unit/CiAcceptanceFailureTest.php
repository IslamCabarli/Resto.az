<?php

namespace Tests\Unit;

use PHPUnit\Framework\TestCase;

class CiAcceptanceFailureTest extends TestCase
{
    public function test_t04_intentional_failure_is_detected_by_ci(): void
    {
        $this->assertTrue(false, 'T04 intentional RED acceptance probe; remove before merge.');
    }
}
