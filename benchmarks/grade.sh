#!/usr/bin/env bash
# Usage: grade.sh <task-dir> <work-dir>
# Prints one JSON line. A run is correct only if the hidden tests, the full test
# suite, the type check and the task's static check all pass.
# Needs Node 24 on PATH. Override the pnpm command with PNPM=...
set -uo pipefail
TASK="$1"; WORK="$2"
PNPM="${PNPM:-npx -y pnpm@12.3.4}"
case "$(node --version)" in v24.*) ;; *) echo '{"error":"Node 24 required"}'; exit 2;; esac

cp "$TASK/hidden.test.ts" "$WORK/test/_bench_hidden.test.ts"
cd "$WORK"
$PNPM vitest --run test/_bench_hidden.test.ts >/dev/null 2>&1 && hidden=true || hidden=false
# The full suite has timing-sensitive tests (5 s timeouts). On failure it is rerun
# once; the run counts as correct if the rerun passes, and suite_retried records it.
suite_retried=false
if $PNPM vitest --run >/dev/null 2>&1; then
  suite=true
else
  suite_retried=true
  $PNPM vitest --run >/dev/null 2>&1 && suite=true || suite=false
fi
$PNPM tsc --noEmit >/dev/null 2>&1 && typecheck=true || typecheck=false
rm -f "$WORK/test/_bench_hidden.test.ts"
if [ -x "$TASK/check.sh" ]; then
  "$TASK/check.sh" "$WORK" && static=true || static=false
else
  static=true
fi
correct=false
[ "$hidden$suite$typecheck$static" = truetruetruetrue ] && correct=true
printf '{"task":"%s","hidden":%s,"suite":%s,"suite_retried":%s,"typecheck":%s,"static":%s,"correct":%s}\n' \
  "$(basename "$TASK")" "$hidden" "$suite" "$suite_retried" "$typecheck" "$static" "$correct"
