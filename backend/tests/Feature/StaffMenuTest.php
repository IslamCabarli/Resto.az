<?php

namespace Tests\Feature;

use App\Models\MenuCategory;
use App\Models\MenuItem;
use App\Models\Restaurant;
use App\Models\User;
use App\Services\Restaurants\StaffMenu;
use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\Support\RestaurantFixtures;
use Tests\TestCase;

final class StaffMenuTest extends TestCase
{
    use RefreshDatabase;
    use RestaurantFixtures;

    private const MENU = '/api/v1/staff/menu';

    private const ITEMS = self::MENU.'/items';

    private const ORDERS = '/api/v1/orders';

    private Restaurant $venue;

    private MenuCategory $category;

    private MenuItem $item;

    private string $url;

    protected function beforeRefreshingDatabase(): void
    {
        $this->assertTrue(app()->environment('testing'));
        $this->assertSame('sqlite', config('database.default'));
        $this->assertSame(':memory:', config('database.connections.sqlite.database'));
        $this->assertContains(config('database.connections.sqlite.url'), [null, '']);
        $this->assertSame('array', config('cache.default'));
    }

    protected function setUp(): void
    {
        parent::setUp();
        $this->freezeTime();
        $this->venue = $this->restaurantFixture();
        $this->category = $this->categoryFixture($this->venue);
        $this->item = $this->itemFixture($this->category);
        $this->url = self::ITEMS.'/'.$this->item->id;
    }

    private function member(string $role = 'manager', ?Restaurant $venue = null): User
    {
        $venue ??= $this->venue;
        $staff = User::factory()->create(['role' => 'staff', 'restaurant_id' => $venue->id]);
        $staff->staffRestaurants()->attach($venue, ['role' => $role]);
        Sanctum::actingAs($staff);

        return $staff;
    }

    private function createBody(): array
    {
        return ['category_id' => $this->category->id, 'price_minor' => 1285,
            'is_available' => true, 'name' => ['az' => 'Plov']];
    }

    private function denied(int $code): void
    {
        $this->getJson(self::MENU)->assertStatus($code);
        $this->postJson(self::ITEMS, $this->createBody())->assertStatus($code);
        $this->patchJson($this->url, ['is_available' => false])->assertStatus($code);
        $this->deleteJson($this->url)->assertStatus($code);
    }

    public function test_auth_role_membership_and_current_assignment_required_on_all_operations(): void
    {
        $this->denied(401);
        foreach (['guest', 'admin'] as $role) {
            $user = User::factory()->create(['role' => $role, 'restaurant_id' => $this->venue->id]);
            $user->staffRestaurants()->attach($this->venue, ['role' => 'owner']);
            Sanctum::actingAs($user);
            $this->denied(403);
        }
        $user = $this->member('owner');
        $user->staffRestaurants()->detach();
        $this->denied(403);
        $user->staffRestaurants()->attach($this->venue, ['role' => 'owner']);
        DB::table('users')->where('id', $user->id)->update(['restaurant_id' => null]);
        $this->denied(403);
        $this->assertDatabaseCount('menu_item_audits', 0);
    }

    public function test_other_restaurant_hidden_and_mutations_forbidden_even_for_owner(): void
    {
        $other = $this->restaurantFixture();
        $user = $this->member('owner', $other);
        $user->staffRestaurants()->attach($this->venue, ['role' => 'owner']);
        $this->getJson(self::MENU)->assertOk()->assertJsonPath('data.categories', []);
        $this->postJson(self::ITEMS, $this->createBody())->assertForbidden();
        $this->patchJson($this->url, ['price_minor' => 1])->assertForbidden();
        $this->deleteJson($this->url)->assertForbidden();
        $this->assertDatabaseCount('menu_item_audits', 0);
        $this->assertSame(1001, $this->item->fresh()->price_minor);
    }

