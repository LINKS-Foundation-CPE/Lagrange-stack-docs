#!/bin/sh
# Refuse to publish history that contains the internal development/ folder.
#
# Two ways to run it:
#   - as a pre-commit pre-push hook (see .pre-commit-config.yaml): it checks the
#     ref being pushed when the target is the `public` branch or any GitHub
#     remote, and does nothing for other pushes;
#   - by hand or in CI: scripts/check-no-development.sh <ref>
#
# It checks every commit reachable from the ref, not only the tip: a commit that
# adds development/ and a later one that removes it would still publish it.
set -eu

FOLDER=development

check_ref() {
  ref=$1
  hits=$(git log --format='%h %s' --name-only "$ref" -- "$FOLDER/" | head -20)
  if [ -n "$hits" ]; then
    echo "REFUSED: $ref contains commits touching $FOLDER/ (internal, never public):" >&2
    echo "$hits" >&2
    echo "Rebuild the branch from cherry-picks that do not touch $FOLDER/." >&2
    exit 1
  fi
  echo "ok: no $FOLDER/ in the history of $ref"
}

if [ $# -ge 1 ]; then
  check_ref "$1"
  exit 0
fi

# pre-commit pre-push mode
branch=${PRE_COMMIT_REMOTE_BRANCH:-}
url=${PRE_COMMIT_REMOTE_URL:-}
# pre-commit does not always set TO_REF (e.g. for some new branches); fall back
# to the local ref being pushed, then to HEAD.
to=${PRE_COMMIT_TO_REF:-${PRE_COMMIT_LOCAL_BRANCH:-HEAD}}
case "$url" in
  *github.com*) guarded=yes ;;
  *) case "$branch" in
       refs/heads/public|public) guarded=yes ;;
       *) guarded=no ;;
     esac ;;
esac
if [ "$guarded" = no ]; then
  exit 0
fi
case "$to" in
  0000000000000000000000000000000000000000) exit 0 ;;  # deleting a ref
esac
check_ref "$to"
