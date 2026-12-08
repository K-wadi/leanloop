#!/usr/bin/env bash
# Usage: prepare.sh <task-dir> <fixture-dir> <work-dir>
# Makes a fresh copy of the pinned test project for one run. Applies the task's
# setup.patch if present, then starts a new git history with a single commit so
# the agent can't see how the task was set up.
set -euo pipefail
TASK="$1"; FIXTURE="$2"; WORK="$3"
rm -rf "$WORK"
rsync -a --exclude .git "$FIXTURE/" "$WORK/"
if [ -f "$TASK/setup.patch" ]; then
  patch -s -p1 -d "$WORK" < "$TASK/setup.patch"
fi
git -C "$WORK" init -q
git -C "$WORK" add -A
git -C "$WORK" -c user.name=bench -c user.email=bench@localhost commit -q -m baseline