    public function test_kitchen_can_only_toggle_availability_and_cannot_mix_fields(): void
    {
        $user = $this->member('kitchen');
        $this->postJson(self::ITEMS, $this->createBody())->assertForbidden();
        foreach (['name' => ['az' => 'Salat'], 'description' => ['az' => 'Təzə'], 'discount_percent' => null, 'price_minor' => 333] as $key => $value) {
            $this->patchJson($this->url, ['is_available' => false, $key => $value])->assertForbidden();
        }
        $this->deleteJson($this->url)->assertForbidden();
        $this->assertDatabaseCount('menu_item_audits', 0);
        $this->patchJson($this->url, ['is_available' => false])->assertOk()->assertJsonPath('data.version', 2);
        $this->getJson(self::MENU, ['Accept-Language' => 'ru'])->assertOk()->assertJsonPath('data.role', 'kitchen')
            ->assertJsonPath('data.categories.0.name', 'Category ru')->assertJsonPath('data.categories.0.items.0.is_available', false);
        $this->assertDatabaseHas('menu_item_audits', ['user_id' => $user->id, 'action' => 'update', 'version' => 2]);
    }

    public function test_current_membership_is_locked_and_rechecked_even_after_request_authorization(): void
    {
        $user = $this->member('manager');
        $this->assertTrue($user->can('manageMenu', [MenuItem::class, true]));
        DB::table('restaurant_staff')->where('user_id', $user->id)->update(['role' => 'kitchen']);
        $this->expectException(AuthorizationException::class);
        app(StaffMenu::class)->change($user, (string) $this->item->id, ['price_minor' => 42], null);
    }

    public function test_owner_create_az_only_fallback_and_manager_replacement_audited(): void
    {
        $owner = $this->member('owner');
        $id = $this->postJson(self::ITEMS, $this->createBody())->assertCreated()->assertJsonPath('data.name.az', 'Plov')
            ->assertJsonPath('data.description.az', '')->assertJsonPath('data.is_archived', false)->assertJsonPath('data.version', 1)
            ->assertJsonPath('data.discount_percent', null)->json('data.id');
        $this->getJson('/api/v1/restaurants/'.$this->venue->id.'/menu', ['Accept-Language' => 'ru'])
            ->assertOk()->assertJsonPath('data.0.items.0.name', 'Plov');
        $this->assertDatabaseHas('menu_item_audits', ['action' => 'create', 'user_id' => $owner->id, 'before' => null, 'menu_item_id' => $id]);
        $manager = $this->member();
        $url = self::ITEMS.'/'.$id;
        $this->patchJson($url, ['name' => ['az' => 'Aş', 'en' => 'Rice'], 'description' => ['en' => 'Hot'], 'price_minor' => 2049])
            ->assertOk()->assertJsonPath('data.description.en', 'Hot')->assertJsonPath('data.description.az', '');
        $record = DB::table('menu_item_audits')->where('version', 2)->sole();
        $this->assertSame($manager->id, $record->user_id);
        $this->assertSame(1285, json_decode($record->before, true)['price_minor']);
        $this->assertSame(2049, json_decode($record->after, true)['price_minor']);
        $this->assertNotEmpty($record->created_at);
        $this->patchJson($url, ['name' => ['az' => 'Plov']])->assertOk()->assertJsonMissingPath('data.name.en')
            ->assertJsonMissingPath('data.description.en');
    }

    public static function invalidEdits(): array
    {
        return array_map(fn ($body) => [$body], [
            [], ['price_minor' => 0], ['price_minor' => -1], ['price_minor' => 1.9], ['price_minor' => 2147483648],
            ['price_minor' => '100'], ['price_minor' => true], ['is_available' => 1], ['is_available' => 'true'],
            ['is_archived' => true], ['restaurant_id' => 1], ['category_id' => 1], ['discount_percent' => 91],
            ['discount_percent' => 0], ['discount_percent' => ''], ['discount_percent' => '9'], ['discount_percent' => 9.1],
            ['name' => ['ru' => 'Тест']], ['name' => ['az' => '   ']], ['name' => ['az' => 'X', 'fr' => 'X']],
            ['name' => ['az' => str_repeat('a', 256)]], ['description' => ['az' => null]], ['description' => ['az' => "\x00"]], ['description' => []], ['name.az' => 'Plov'],
            ['name' => ['az' => 'Y'], 'description' => ['en' => 'No matching name']], ['name' => ['az' => "A\x00B"]],
        ]);
    }

