#!/bin/sh
# pre-push gate (lefthook): typecheck and unit tests of exactly what is being pushed.
#
# Workspace rule 13 (D:/GDrive/proj-mgmt/docs/instruments-must-measure.md): the checks run on the
# working tree, so a pass says something about the pushed commits only when the tree IS those
# commits. Before 2026-11-29 the hook tested the tree as it stood: on 2026-11-22 an uncommitted
# test file failed typecheck and blocked the push of committed work, and a dirty tree could just
# as well have passed for commits that fail. Now the gate refuses (NOT MEASURED) when a pushed ref
# is not HEAD or the tree has changes, and otherwise measures HEAD.
#
# The steps run one package at a time (shared machine, AGENTS.md 3a) and without turbo, whose
# cache and logs would land under D:\GDrive. Replica pushes (git-push-replicas.ps1) skip this hook
# with --no-verify: a backup is not a publication.
set -eu

head=$(git rev-parse HEAD)
zero=0000000000000000000000000000000000000000

# git passes "<local ref> <local sha> <remote ref> <remote sha>" per ref on stdin.
while read -r local_ref local_sha remote_ref remote_sha; do
  [ "$local_sha" = "$zero" ] && continue # deleting a remote ref: nothing of ours to measure
  if [ "$local_sha" != "$head" ]; then
    echo "pre-push: NOT MEASURED - $local_ref ($local_sha) is not the checked-out HEAD ($head)."
    echo "  The checks run on the working tree. Check out $local_ref and push again."
    exit 1
  fi
done

if [ -n "$(git status --porcelain)" ]; then
  echo "pre-push: NOT MEASURED - the working tree differs from HEAD ($head):"
  git status --short | head -20
  echo "  The checks would test these files, not the pushed commits. Commit them, then push."
  exit 1
fi

echo "pre-push: measuring $head (typecheck, then unit tests; one package at a time)"
pnpm -r --workspace-concurrency=1 run typecheck
pnpm -r --workspace-concurrency=1 run test
echo "pre-push: measured $head: typecheck and unit tests pass"
