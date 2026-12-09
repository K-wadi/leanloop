#!/usr/bin/env bash
# Usage: run.sh <task-dir> <A|B> <run-id> <fixture-dir> <out-dir>
#
# Runs one benchmark session and grades it.
#   A = plain Claude Code. B = /leanloop with the LeanLoop plugin loaded.
#
# Required environment:
#   BENCH_CONFIG_DIR  logged-in Claude config folder with no user settings, skills or plugins
#   BENCH_WORK_ROOT   folder for per-run copies of the test project
#   NODE24_BIN        folder containing a Node 24 `node` binary
#   PNPM_ENTRY        path to pnpm 12.3.4's bin/pnpm.mjs
# Optional:
#   BENCH_MODEL (default sonnet), BENCH_BUDGET_USD (default 5)
set -euo pipefail
TASK="$(cd "$1" && pwd)"; ARM="$2"; RUN="$3"; FIXTURE="$4"; OUT="$5"
HERE="$(cd "$(dirname "$0")" && pwd)"
PLUGIN_DIR="$(cd "$HERE/.." && pwd)"
MODEL="${BENCH_MODEL:-sonnet}"
BUDGET="${BENCH_BUDGET_USD:-5}"
NAME="$(basename "$TASK")"
ID="$NAME-$ARM-$RUN"
WORK="$BENCH_WORK_ROOT/$ID"
mkdir -p "$OUT"

# Same toolchain for the agent and the grader: Node 24 and a `pnpm` shim.
# Dependencies are installed in the fixture and the sandbox has no internet. Real
# pnpm re-verifies the install whenever the project folder moves and then tries to
# fetch packages, so the shim runs installed binaries and package.json scripts
# directly, skips install commands, and only falls back to offline pnpm otherwise.
SHIM="$BENCH_WORK_ROOT/.bin"
mkdir -p "$SHIM"
cat > "$SHIM/pnpm" <<SHIMEOF
#!/usr/bin/env bash
export PATH="\$PWD/node_modules/.bin:\$PATH"
case "\$1" in
  install|i|add|update|up|remove|rm)
    echo "pnpm: dependencies are already installed and there is no network access; skipped '\$1'." >&2
    exit 0 ;;
  run|exec) shift ;;
esac
if [ -x "node_modules/.bin/\$1" ]; then
  exec "node_modules/.bin/\$1" "\${@:2}"
fi
SCRIPT="\$(node -e 'try{const s=require(process.cwd()+"/package.json").scripts||{};process.stdout.write(s[process.argv[1]]||"")}catch{}' "\$1")"
if [ -n "\$SCRIPT" ]; then
  shift
  exec sh -c "\$SCRIPT \\"\\\$@\\"" sh "\$@"
fi
export npm_config_offline=true npm_config_update_notifier=false
exec "$NODE24_BIN/node" "$PNPM_ENTRY" "\$@"
SHIMEOF
chmod +x "$SHIM/pnpm"
export PATH="$SHIM:$NODE24_BIN:$PATH"
export PNPM=pnpm

"$HERE/prepare.sh" "$TASK" "$FIXTURE" "$WORK"

PROMPT="$(cat "$TASK/prompt.md")"
EXTRA=()
if [ "$ARM" = "B" ]; then
  PROMPT="/leanloop:leanloop $PROMPT"
  EXTRA=(--plugin-dir "$PLUGIN_DIR")
fi

# Bash runs in Claude Code's sandbox (writes limited to the work folder, no
# internet, local ports allowed for the test servers), so no permission prompts
# are needed. File tools and subagents are allowed outright.
SETTINGS='{"sandbox":{"enabled":true,"autoAllowBashIfSandboxed":true,"network":{"allowLocalBinding":true}},"permissions":{"allow":["Read","Edit","Write","Grep","Glob","Agent","Task","TodoWrite"]}}'

START="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
set +e
( cd "$WORK" && CLAUDE_CONFIG_DIR="$BENCH_CONFIG_DIR" claude -p "$PROMPT" \
    --output-format stream-json --verbose --no-session-persistence --strict-mcp-config \
    --model "$MODEL" --max-budget-usd "$BUDGET" \
    --settings "$SETTINGS" ${EXTRA[@]+"${EXTRA[@]}"} ) > "$OUT/$ID.stream.jsonl" 2> "$OUT/$ID.stderr.log"
EXIT=$?
set -e

# The last "result" event in the stream is the same object --output-format json returns.
python3 -c 'import json,sys
last={}
for line in open(sys.argv[1]):
    try: e=json.loads(line)
    except ValueError: continue
    if e.get("type")=="result": last=e
json.dump(last,open(sys.argv[2],"w"))' "$OUT/$ID.stream.jsonl" "$OUT/$ID.session.json"

GRADE="$("$HERE/grade.sh" "$TASK" "$WORK")"

# Keep the agent's changes for audit, then delete the work folder so later runs
# can't read or copy from it.
git -C "$WORK" add -A >/dev/null 2>&1
git -C "$WORK" diff --cached > "$OUT/$ID.diff" 2>/dev/null || true
rm -rf "$WORK"
printf '{"id":"%s","task":"%s","arm":"%s","run":"%s","start":"%s","exit":%d,"claude_version":"%s","model":"%s","budget_usd":%s,"grade":%s}\n' \
  "$ID" "$NAME" "$ARM" "$RUN" "$START" "$EXIT" "$(claude --version | head -1)" "$MODEL" "$BUDGET" "$GRADE" \
  > "$OUT/$ID.meta.json"
cat "$OUT/$ID.meta.json"
