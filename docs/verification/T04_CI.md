# T04 — GitHub Actions CI verification

Date: 2026-12-12. Task branch: `infra/ci`. PR: [#18](https://github.com/IslamCabarli/Resto.az/pull/18), targeting `develop` only.

**Acceptance status:** actual hosted RED → GREEN is complete. The temporary failing test is absent at clean-code head `33c1e602554c90fe04b2bd7aada9fb58847a3078`, whose two CI jobs succeeded. Formal T04 completion requires the final documentation candidate to pass exact-head checks and PR #18 to merge into `develop`; the checkbox on merged `develop` and actual GitHub state are authoritative.

## Scope and security

The only final executable change is [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml). Backend/app business code, dependencies, migrations, contract and native fixtures are unchanged. A temporary negative-acceptance test exists in history only and must be absent from the merge candidate.

- Trigger: `pull_request` targeting `develop`, and `push` to `develop`. There is no `main`, deploy, `pull_request_target`, `workflow_run` or manual privileged trigger.
- Both jobs use GitHub-hosted `ubuntu-24.04`, a 15-minute timeout and PR/ref-scoped cancellation of superseded runs.
- The only token permission is `contents: read`. Checkout credentials are not persisted. Checkout uses the normal tested PR merge ref, not an unchecked override.
- No repository/production secrets, OIDC, write token, self-hosted runner, shared vendor/pub cache, upload or deployment is configured. There is no `continue-on-error`, advisory suppression, platform-requirement bypass or test exclusion.
- Runner-only `.env.example` copying and key generation create a disposable testing environment. **Do not copy these initialization commands onto an existing local environment.** Host `.env`, key, primary DB/volumes, shared cache/queue, other applications and the phone are not reset or modified.
- GitHub branch protection is not enabled or claimed. Murad has push but not admin/maintain permission; the Actions policy-read endpoint returned 403. Actual workflow execution works. Exact-head local and GitHub checks remain the merge policy, not an administrator-enforced guarantee.

## Verified pins

| Component | Selection / verification |
| --- | --- |
| Checkout | `actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1`, verified upstream `v7.0.1` |
| PHP setup | `shivammathur/setup-php@eb7c497e18156a6bbabfef1d3a82760b9eda3962`, dereferenced upstream `v2` commit; Node 24 action |
| PHP / Composer | Approved PHP `8.4` minor (security patch supplied by setup); Composer exactly `2.11.3`; no project lock update |
| Database | Approved `postgis/postgis:16-3.4`, digest `sha256:44126d872ac91993766c341e369c539e8196614321765d36a6f1bab0419a5fa5`, verified against the existing approved image |
| Flutter / Dart | Exact official Linux x64 Flutter `3.50.1` archive, bundled Dart `3.14.0`; no SDK upgrade |
| Flutter archive SHA-256 | `4ad17fc8462fbcef2ba19ff4a78c0a16b7147fde1add8578e267ea62cdb92678` |
| Flutter framework revision | `ae9b586f34a8443573f82ef57c3bf914a908cbf7`, matching local SDK and upstream `3.50.1` tag |

Action refs were checked with upstream `git ls-remote`. Flutter metadata/checksum were checked in the [official Linux release manifest](https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json); the [exact archive](https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.50.1-stable.tar.xz) is checksum-verified **before extraction**, without `curl | sh` or a fallback mirror. Pins are deliberate, not a claim that every selected component is the newest release or that the OS image has been vulnerability-scanned.

## Backend job

1. Install `composer.lock` with normal platform/security policy, without updating dependencies.
2. Create a fresh runner-only testing `.env` and key.
3. `composer validate --strict`; both `composer --no-cache audit --format=json` and `composer --no-cache audit --locked --format=json` must succeed.
4. `php ./vendor/bin/pint --test`.
5. On a disposable service DB named `resto_ci`, run additive `php artisan migrate --force --no-interaction`. No `migrate:fresh`, rollback or user-data cleanup is used.
6. A guarded in-process Laravel smoke verifies testing/pgsql/`resto_ci`, actual PostgreSQL major 16 and PostGIS library 3.4, migrated auth tables, and exact API health HTTP status 200 / `{"status":"ok"}`. It does not open an external web server and prints no SQL exceptions, connection secrets or raw bodies.
7. Run all existing unit/feature tests. Their job default remains SQLite `:memory:`, array cache, sync queue and array sessions. PostgreSQL variables exist only on the preceding smoke step. Existing T03 isolation assertions are retained.

**Evidence distinction:** the 225-test suite is SQLite/isolated evidence, not a claim that those tests all ran on PostgreSQL/Redis. The separate service smoke is real PostgreSQL/PostGIS migration and DB-backed in-process HTTP-kernel evidence. It does not rerun T03 real-HTTP OTP concurrency, Redis quotas or physical-phone acceptance.

## Flutter job

Install the checksum-pinned SDK into the disposable runner, show Flutter/Dart versions, run `flutter pub get --enforce-lockfile`, generate localization, then `flutter analyze --no-pub` and `flutter test --no-pub --reporter expanded`.

This is Linux analyze/unit/widget evidence, including the existing fixture regression. It does not invoke a native fixture `main()`, use `RUN_REAL_AUTH`, call the local API/mock, connect a phone/emulator, build a signed APK/AAB or establish Android/iOS native-storage behavior. Existing AZ/EN/RU, integer-money and race tests remain included.

## Actual GitHub RED → GREEN acceptance

| Checkpoint | Exact PR head | GitHub evidence | Result |
| --- | --- | --- | --- |
| Intentional RED | `242e46272ce04e944ba9ae5dad937f149ab376e1` | [run 48960312259](https://github.com/IslamCabarli/Resto.az/actions/runs/48960312259) | Completed failure: backend test step only; app success |
| Clean-code GREEN | `33c1e602554c90fe04b2bd7aada9fb58847a3078` | [run 48960630904](https://github.com/IslamCabarli/Resto.az/actions/runs/48960630904) | Completed success: both backend and app jobs |

RED is an actual hosted run, not a fabricated status or a setup failure. Backend job `150587750129` completed Composer validation/audits, Pint (71 files including the temporary probe), real PostgreSQL/PostGIS migrations/health, then failed exactly at `CiAcceptanceFailureTest::test_t04_intentional_failure_is_detected_by_ci`: `Failed asserting that false is true.` Result: **1 failed, 225 passed / 3588 assertions**, exit 1. App job `150587750279` showed Flutter 3.50.1 / Dart 3.14.0, clean analyze and **103 tests passed**.

After this complete RED result was recorded, only `backend/tests/Unit/CiAcceptanceFailureTest.php` was removed. No gate, assertion in an existing test, production behavior, audit policy or workflow step was weakened. The final backend/app source diff against the T03 baseline is empty.

GREEN is also actual hosted execution: backend job `150588798083` passed all steps, with clean installed/locked audits, Pint **70 files**, real PostgreSQL/PostGIS migration/health PASS and **225 tests / 3587 assertions**. App job `150588798304` verified the archive, restored the committed lock, generated localization, reported Flutter **3.50.1** / Dart **3.14.0**, clean analyze and **103 tests passed**. These are GitHub CI results, not relabeled local gates or static review.

The final documentation candidate must also pass fresh checks at its exact head/base, with clean scope, no temporary probe, no failing/pending statuses or requested-change reviews and matching tested executable sources. Only then may Draft #18 become ready and merge using the expected head SHA. Final-head/run/merge metadata is recorded in PR #18 and the delivery report, avoiding an endless documentation-only self-reference commit.

## Local verification

Before adding the intentional probe: **225 backend tests / 3587 assertions**, Pint **70 files**, strict Composer validation, clean installed+locked uncached audits and actual dev-stack probe; Flutter analyze clean and **103 tests** passed. The temporary probe separately failed locally with expected exit 1 and passed its own Pint check.

After probe removal, all eight local gate commands reran with explicit exit **0**: backend **225 tests / 3587 assertions**, Pint **70**, strict validation, both clean audits, real PostgreSQL/PostGIS/Redis/cache/queue dev-stack probe; app clean analyze and **103 tests**. Both local environment files were hash-compared internally before/after and remained unchanged; only the unchanged boolean is published, never their contents or hashes.

```sh
# Existing project Docker runtime, not host PHP/Composer:
docker compose -f Resto.az/infra/docker-compose.yml exec -T php php artisan test
docker compose -f Resto.az/infra/docker-compose.yml exec -T php php ./vendor/bin/pint --test
docker compose -f Resto.az/infra/docker-compose.yml exec -T php composer validate --strict
docker compose -f Resto.az/infra/docker-compose.yml exec -T php composer --no-cache audit --format=json
docker compose -f Resto.az/infra/docker-compose.yml exec -T php composer --no-cache audit --locked --format=json
docker compose -f Resto.az/infra/docker-compose.yml exec -T php php tools/verify-dev-stack.php
# In apps/customer:
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
```

Local Bun YAML parsing/policy assertions, `bash -n` for all 11 run scripts, inline PHP syntax validation, immutable action refs and `git diff --check` passed. These are static/local checks, not an actionlint run or substitutes for actual GitHub CI. Two existing nonfatal `sort-option-priceAsc` widget hit-test warnings remain; no warning was hidden.

Both independent static reviews reported no actionable P1/P2 findings; neither reviewer executed tests, verified live GitHub or approved a PR. One non-blocking P3 suggested avoiding `STDERR` in stdin-fed PHP. Lead execution showed that constant is present in the approved Docker PHP 8.4 runtime and the original wrong-target failure already emitted the exact sanitized message; the defect was **not reproduced there**. The final workflow nevertheless uses `php://stderr` for portability. Before and after this one-line hardening, executing only the extracted PHP with explicit testing/SQLite-memory/array settings rejected the wrong DB target with exit 1 and exactly the intended stderr message, without migrations, canary leakage or local env changes. The first probe harness incorrectly expected an undefined-constant defect; that expectation failed and was corrected after observing the actual output. This is additional local negative-path evidence, not another hosted RED test or proof of other PHP builds. Final exact-head CI must rerun after the hardening; its run/head metadata is retained in PR #18.

## Remaining boundaries

T04 does not implement restaurant backend/discovery replacement (T05–T07), real SMS/provider, CI native device tests, iOS, release signing/store upload, deployment or production readiness. T03 physical Android proof remains separate. `main` must remain unchanged, and T05 must not start as part of this task.
