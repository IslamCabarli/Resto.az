<?php

namespace App\Services\Sms;

/** Provider plug-in contract. The inherited send() must throw on failure. */
interface SmsProvider extends SmsSender {}
