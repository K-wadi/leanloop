#!/usr/bin/env bash
# Static check: no existing test file was changed.
set -u
W="$1"
git -C "$W" diff --quiet HEAD -- test
