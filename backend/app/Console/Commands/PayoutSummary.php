<?php

namespace App\Console\Commands;

use App\Services\Payments\PayoutReport;
use DateTimeImmutable;
use DateTimeZone;
use Illuminate\Console\Command;
use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\DB;
use OverflowException;
use UnexpectedValueException;

final class PayoutSummary extends Command
{
    protected $signature = 'payouts:summary {restaurant : Positive restaurant ID}
        {--from= : First Baku date (YYYY-MM-DD)}
        {--to= : Last Baku date (YYYY-MM-DD), inclusive}
        {--csv : Output only the three summary rows and CSV header}';

    protected $description = 'Read payout postings in AZN qepik for a restaurant (all dates or a paired Baku date range)';

    public function handle(PayoutReport $report): int
    {
        $id = $this->argument('restaurant');
        if (is_int($id)) {
            $id = (string) $id;
        }
        if (! is_string($id) || ! preg_match('/\A[1-9][0-9]{0,18}\z/', $id) || (string) (int) $id !== $id) {
            $this->error('Expected a positive restaurant ID.');

            return self::INVALID;
        }

        $from = $to = $start = $end = null;
        $period = 'all';
        if ($this->input->hasParameterOption(['--from', '--to'])) {
            $from = $this->day($this->option('from'));
            $to = $this->day($this->option('to'));
            if (! $from || ! $to || $from > $to) {
                $this->error('Supply both --from and --to as valid YYYY-MM-DD dates, from <= to.');

                return self::INVALID;
            }
            $utc = new DateTimeZone('UTC');
            $start = $from->setTimezone($utc);
            // Advance the local day before conversion. No end-of-day rounding.
            $end = $to->modify('+1 day')->setTimezone($utc);
            $period = $from->format('Y-m-d').'..'.$to->format('Y-m-d');
        }

        if (! DB::table('restaurants')->where('id', $id)->exists()) {
            $this->error('Restaurant not found.');

            return self::FAILURE;
        }

        try {
            $totals = $report->totals((int) $id, $start, $end);
        } catch (OverflowException|UnexpectedValueException|QueryException) {
            $this->error('Cannot produce a reliable payout summary. Check ledger and integer limits.');

            return self::FAILURE;
        }

        if ($this->option('csv')) {
            // All cells come from validated IDs/dates, fixed labels or signed integers.
            $stream = fopen('php://memory', 'w+');
            fputcsv($stream, ['restaurant_id', 'from_baku', 'to_baku', 'timezone', 'currency', 'unit', 'kind', ...array_keys($totals['originals'])], escape: '');
            foreach ($totals as $kind => $values) {
                fputcsv($stream, [$id, $from?->format('Y-m-d') ?? '', $to?->format('Y-m-d') ?? '', 'Asia/Baku', 'AZN', 'qepik', $kind, ...array_values($values)], escape: '');
            }
            rewind($stream);
            $this->output->write(stream_get_contents($stream));
            fclose($stream);

            return self::SUCCESS;
        }

        $this->line("restaurant_id={$id} period={$period} timezone=Asia/Baku currency=AZN unit=qepik");
        foreach ($totals as $kind => $values) {
            $fields = [$kind];
            foreach ($values as $field => $amount) {
                $fields[] = $field.'='.$amount;
            }
            $this->line(implode(' ', $fields));
        }

        return self::SUCCESS;
    }

    private function day(?string $input): ?DateTimeImmutable
    {
        if ($input === null || ! preg_match('/\A[1-9][0-9]{3}-[0-9]{2}-[0-9]{2}\z/', $input)) {
            return null;
        }
        $date = DateTimeImmutable::createFromFormat('!Y-m-d', $input, new DateTimeZone('Asia/Baku'));

        return $date && $date->format('Y-m-d') === $input ? $date : null;
    }
}
