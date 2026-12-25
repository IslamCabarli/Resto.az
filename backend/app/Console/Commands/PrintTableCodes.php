<?php

namespace App\Console\Commands;

use App\Services\Restaurants\TableQrPdf;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use RuntimeException;
use Throwable;

final class PrintTableCodes extends Command
{
    protected $signature = 'tables:qr-pdf {restaurant : Positive restaurant ID}';

    protected $description = 'Print active table codes to a new private PDF without rotating tokens';

    public function handle(TableQrPdf $pdf): int
    {
        $id = (string) $this->argument('restaurant');
        if (! preg_match('/\A[1-9][0-9]{0,18}\z/', $id) || (string) (int) $id !== $id) {
            $this->error('Expected a positive restaurant ID.');

            return self::INVALID;
        }
        try {
            $tables = DB::table('tables as t')->join('restaurants as r', 'r.id', '=', 't.restaurant_id')
                ->where('r.id', $id)->where('r.status', 'active')->orderBy('t.number')
                ->get(['t.number', 't.qr_token'])->all();
            if ($tables === [] || count($tables) > 200) {
                $this->error('Expected an active restaurant with 1 to 200 tables.');

                return self::FAILURE;
            }
            $bytes = $pdf->render((int) $id, $tables, (string) config('tables.qr_base_url'));
            $path = $this->save($id, $bytes);
        } catch (Throwable) {
            $this->error('Export failed. Verify QR_HOST / QR_BASE_URL, table data and private storage.');

            return self::FAILURE;
        }
        $this->info('Private PDF: '.$path.' tables='.count($tables));

        return self::SUCCESS;
    }

    private function save(string $id, #[\SensitiveParameter] string $bytes): string
    {
        $directory = storage_path('app/restaurant-print');
        if (is_link($directory) || (! is_dir($directory) && ! mkdir($directory, 0700, true))) {
            throw new RuntimeException;
        }
        $relative = 'app/restaurant-print/tables-'.$id.'-'.bin2hex(random_bytes(12)).'.pdf';
        $path = storage_path($relative);
        $handle = fopen($path, 'xb');
        if ($handle === false) {
            throw new RuntimeException;
        }
        $done = false;
        try {
            if (! chmod($path, 0600) || fwrite($handle, $bytes) !== strlen($bytes) || ! fflush($handle)) {
                throw new RuntimeException;
            }
            $done = true;
        } finally {
            fclose($handle);
            if (! $done) {
                unlink($path);
            }
        }

        return 'storage/'.$relative;
    }
}
