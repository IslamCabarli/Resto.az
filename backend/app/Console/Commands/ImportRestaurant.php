<?php

namespace App\Console\Commands;

use App\Services\Restaurants\InvalidRestaurantFile;
use App\Services\Restaurants\RestaurantImport;
use Illuminate\Console\Command;
use JsonException;
use Throwable;

final class ImportRestaurant extends Command
{
    protected $signature = 'restaurants:import {file : Local UTF-8 JSON file} {--check : Validate only, without publishing}';

    protected $description = 'Create a new active restaurant with its menu and tables; never overwrite an existing venue';

    public function handle(RestaurantImport $import): int
    {
        try {
            $data = $import->read($this->argument('file'));
            $id = $import->create($data, $this->option('check'));
        } catch (InvalidRestaurantFile $error) {
            $this->error($error->getMessage());

            return self::INVALID;
        } catch (JsonException) {
            $this->error('Invalid UTF-8 JSON document.');

            return self::INVALID;
        } catch (Throwable) {
            // Driver messages and bindings can contain contact or table data.
            $this->error('Import failed. Verify the database and check for an existing slug before retrying.');

            return self::FAILURE;
        }
        $this->info($id === null ? 'Valid. No data written.' : 'Created active restaurant_id='.$id.' tables='.count($data->tables));

        return self::SUCCESS;
    }
}
