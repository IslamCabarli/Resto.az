<?php

namespace App\Enums;

enum RestaurantStatus: string
{
    case Draft = 'draft';
    case Active = 'active';
    case Suspended = 'suspended';
}
