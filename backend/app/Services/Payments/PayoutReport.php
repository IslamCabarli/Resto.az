<?php

namespace App\Services\Payments;

use DateTimeImmutable;
use Illuminate\Support\Facades\DB;
use OverflowException;
use UnexpectedValueException;

final class PayoutReport
{
    private const EMPTY_ROW = [
        'entries' => 0, 'gross_minor' => 0, 'commission_minor' => 0, 'restaurant_minor' => 0,
        'coupon_minor' => 0, 'customer_minor' => 0, 'platform_minor' => 0,
    ];

    /**
     * Use UTC posting times, not the current order state. One query gives both
     * sides the same snapshot even if a refund commits during the report.
     *
     * @return array<string, array<string, int>>
     */
    public function totals(int $restaurant, ?DateTimeImmutable $start, ?DateTimeImmutable $endExclusive): array
    {
        $query = DB::table('payouts')->where('restaurant_id', $restaurant);
        if ($start !== null) {
            $query->where('created_at', '>=', $start);
        }
        if ($endExclusive !== null) {
            $query->where('created_at', '<', $endExclusive);
        }

        // Preserve per-payment rounding. Never recompute fees from period gross.
        $rows = $query->selectRaw(<<<'SQL'
            CASE WHEN status = 'reversed' THEN 'reversals' ELSE 'originals' END AS kind,
            COUNT(*) AS entries, SUM(gross_minor) AS gross_minor,
            SUM(commission_minor) AS commission_minor, SUM(restaurant_minor) AS restaurant_minor,
            SUM(coupon_minor) AS coupon_minor,
            MAX(CASE WHEN commission_minor <> gross_minor / 20 THEN 1 ELSE 0 END) AS invalid_fee
            SQL)->groupBy('kind')->get();

        $result = ['originals' => self::EMPTY_ROW, 'reversals' => self::EMPTY_ROW];
        foreach ($rows as $row) {
            if ($row->invalid_fee !== 0) {
                throw new UnexpectedValueException('Inconsistent payout fee.');
            }
            $values = [];
            foreach (['entries', 'gross_minor', 'commission_minor', 'restaurant_minor', 'coupon_minor'] as $field) {
                // PostgreSQL SUM(bigint) is numeric text, possibly beyond PHP_INT_MAX.
                $amount = $row->{$field};
                if ((! is_int($amount) && ! is_string($amount)) || (string) (int) $amount !== (string) $amount || (int) $amount < 0) {
                    throw new OverflowException('Payout total outside the integer range.');
                }
                $values[$field] = (int) $amount;
            }
            $values['customer_minor'] = $values['gross_minor'] - $values['coupon_minor'];
            $values['platform_minor'] = $values['commission_minor'] - $values['coupon_minor'];
            $result[$row->kind] = $values;
        }

        foreach ($result['originals'] as $field => $value) {
            $offset = $result['reversals'][$field];
            // A platform contribution can be negative on either side.
            if (($offset < 0 && $value > PHP_INT_MAX + $offset) || ($offset > 0 && $value < PHP_INT_MIN + $offset)) {
                throw new OverflowException('Net payout outside the integer range.');
            }
            $result['net'][$field] = $value - $offset;
        }

        return $result;
    }
}
