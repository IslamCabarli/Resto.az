# P14 · Prelaunch verification · 2026-12-26 UTC

**Scope:** develop 7df98a6ed32870f1f416d90b2f857c2ef79757d3 plus the isolated load fixture correction in this PR (Git blob 0ed10f1d1858c3487bee5fd46f5b5513ed8af388). No application, dependency, contract or migration change in P14. This is a technical handoff, **not release acceptance**. See [open issues and required decisions](../handoff/OPEN_ISSUES.md) and the [three-line handoffs](../handoff/LOG.md).

## Local regression

| Check | Observed result |
| --- | --- |
| Laravel · PHP 8.4 | 884 tests passed, 12,456 assertions. Isolated CLI suite: testing, SQLite in memory, no remote database URL, array cache, no network. Separate PostgreSQL/PostGIS and Redis exercises below. |
| Backend quality | Pint passed 208 files. The changed load fixture passed PHP syntax and a separate Pint check. Strict Composer validation and both uncached audits (installed and locked) passed; no advisory or abandoned package listed. Development-stack probe passed. |
| Flutter 3.50.1 | Offline enforced locks for customer, kitchen and resto_core; both localization generators, all three analyses and unit/widget suites passed. Customer 244, kitchen 21, shared 9 = 274 tests. No phone or emulator was modified for P14. |
| Dart 3.14.0 | All three flutter pub outdated JSON reports completed without changing locks. Current rows: 115 customer, 91 kitchen, 74 shared. No flagged current advisory, retraction or discontinuation. There are newer versions; no automatic upgrades. The dart pub audit subcommand is absent (exit 64 in each workspace); a dedicated Dart audit is **not** claimed. |
| Contract | No OpenAPI differences from the P13 merge. Local Prism 40 HTTP + 14 metadata checks, mock stopped afterwards. Redocly valid with 26 warnings. A stateless mock is not order or authorization evidence. |
| Other checks | Node smoke suite 26 passed. Python release preflight and two tests passed: identity, six permission texts, 19 iOS icon slots, nine store screenshots. Previous store code not supplied. P12 Gradle policy, negative gates and dry-run graph are [separate evidence](../release/README.md), not a compiled release. |
| Secrets and hosts | Pattern scan over all reachable local history including the preserved stash: 227 commits and 1,326 blobs before this documentation commit. No sensitive filenames or confirmed live secrets. Hits reviewed: blank templates, isolated CI inputs, external signing references and deliberately invalid Sentry DSNs in tests. No literal localhost, loopback IPv4 or resto.az match in application libraries, API routes, app bootstrap or backend app/config sources. This is not an independent security assessment. |

## Actual disposable exercises

1. **Load.** The first unmodified T23 run failed its k6 thresholds. Reproduced the post-P05 identity check separately: a phone-less fixture received 401 on order creation, a synthetic customer received 201. Corrected only the fixture, required SMS and push off and kept the original k6 gates. [Both clean reruns](../load-test.md) reached 200 peak VUs, 600 journeys, 1,800 HTTP requests and zero HTTP or journey failures each. Final HTTP p95 1,094.61 ms. This was slower than the last historical T23 result; repeat on the intended VPS before sizing.
2. **Fresh deployment and recovery.** Ran the local command from [GO_LIVE](../runbook/GO_LIVE.md), not the server command. New isolated project, no published ports, internally verified HTTPS, 8 services and 18 migrations. Restaurant import, private PDF for seven tables, private monitor relay, cached reactivation with worker/Reverb restart and isolated PostgreSQL restore all passed. Two probe rows totaled 3,500 qəpik; five retention guards passed and a tampered archive was rejected. RDB validation only. No previous-server release rollback, external backup transfer or Redis replay.
3. **Smoke on separate disposable targets.** Ran the actual [smoke tool](../runbook/SMOKE.md) using loopback HTTPS/WSS, ephemeral local trust, PostgreSQL/PostGIS, Redis, an isolated staging queue worker and private Reverb. Production mode passed only three public reads. A deliberately mismatched staging target failed at health and disabled SMS failed at OTP request as required. Neither created orders. LOCAL and staging with a test-only SMS adapter each passed an authenticated sandbox journey including table resolution, committed payment and matching private kitchen event. Database totals: two paid orders, two payout rows, no remaining customer bearer tokens. No external carrier or bank was contacted. The supplied staging configuration continues to disable SMS.
4. **Cleanup.** Each harness reported removal of its own disposable project. No matching test containers, networks or named volumes remained. Original development DB, Redis and PHP services remained healthy; environment file hashes were unchanged. The P11/P13 migrations have not been applied to persistent development data. Superseded T25 device work remains in its original stash, not in the product branch.

