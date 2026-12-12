<?php

namespace App\Enums;

enum RestaurantStaffRole: string
{
    case Owner = 'owner';
    case Manager = 'manager';
    case Kitchen = 'kitchen';
}
