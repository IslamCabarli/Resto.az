<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use LogicException;

/**
 * Natural-key translations must be queried by BOTH their parent and locale.
 * The parent key alone is not a unique identity (do not use find(parent_id)).
 */
abstract class Translation extends Model
{
    public $timestamps = false;

    public $incrementing = false;

    protected function setKeysForSaveQuery($query)
    {
        return $this->setKeysForSelectQuery($query);
    }

    protected function setKeysForSelectQuery($query)
    {
        // Use original values so changing either key never writes a sibling locale.
        // A partially selected model must fail closed, not save by parent alone.
        foreach ([$this->getKeyName(), 'locale'] as $key) {
            $value = $this->getRawOriginal($key);

            if ($value === null) {
                throw new LogicException('Translation writes and refreshes require the original parent key and locale.');
            }

            $query->where($key, $value);
        }

        return $query;
    }
}
