<?php

namespace App\Enums;

enum MenuCategoryKind: string
{
    case Starter = 'starter';
    case Main = 'main';
    case Drink = 'drink';
    case Dessert = 'dessert';
    case Other = 'other';
}