    #[DataProvider('invalidEdits')]
    public function test_patch_rejects_invalid_json_fields_without_writes(array $body): void
    {
        $this->member();
        $this->patchJson($this->url, $body)->assertUnprocessable();
        $this->assertDatabaseCount('menu_item_audits', 0);
        $this->assertSame(1, $this->item->fresh()->version);
    }

    public function test_malformed_requests_unknown_categories_and_bounded_ids(): void
    {
        $this->member();
        $this->getJson(self::MENU.'?restaurant_id=2')->assertUnprocessable();
        foreach (array_keys($this->createBody()) as $key) {
            $this->postJson(self::ITEMS, array_diff_key($this->createBody(), [$key => null]))->assertUnprocessable();
        }
        $this->postJson(self::ITEMS, ['category_id' => 999] + $this->createBody())->assertNotFound();
        $this->postJson(self::ITEMS, ['price_minor' => '100'] + $this->createBody())->assertUnprocessable();
        $this->deleteJson($this->url, ['force' => true])->assertUnprocessable();
        $this->patchJson($this->url, ['is_available' => false], ['If-Match' => '1'])->assertUnprocessable();
        foreach (['999', 'not-an-id', str_repeat('9', 48)] as $id) {
            $this->patchJson(self::ITEMS.'/'.$id, ['price_minor' => 10])->assertNotFound();
            $this->deleteJson(self::ITEMS.'/'.$id)->assertNotFound();
        }
        $this->assertDatabaseCount('menu_item_audits', 0);
    }

    public function test_audit_failure_rolls_back_all_changes_including_budget(): void
    {
        $this->member();
        DB::statement("CREATE TRIGGER fail_audit BEFORE INSERT ON menu_item_audits BEGIN SELECT RAISE(ABORT, 'audit unavailable'); END");
        $this->patchJson($this->url, ['price_minor' => 1522, 'name' => ['az' => 'Yeni'], 'discount_percent' => 90])
            ->assertInternalServerError();
        $this->assertSame(1001, $this->venue->fresh()->avg_price_per_person_minor);
        $this->assertSame(1001, $this->item->fresh()->price_minor);
        $this->assertSame(1, $this->item->fresh()->version);
        $this->assertDatabaseCount('menu_item_translations', 3);
        $this->assertDatabaseCount('discounts', 0);
        $this->assertDatabaseCount('menu_item_audits', 0);
    }

    public function test_stale_version_cannot_overwrite_or_archive_and_omitted_fields_are_preserved(): void
    {
        $this->member();
        $h = ['If-Match' => '"1"'];
        $this->patchJson($this->url, ['price_minor' => 1234], $h)->assertOk()->assertJsonPath('data.version', 2);
        $this->patchJson($this->url, ['price_minor' => 5678], $h)->assertStatus(412);
        $this->deleteJson($this->url, [], $h)->assertStatus(412);
        $this->assertDatabaseCount('menu_item_audits', 1);
        $this->patchJson($this->url, ['is_available' => false])->assertOk()->assertJsonPath('data.price_minor', 1234);
    }

    public function test_search_can_find_sold_out_but_not_archived_products(): void
    {
        $this->member();
        $this->patchJson($this->url, ['is_available' => false, 'name' => ['az' => 'TestPilaf']])->assertOk();
        $search = '/api/v1/restaurants?q=TestPilaf';
        $this->getJson($search)->assertOk()->assertJsonPath('meta.total', 1);
        $this->deleteJson($this->url)->assertNoContent();
        $this->getJson($search)->assertOk()->assertJsonPath('meta.total', 0);
    }

