<?php

namespace App\Enums;

enum UserRole: string
{
    case Guest = 'guest';
    case Staff = 'staff';
    case Admin = 'admin';
}
