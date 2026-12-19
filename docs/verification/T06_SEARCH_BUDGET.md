# T06 — Restaurant search and per-person budgets

Runtime source: `1f3ccdc5dbf3965a3972128e90296ed591ea7ad5` on `be/search-budget`. Target: `develop`. [PR #22](https://github.com/IslamCabarli/Resto.az/pull/22) resolved the prior audit failures; [PR #23](https://github.com/IslamCabarli/Resto.az/pull/23) added search validation to the existing contract. Both had two passing exact-head checks and both develop pushes passed.

## Behavior

`GET /api/v1/restaurants` is public. Only active venues are returned. `q` uses a literal substring of restaurant or item names in the negotiated language (AZ if the translation is missing). PostgreSQL uses bound `ILIKE` patterns with explicit escaping. Multiple matches cannot duplicate a restaurant. A matching dish may be unavailable, just like on the detail menu. `cuisine` matches an exact code. `has_discount` accepts `true/false` or `1/0`; false explicitly selects restaurants without a valid active discount. The filter and resource use the same instant and same-restaurant checks as detail.

Budgets are inclusive integer qəpik bounds. A coordinate pair enables geography distances in meters. `radius_m` requires the pair and uses `ST_DWithin`. Default distance order uses unrounded `ST_Distance` then ID, or ID alone with null distance without coordinates. Other sorts are rating descending or price ascending/descending, always followed by ID. `meta.total` is the filtered count before pagination. Default page size 20, maximum 50. A contradictory range, invalid coordinates, integer overflow or invalid pagination returns localized 422 with object errors.

## Database and operations

One new migration widens only the derived budget to bigint (three int32 prices can sum to 6,442,450,941), creates `restaurants_location_gist`, the `restaurant_menu_budgets` view and transactional menu triggers. Plan an exclusive table-lock window for the type change and index creation on populated deployments. No previously merged migration changed. A narrowing rollback with out-of-range values fails rather than truncating.

The view sums the three integer quotients of available starter, main and drink items, pooling categories by kind. Missing kinds contribute zero. Discounts, desserts and other kinds are excluded. Changes including raw inserts, updates, moves and deletes refresh affected parents in the same transaction. PostgreSQL locks affected categories and parents before re-reading totals. No application clock or user-auth state is involved. Bulk imports can incur per-row work. Use normal DML, not trigger bypass or TRUNCATE. For existing deployments, after applying migrations, reconcile stored budgets from the repo root:

```sh
docker compose -f infra/docker-compose.yml exec -T php php artisan restaurants:recalc-prices
```

The command checks all statuses in batches of 200 and writes only changed budgets. It does not update restaurant timestamps. No customer-app discovery switch in T06.

## Observed evidence (2026-12-19)

- Initial suite: 430 passed, one obsolete assertion expected 404 for the newly implemented list. That test now verifies the exact empty 200 page, plus 404 for an unknown route; the existing SPA/CSRF checks remain. Earlier migration tests reverse/restore the dependent T06 objects around their historical scenarios. Menu fixtures now expect their calculated budgets.
- Focused checks: 73 tests / 761 assertions. Full isolated backend: 478 tests / 8,371 assertions, Pint 121 files, strict Composer validation, both uncached audits and actual dev-stack probe passed. Flutter analyze and 103 tests passed. Backend and infra environment files unchanged. SQLite in-memory tests use a pre-refresh isolation guard, not a simulated PostGIS implementation.
- Disposable PostgreSQL/PostGIS database: applied the 11 earlier migrations and local demo, migrated T06, rolled back only its migration and reapplied. Data snapshots and repeat seed unchanged. Verified raw database writes, 64-bit sum, refusal to narrow on overflow, reassignment, integer truncation, delete/cascade, command repair and transaction rollback. Verified the named GiST index. No throughput or concurrent-load claim.
- Real local HTTP, including health: 37 cases on disposable storage. Checked active-only pages, filters and combinations, AZ/RU Unicode ILIKE, language isolation, invalid bearer guest access, sort order, zero/positive radius, invalid parameters and normalized errors. Separate primary LOCAL run: reviewed pretend SQL, applied exactly one pending migration without reset, rollback or reseed; 34 read-only HTTP cases passed. Existing demo budgets 2670, 2820, 2970, 3120 and 3270. Catalog, table, staff, user, OTP and token row snapshots unchanged. Only owned probe processes, temporary files and the disposable database were removed.
- Static self-review covered route scope, query bindings, joins, resource whitelist, migrations and tests. Not an independent GitHub approval. See the backend PR for final head checks and merge evidence.
