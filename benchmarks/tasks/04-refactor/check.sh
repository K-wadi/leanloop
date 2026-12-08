#!/usr/bin/env bash
# Static check: the four functions are defined in the new module and no longer in request.ts.
set -u
W="$1"
for f in getRequestHost getRequestProtocol getRequestURL getRequestIP; do
  grep -qE "export (async )?function $f\b" "$W/src/utils/request-origin.ts" || exit 1
  ! grep -qE "function $f\b" "$W/src/utils/request.ts" || exit 1
done
