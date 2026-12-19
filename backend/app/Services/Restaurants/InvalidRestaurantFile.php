<?php

namespace App\Services\Restaurants;

use InvalidArgumentException;

/** Only fixed field paths may be exposed by the operator command. */
final class InvalidRestaurantFile extends InvalidArgumentException {}
