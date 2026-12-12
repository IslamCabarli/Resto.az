<?php

namespace App\Models;

use Database\Factories\DiningTableFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class DiningTable extends Model
{
    /** @use HasFactory<DiningTableFactory> */
    use HasFactory;

    protected $table = 'tables';

    public $timestamps = false;

    protected $fillable = ['restaurant_id', 'number', 'qr_token'];

    protected function casts(): array
    {
        return ['id' => 'integer', 'restaurant_id' => 'integer', 'number' => 'integer'];
    }

    public function restaurant(): BelongsTo
    {
        return $this->belongsTo(Restaurant::class);
    }
}
