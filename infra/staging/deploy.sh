#!/usr/bin/env bash
# One command from a dedicated, trusted, clean server checkout. No push.
set -euo pipefail
cd "$(dirname "$0")/../.."
if [[ $# == 1 && $1 == --rehearse ]]; then
    # Only a random, local, disposable Docker project. No server checkout or network mutation.
    exec "${PYTHON:-python3}" infra/staging/rehearse.py
fi
branch=${RESTO_BRANCH:-develop}
sha=${1:-}
[[ $sha =~ ^[a-f0-9]{40}$ ]] || { echo "Pass the reviewed green $branch SHA." >&2; exit 2; }
[ "$(git branch --show-current)" = "$branch" ] && [ -z "$(git status --porcelain)" ] || { echo "Requires clean $branch." >&2; exit 1; }
[ -d /etc/resto ] && [ -f /etc/resto/staging.env ] || { echo 'Server configuration required.' >&2; exit 1; }
exec 8> /etc/resto/deploy.lock
flock -n 8 || { echo 'Deployment in progress.' >&2; exit 1; }
git fetch --no-tags origin "refs/heads/$branch:refs/remotes/origin/$branch"
[ "$(git rev-parse "origin/$branch")" = "$sha" ] || { echo "Remote $branch changed; review first." >&2; exit 1; }
git merge-base --is-ancestor HEAD "$sha"
git merge --ff-only "$sha"
[ "$(git rev-parse HEAD)" = "$sha" ]
exec env RESTO_BRANCH="$branch" bash infra/staging/ops.sh deploy
