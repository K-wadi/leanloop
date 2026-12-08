#!/usr/bin/env bash
# Static check: the old name is gone from source and tests.
set -u
W="$1"
! grep -rqw canonicalPathname "$W/src" "$W/test"
