#!/usr/bin/env bash
# Sync branch v2 onto upstream/master, preserving the single i18n commit.
# Usage: ./sync.sh   (run on v2, with a Python + Django environment on PATH)
set -euo pipefail

branch="$(git rev-parse --abbrev-ref HEAD)"
if [ "$branch" != "v2" ]; then
    echo "Run on branch v2 (current: $branch)" >&2
    exit 1
fi

git fetch upstream

# The single doработка commit on top of upstream/master.
i18n_commit="$(git log --format=%H -1 upstream/master..HEAD)"
if [ -z "$i18n_commit" ]; then
    echo "v2 is already at upstream/master; nothing to preserve." >&2
    exit 1
fi

git reset --hard upstream/master

# Re-apply the i18n doработки. On conflict: resolve, then
#   git cherry-pick --continue
# and re-run the regeneration steps below.
if ! GIT_EDITOR=true git cherry-pick "$i18n_commit"; then
    echo "Conflicts while cherry-picking $i18n_commit — resolve them and continue." >&2
    exit 1
fi

export PYTHONPATH="test:src"
export DJANGO_SETTINGS_MODULE="test_project.settings"

python -m django makemessages -l ru --no-wrap
python -m django compilemessages
python -m django makemigrations --check --dry-run
python -s -m django test django_otp

echo "Sync done: v2 is upstream/master + i18n commit $i18n_commit"