    public function test_sale_changes_only_active_owned_offers_and_updates_badge(): void
    {
        $this->member();
        $this->discountFixture($this->venue, $this->item, 14);
        $foreign = $this->discountFixture($this->restaurantFixture(), $this->item, 80);
        $future = $this->discountFixture($this->venue, $this->item, 75, now()->addHours(2));
        $other = $this->itemFixture($this->category);
        $sibling = $this->discountFixture($this->venue, $other, 20);
        $this->patchJson($this->url, ['discount_percent' => 50])->assertOk()->assertJsonPath('data.discounted_price_minor', 501);
        $this->patchJson($this->url, ['discount_percent' => null])->assertOk()->assertJsonPath('data.discount_percent', null);
        foreach ([$foreign, $future, $sibling] as $entry) {
            $this->assertModelExists($entry);
        }
        $this->deleteJson(self::ITEMS.'/'.$other->id)->assertNoContent();
        $this->getJson('/api/v1/restaurants/'.$this->venue->id)->assertJsonPath('data.has_discounts', false);
        $this->patchJson($this->url, ['discount_percent' => 1])->assertOk();
        $this->getJson('/api/v1/restaurants/'.$this->venue->id)->assertJsonPath('data.has_discounts', true);
    }

    public function test_checkout_uses_current_prices_unavailable_and_archive_never_rewrite_order_history(): void
    {
        $customer = User::factory()->create();
        $body = ['table_id' => $this->tableFixture($this->venue)->id, 'items' => [['menu_item_id' => $this->item->id, 'quantity' => 1]]];
        Sanctum::actingAs($customer);
        $id = $this->postJson(self::ORDERS, $body, ['Accept-Language' => 'az'])->assertCreated()->assertJsonPath('data.total_minor', 1001)->json('data.id');
        $manager = $this->member();
        $this->patchJson($this->url, ['price_minor' => 2031, 'discount_percent' => 10, 'name' => ['az' => 'Yeni']])->assertOk();
        $this->assertSame(2031, $this->venue->fresh()->avg_price_per_person_minor);
        Sanctum::actingAs($customer);
        $this->postJson(self::ORDERS, $body)->assertCreated()->assertJsonPath('data.total_minor', 1828);
        $this->member('kitchen');
        $this->patchJson($this->url, ['is_available' => false])->assertOk();
        $public = '/api/v1/restaurants/'.$this->venue->id.'/menu';
        $this->getJson($public)->assertOk()->assertJsonPath('data.0.items.0.is_available', false);
        $this->assertSame(0, $this->venue->fresh()->avg_price_per_person_minor);
        Sanctum::actingAs($customer);
        $this->postJson(self::ORDERS, $body, ['Accept-Language' => 'en'])->assertUnprocessable()
            ->assertJsonPath('errors.items.0', __('api.items_unavailable', [], 'en'));
        Sanctum::actingAs($manager);
        $this->deleteJson($this->url)->assertNoContent();
        $this->deleteJson($this->url)->assertNoContent();
        $this->patchJson($this->url, ['is_available' => true])->assertConflict();
        $this->getJson(self::MENU)->assertJsonPath('data.categories.0.items.0.is_archived', true);
        $this->getJson($public)->assertJsonPath('data.0.items', []);
        $this->assertDatabaseCount('menu_item_audits', 3);
        Sanctum::actingAs($customer);
        $this->postJson(self::ORDERS, $body)->assertUnprocessable();
        $this->assertDatabaseCount('orders', 2);
        $this->getJson(self::ORDERS.'/'.$id)->assertOk()->assertJsonPath('data.items.0.name', 'Item az')
            ->assertJsonPath('data.items.0.unit_price_minor', 1001)->assertJsonPath('data.total_minor', 1001);
    }
}
