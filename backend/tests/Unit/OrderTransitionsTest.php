<?php

namespace Tests\Unit;

use App\Enums\OrderStatus;
use App\Services\Orders\OrderTransitions;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;
use Symfony\Component\HttpKernel\Exception\ConflictHttpException;

class OrderTransitionsTest extends TestCase
{
    #[DataProvider('matrix')]
    public function test_complete_transition_matrix(OrderStatus $from, OrderStatus $to, bool $kitchen, bool $allowed): void
    {
        try {
            (new OrderTransitions)->assertAllowed($from, $to, $kitchen);
            $this->assertTrue($allowed);
        } catch (ConflictHttpException $error) {
            $this->assertFalse($allowed);
            $this->assertSame(409, $error->getStatusCode());
        }
    }

    public static function matrix(): iterable
    {
        $common = ['paid:accepted', 'accepted:preparing', 'preparing:ready', 'ready:served', 'created:cancelled', 'paid:cancelled'];
        foreach (['service' => ['created:paid', 'paid:refunded', 'accepted:refunded'], 'kitchen' => ['accepted:cancelled']] as $actor => $extra) {
            foreach (OrderStatus::cases() as $from) {
                foreach (OrderStatus::cases() as $to) {
                    $edge = $from->value.':'.$to->value;
                    yield $actor.' '.$edge => [$from, $to, $actor === 'kitchen', in_array($edge, [...$common, ...$extra], true)];
                }
            }
        }
    }
}
