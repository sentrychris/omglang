#!/bin/bash
# Has GitHub tested exactly these files before? A pull request that was
# rebased on main and is merged gives main the same files, byte for byte,
# that its own run has just tested. To run it all again would only take the
# machines from the next pull request.
#
# At its end a run of CI for a pull request in which everything passed leaves
# a mark, an artifact that is called after the tree of the commit it tested:
# Git's name for what is in all of its files. This prints
#
#   all, language or some   with what such a run has tested these files (scripts/ci-systems.sh),
#                           the first of them if there were several
#   no                      none has, or nobody can tell
#
# The dry run of a release (.github/workflows/release.yml) leaves the same kind of
# mark with another word, "tried" for "tested". It has no "some".
#
# A mark counts only when it comes from a branch of this repository. In a fork
# anybody could make one.
#
# Usage: scripts/ci-tested.sh TREE [WORD]   with GITHUB_REPOSITORY and GH_TOKEN set
set -u

marks() {
    gh api "repos/$GITHUB_REPOSITORY/actions/artifacts?per_page=100&name=$1" --jq '.artifacts[]
        | select(.expired == false and .workflow_run.head_repository_id == .workflow_run.repository_id)
        | .name' 2>/dev/null
}

tree="${1:-}"
word="${2:-tested}"
if ! [[ "$tree" =~ ^[0-9a-f]{40,64}$ ]]; then echo no; exit 0; fi
for how in all language some; do
    if marks "$word-$how-$tree" | grep -qx "$word-$how-$tree"; then echo "$how"; exit 0; fi
done
echo no
