<?php

namespace App\Services\Restaurants;

use App\Enums\MenuCategoryKind;
use Illuminate\Support\Facades\DB;
use stdClass;

final class RestaurantImport
{
    /** Validate a bounded local document before writing anything. */
    public function read(#[\SensitiveParameter] string $file): stdClass
    {
        $path = realpath($file);
        $this->check($path !== false && is_file($path) && is_readable($path), 'file');
        $json = file_get_contents($path, false, null, 0, 1048577);
        $this->check(is_string($json) && strlen($json) <= 1048576, 'file size');
        $data = json_decode($json, false, 24, JSON_THROW_ON_ERROR);
        $this->fields($data, ['slug', 'phone', 'lat', 'lng', 'translations', 'tables', 'categories'], ['cuisines'], 'restaurant');
        $this->check($this->code($data->slug), 'slug');
        $this->check(is_string($data->phone) && preg_match('/\A\+994[1-9][0-9]{8}\z/', $data->phone), 'phone');
        foreach (['lat' => 90, 'lng' => 180] as $key => $limit) {
            $value = $data->{$key};
            $this->check((is_int($value) || is_float($value)) && abs($value) <= $limit, $key);
        }
        $this->translations($data->translations, 'restaurant', true);
        $this->listOf($data->tables, 200, 'tables');
        foreach ($data->tables as $i => $number) {
            $this->check(is_int($number) && $number > 0 && $number <= 2147483647, "tables.$i");
        }
        $this->check(count(array_unique($data->tables)) === count($data->tables), 'duplicate table');
        if (property_exists($data, 'cuisines')) {
            $this->check(is_array($data->cuisines) && count($data->cuisines) <= 20, 'cuisines');
            foreach ($data->cuisines as $code) {
                $this->check($this->code($code), 'cuisine code');
            }
        }
        $this->listOf($data->categories, 50, 'categories');
        $total = 0;
        foreach ($data->categories as $i => $category) {
            $at = "categories.$i";
            $this->fields($category, ['kind', 'translations', 'items'], [], $at);
            $this->check(is_string($category->kind) && MenuCategoryKind::tryFrom($category->kind) !== null, "$at.kind");
            $this->translations($category->translations, $at, category: true);
            $this->listOf($category->items, 200, "$at.items");
            $total += count($category->items);
            $this->check($total <= 1000, 'menu size');
            foreach ($category->items as $j => $item) {
                $line = "$at.items.$j";
                $this->fields($item, ['price_minor', 'translations'], ['is_available'], $line);
                $this->check(is_int($item->price_minor) && $item->price_minor >= 0 && $item->price_minor <= 2147483647, "$line.price_minor");
                $this->check(! property_exists($item, 'is_available') || is_bool($item->is_available), "$line.is_available");
                $this->translations($item->translations, $line);
            }
        }

        return $data;
    }

    /** No update, user provisioning or status/price overrides from the file. */
    public function create(#[\SensitiveParameter] stdClass $data, bool $checkOnly): ?int
    {
        return DB::transaction(function () use ($data, $checkOnly) {
            $this->check(! DB::table('restaurants')->where('slug', $data->slug)->exists(), 'existing slug');
            $codes = $data->cuisines ?? [];
            $ids = DB::table('cuisines')->whereIn('code', $codes)->pluck('id');
            $this->check($ids->count() === count($codes), 'unknown or duplicate cuisine');
            if ($checkOnly) {
                return null;
            }
            $now = now();
            $id = DB::table('restaurants')->insertGetId([
                'slug' => $data->slug, 'phone' => $data->phone, 'lat' => $data->lat, 'lng' => $data->lng,
                'status' => 'active', 'created_at' => $now, 'updated_at' => $now,
            ]);
            $this->saveText('restaurant_translations', 'restaurant_id', $id, $data->translations);
            foreach ($ids as $cuisine) {
                DB::table('cuisine_restaurant')->insert(['restaurant_id' => $id, 'cuisine_id' => $cuisine]);
            }
            foreach ($data->categories as $sort => $category) {
                $categoryId = DB::table('menu_categories')->insertGetId(['restaurant_id' => $id, 'kind' => $category->kind, 'sort' => $sort]);
                $this->saveText('menu_category_translations', 'category_id', $categoryId, $category->translations);
                foreach ($category->items as $position => $item) {
                    $itemId = DB::table('menu_items')->insertGetId([
                        'category_id' => $categoryId, 'sort' => $position, 'price_minor' => $item->price_minor,
                        'is_available' => $item->is_available ?? true,
                    ]);
                    $this->saveText('menu_item_translations', 'item_id', $itemId, $item->translations);
                }
            }
            foreach ($data->tables as $number) {
                DB::table('tables')->insert(['restaurant_id' => $id, 'number' => $number, 'qr_token' => bin2hex(random_bytes(16))]);
            }

            return $id;
        });
    }

    private function saveText(string $table, string $foreignKey, int $id, stdClass $translations): void
    {
        foreach ($translations as $locale => $translation) {
            DB::table($table)->insert([$foreignKey => $id, 'locale' => $locale] + (array) $translation);
        }
    }

    private function translations(mixed $value, string $at, bool $venue = false, bool $category = false): void
    {
        $this->fields($value, ['az'], ['en', 'ru'], "$at.translations");
        foreach ($value as $locale => $row) {
            $required = $venue ? ['name', 'address'] : ['name'];
            $this->fields($row, $required, $category ? [] : ['description'], "$at.$locale");
            if (! $category && ! property_exists($row, 'description')) {
                $row->description = '';
            }
            foreach ($row as $key => $text) {
                $this->check(is_string($text) && ! str_contains($text, "\0")
                    && ($key === 'description' || trim($text) !== '')
                    && mb_strlen($text) <= ($key === 'name' ? 255 : 4000), "$at.$locale.$key");
            }
        }
    }

    private function code(mixed $value): bool
    {
        return is_string($value) && strlen($value) <= 100 && preg_match('/\A[a-z0-9]+(?:-[a-z0-9]+)*\z/', $value);
    }

    private function fields(mixed $object, array $required, array $optional, string $at): void
    {
        $this->check($object instanceof stdClass, $at);
        $keys = array_keys((array) $object);
        $this->check(! array_diff($required, $keys) && ! array_diff($keys, $required, $optional), $at);
    }

    private function listOf(mixed $list, int $limit, string $at): void
    {
        $this->check(is_array($list) && count($list) >= 1 && count($list) <= $limit, $at);
    }

    private function check(bool $valid, string $field): void
    {
        if (! $valid) {
            throw new InvalidRestaurantFile('Check '.$field.'.');
        }
    }
}
