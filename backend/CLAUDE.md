# Resto Laravel backend workspace instructions

The current specification and task status are in `../docs/MASTER_PLAN.md`.
Murad (`mmmurto`) is the sole developer. Historical handoff questions are not the current plan.

## Approved local runtime (2026-12-10)

Murad explicitly approved project-scoped Docker PHP 8.4 + Composer instead of Laragon.
Use `../infra/docker-compose.yml`; no host PHP installation is required.
Do not run the old PHP 8.5 bootstrap installer or automatically add Laravel Boost.
Those generated bootstrap instructions conflicted with the approved master plan.

From the repository root, verify the actual runtime before backend work:

```sh
docker compose -f infra/docker-compose.yml exec -T php php -v
docker compose -f infra/docker-compose.yml exec -T php composer --version
```

## Task and quality rules

- Work on one master-plan task at a time. Murad approved sequential tasks in the same conversation on 2026-12-11; a new chat is not required. T01 is complete; T02 is API infrastructure, not real auth/logout (T03) or restaurant business work.
- Start the task branch from develop and open a PR into develop only. Never push directly to develop/main or force push.
- Keep Laravel 13 and PHP 8.4; new application code must also be compatible with PHP 8.3.
- Check Packagist before adding a dependency. Keep dependency changes project-scoped.
- Keep Composer advisory blocking and audit failure enabled; do not add package/advisory/severity ignores silently. T01 Laravel 13.46 passed a fresh unfiltered audit, so the two previously proposed metadata exceptions were not retained. Recheck dependencies before release.
- Never edit a merged migration. Add a new migration. Never commit .env, keys, tokens or real payment/SMS credentials.
- API changes require an additive contract/<topic> PR series as specified by the master plan. T02 adds the health/logout contract separately; real logout implementation belongs to T03.
- Run the backend gates before merging:

```sh
docker compose -f infra/docker-compose.yml exec -T php php artisan test
docker compose -f infra/docker-compose.yml exec -T php ./vendor/bin/pint --test
```

Update the master-plan checkbox and add the three-line handoff LOG entry when the task is genuinely complete.
Do not claim provider, SMS, payment, deployment or device checks that were not performed.
