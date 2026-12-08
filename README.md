# LeanLoop

A token-efficient plan → execute → judge loop for Claude Code.

LeanLoop makes your main session a router. For every task it picks the cheapest model and effort level that can do the job correctly, hands the work to a bounded subagent, checks the evidence, and reroutes on failure based on what actually went wrong. A typo doesn't get escalated to Opus.

## Why

Claude Code usage limits run out fast when every task runs on the biggest model, subagents inherit that model, and failed attempts restart from scratch. LeanLoop targets those three leaks:

- **Per-task routing.** A rename goes to Haiku at low effort. An architecture change goes to Opus at high effort, with a stated reason.
- **Bounded briefs.** Workers get an objective, scope, files and a verification method. They never get the conversation history.
- **Diagnosed reroutes.** Failures are classified (`env_error`, `test_failure`, `scope_miss`, `logic_error`, ...). Each type maps to a fixed action: same worker, different worker, stronger model, or stop and ask.

## What's inside

| File | Role |
|---|---|
| `commands/leanloop.md` | The `/leanloop` command: router, routing table, reroute table, workflow |
| `agents/lean-scout.md` | Read-only locator (Haiku). Returns `file:line` pointers only |
| `agents/lean-executor.md` | Implementation worker, low effort |
| `agents/lean-executor-standard.md` | Implementation worker, medium effort |
| `agents/lean-executor-deep.md` | Implementation worker, high effort |

Model and effort are two separate dials. The model is chosen per call. Effort is fixed per agent profile.

## Install

As a plugin:

```bash
claude plugin marketplace add K-wadi/leanloop
claude plugin install leanloop@leanloop
```

Or manually, by copying the files:

```bash
git clone https://github.com/K-wadi/leanloop.git
cp leanloop/commands/leanloop.md ~/.claude/commands/
cp leanloop/agents/lean-*.md ~/.claude/agents/
```

Use one method, not both. Both define the same command name.

## Use

```text
/leanloop fix the failing date parser test in src/utils
/leanloop add a /health endpoint that returns build version and DB status
```

With the plugin install, the command may appear as `/leanloop:leanloop`.

LeanLoop finishes with three sections: **Shipped**, **Verified** (the commands it actually ran), and **Remaining**.

## Rules it enforces

- At most two workers at once. Never two writers on the same files.
- Workers never spawn workers.
- Opus only with a written reason.
- Corrections resume the same worker, with a maximum of two correction rounds.
- After two failures in one workstream, it stops and reports to you.

## Requirements

- Claude Code with subagent support.
- Optional: the Claude Code desktop app, for long workstreams run as separate sessions. Without it, LeanLoop falls back to subagents.

## Benchmark

See [`benchmarks/README.md`](benchmarks/README.md) for the method. Results will be published there once measured.

## License

MIT