## Recheck from the repository root

Use the approved PHP/Flutter environments and isolated test stores described in [backend instructions](../../backend/AGENTS.md) and CI. Do not run destructive test commands against persistent services. The following additional commands do not authorize a public deployment:

~~~sh
node --test tools/smoke.test.mjs
python -B tools/check_release.py
python -B tools/test_check_release.py
python infra/load/run.py
bash infra/staging/deploy.sh --rehearse
~~~

Load and deployment rehearsal require the approved local Docker environment and should run separately. A real sandbox smoke journey needs a separate disposable target, approved origin, staff bearer, private QR and permitted test SMS delivery; do not paste them in reports. See [SMOKE](../runbook/SMOKE.md). The CLI test suites do not include store signing, native device acceptance or a remote production assessment.

## Integration record through P13

Each link below was checked against its exact Git SHA and event, with successful Backend and App jobs. Local merge parent continuity and equality of the merged tree with its PR head were rechecked. These are technical checks, not an independent reviewer or a claim of branch protection. P14 has its own PR and develop push run, which necessarily follow this document.

| Task | PR | Merge | PR CI | develop CI |
| --- | --- | --- | --- | --- |
| Prerequisite | [#51](https://github.com/IslamCabarli/Resto.az/pull/51) | 09b94fc8 | [51720159661](https://github.com/IslamCabarli/Resto.az/actions/runs/51720159661) | [51720618374](https://github.com/IslamCabarli/Resto.az/actions/runs/51720618374) |
| P01 | [#52](https://github.com/IslamCabarli/Resto.az/pull/52) | 3cba4d9e | [51721191024](https://github.com/IslamCabarli/Resto.az/actions/runs/51721191024) | [51721651494](https://github.com/IslamCabarli/Resto.az/actions/runs/51721651494) |
| P02 contract | [#53](https://github.com/IslamCabarli/Resto.az/pull/53) | 1d482489 | [51722788659](https://github.com/IslamCabarli/Resto.az/actions/runs/51722788659) | [51723233759](https://github.com/IslamCabarli/Resto.az/actions/runs/51723233759) |
| P02 | [#54](https://github.com/IslamCabarli/Resto.az/pull/54) | 9e810a1d | [51724996094](https://github.com/IslamCabarli/Resto.az/actions/runs/51724996094) | [51725413836](https://github.com/IslamCabarli/Resto.az/actions/runs/51725413836) |
| P03 | [#55](https://github.com/IslamCabarli/Resto.az/pull/55) | 5592986f | [51728150310](https://github.com/IslamCabarli/Resto.az/actions/runs/51728150310) | [51728606194](https://github.com/IslamCabarli/Resto.az/actions/runs/51728606194) |
| P04 | [#56](https://github.com/IslamCabarli/Resto.az/pull/56) | 44fad6aa | [51729830347](https://github.com/IslamCabarli/Resto.az/actions/runs/51729830347) | [51730229493](https://github.com/IslamCabarli/Resto.az/actions/runs/51730229493) |
| P05 contract | [#57](https://github.com/IslamCabarli/Resto.az/pull/57) | 86ea3428 | [51730967523](https://github.com/IslamCabarli/Resto.az/actions/runs/51730967523) | [51731436770](https://github.com/IslamCabarli/Resto.az/actions/runs/51731436770) |
| P05 | [#58](https://github.com/IslamCabarli/Resto.az/pull/58) | 5219cab2 | [51733091109](https://github.com/IslamCabarli/Resto.az/actions/runs/51733091109) | [51733537245](https://github.com/IslamCabarli/Resto.az/actions/runs/51733537245) |
| P06 | [#59](https://github.com/IslamCabarli/Resto.az/pull/59) | 2fd3efea | [51735926085](https://github.com/IslamCabarli/Resto.az/actions/runs/51735926085) | [51736338150](https://github.com/IslamCabarli/Resto.az/actions/runs/51736338150) |
| P07 | [#60](https://github.com/IslamCabarli/Resto.az/pull/60) | ea98a23c | [51740892764](https://github.com/IslamCabarli/Resto.az/actions/runs/51740892764) | [51741379549](https://github.com/IslamCabarli/Resto.az/actions/runs/51741379549) |
| P08 contract | [#61](https://github.com/IslamCabarli/Resto.az/pull/61) | 16eaee0b | [51910049127](https://github.com/IslamCabarli/Resto.az/actions/runs/51910049127) | [51910453538](https://github.com/IslamCabarli/Resto.az/actions/runs/51910453538) |
| P08 | [#62](https://github.com/IslamCabarli/Resto.az/pull/62) | baccf2e6 | [51911945196](https://github.com/IslamCabarli/Resto.az/actions/runs/51911945196) | [51912258162](https://github.com/IslamCabarli/Resto.az/actions/runs/51912258162) |
| P09 contract | [#63](https://github.com/IslamCabarli/Resto.az/pull/63) | de55199e | [51912942009](https://github.com/IslamCabarli/Resto.az/actions/runs/51912942009) | [51913267595](https://github.com/IslamCabarli/Resto.az/actions/runs/51913267595) |
| P09 | [#64](https://github.com/IslamCabarli/Resto.az/pull/64) | 0133d811 | [51914414602](https://github.com/IslamCabarli/Resto.az/actions/runs/51914414602) | [51914781785](https://github.com/IslamCabarli/Resto.az/actions/runs/51914781785) |
| P10 contract | [#65](https://github.com/IslamCabarli/Resto.az/pull/65) | 0d3798c4 | [51915526431](https://github.com/IslamCabarli/Resto.az/actions/runs/51915526431) | [51915849486](https://github.com/IslamCabarli/Resto.az/actions/runs/51915849486) |
| P10 | [#66](https://github.com/IslamCabarli/Resto.az/pull/66) | 5d3620ef | [51917399621](https://github.com/IslamCabarli/Resto.az/actions/runs/51917399621) | [51917768604](https://github.com/IslamCabarli/Resto.az/actions/runs/51917768604) |
| P11 | [#67](https://github.com/IslamCabarli/Resto.az/pull/67) | 920f349e | [51919860798](https://github.com/IslamCabarli/Resto.az/actions/runs/51919860798) | [51920164918](https://github.com/IslamCabarli/Resto.az/actions/runs/51920164918) |
| P12 | [#68](https://github.com/IslamCabarli/Resto.az/pull/68) | c29c8ae9 | [51921236167](https://github.com/IslamCabarli/Resto.az/actions/runs/51921236167) | [51921615540](https://github.com/IslamCabarli/Resto.az/actions/runs/51921615540) |
| P13 contract | [#69](https://github.com/IslamCabarli/Resto.az/pull/69) | 9018156f | [51922296916](https://github.com/IslamCabarli/Resto.az/actions/runs/51922296916) | [51922628057](https://github.com/IslamCabarli/Resto.az/actions/runs/51922628057) |
| P13 | [#70](https://github.com/IslamCabarli/Resto.az/pull/70) | 7df98a6e | [51923623769](https://github.com/IslamCabarli/Resto.az/actions/runs/51923623769) | [51923992330](https://github.com/IslamCabarli/Resto.az/actions/runs/51923992330) |
