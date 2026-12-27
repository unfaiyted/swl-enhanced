#!/bin/bash
# ./worktree.sh <name>   a second working copy on branch <name>, sharing the downloaded tools
set -e; cd "$(dirname "$0")"; W="$(dirname "$PWD")/swl-controller-wt/$1"; [ -n "$1" ] || { sed -n 2p "$0"; exit 1; }
git worktree add -q -b "$1" "$W"
for d in toolchain toolchain-as2 vendor ui/api; do ln -s "$PWD/$d" "$W/$d"; done; echo "$W"
