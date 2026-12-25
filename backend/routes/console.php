<?php

use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;

Artisan::command('config:check', function () {
    // The service provider already rejected invalid production settings at boot.
    if (! app()->environment('production')) {
        $this->error('Run this release check with APP_ENV=production.');

        return 1;
    }
    $this->info('Production configuration passed (no connectivity checks).');

    return 0;
})->purpose('Verify production boot without displaying configuration values');

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');
