#!/usr/bin/env bash
# One command from a dedicated, trusted, clean server checkout. No push.
set -euo pipefail
cd "$(dirname "$0")/../.."
if [[ $# == 1 && $1 == --rehearse ]]; then
    # Only a random, local, disposable Docker project. No server checkout or network mutation.
    exec "${PYTHON:-python3}" infra/staging/rehearse.py
fi
sha=${1:-}
[[ $sha =~ ^[a-f0-9]{40}$ ]] || { echo 'Pass the reviewed green develop SHA.' >&2; exit 2; }
[ "$(git branch --show-current)" = develop ] && [ -z "$(git status --porcelain)" ] || { echo 'Requires clean develop.' >&2; exit 1; }
[ -d /etc/resto ] && [ -f /etc/resto/staging.env ] || { echo 'Server configuration required.' >&2; exit 1; }
exec 8> /etc/resto/deploy.lock
flock -n 8 || { echo 'Deployment in progress.' >&2; exit 1; }
git fetch --no-tags origin refs/heads/develop:refs/remotes/origin/develop
[ "$(git rev-parse origin/develop)" = "$sha" ] || { echo 'Remote develop changed; review first.' >&2; exit 1; }
git merge-base --is-ancestor HEAD "$sha"
git merge --ff-only "$sha"
[ "$(git rev-parse HEAD)" = "$sha" ]
exec bash infra/staging/ops.sh deploy
