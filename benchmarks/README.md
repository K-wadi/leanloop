# Benchmark method

Goal: measure whether LeanLoop lowers the cost of Claude Code sessions compared with plain Claude Code on the same tasks, without lowering correctness.

The task list, grading rules and analysis below are fixed before any run. They change only with a dated note in this file.

## Changes

- **2026-12-09, after the first pilot (not counted in results):** the sandbox blocked local ports, so a third of the test suite failed inside it and every run spent turns working around it. Agents also guessed different test commands. Fixes: local ports allowed in the sandbox; one identical line added to every prompt naming the test and type-check commands; the full step-by-step log is now recorded. LeanLoop itself is unchanged.
- **2026-12-09, after the second pilot (not counted in results):** inside the sandbox, pnpm treated the copied dependencies as stale and tried to reinstall them over the network, and one run copied files from another run's folder. Fixes: a `pnpm` shim that runs installed binaries and `package.json` scripts directly and skips install commands; each run's folder is deleted after grading, and its code changes are kept as `<id>.diff`. LeanLoop itself is unchanged.
- **2026-12-09, after the third pilot (not counted in results):** a graded run failed on a 5-second timeout in a test file the task doesn't touch; replaying its saved changes passed the full suite 3 of 3 times. Rule added: if the full suite fails, it is rerun once, and the run counts as correct if the rerun passes. Such runs are marked `suite_retried`. LeanLoop itself is unchanged.

## Test project

- [`h3js/h3`](https://github.com/h3js/h3), tag `v2.0.8`, commit `f0e17808ac2439b6434bb10609a961067f4d555b`. MIT license. About 90 source files in `src/`, vitest tests.
- Chosen for multiple modules (enough code for exploration and routing to matter), fast single-runtime tests, a permissive license, and moderate popularity (less likely to be memorized than larger projects).
- h3 ships its own `CLAUDE.md` and `AGENTS.md`. They stay in place for both setups.
- Toolchain: Node 24 and pnpm 12.3.4 (h3's pinned versions), dependencies installed with `pnpm install --frozen-lockfile`. The full suite (3,112 tests) runs in about 5 seconds.

## Setups

| | A: plain | B: LeanLoop |
|---|---|---|
| Prompt | Task text | `/leanloop ` + the same task text |
| Plugins | None | LeanLoop only, loaded with `--plugin-dir` |
| Main model and effort | Sonnet, default effort | Sonnet, default effort |

Everything else is identical. The Claude Code version is recorded with every run.

## Isolation

Every run:

- Starts in a fresh copy of the test project, reset to the pinned commit, with dependencies installed from the lockfile.
- Runs headless: `claude -p --output-format json --no-session-persistence --strict-mcp-config`.
- Uses a separate, empty config folder (`CLAUDE_CONFIG_DIR`). No user `CLAUDE.md`, hooks, skills, commands, agents or other plugins.
- Has a spending cap (`--max-budget-usd`). Hitting the cap counts as a failed run.
- Runs shell commands inside Claude Code's sandbox (writes limited to the work folder, no internet, local ports allowed so the test servers can start), so no permission prompts are needed. File tools and subagents are allowed outright. Both setups get the same settings.
- Uses a `pnpm` shim that runs the installed binaries and `package.json` scripts directly and skips install commands, since dependencies are already installed and there is no network.
- Is deleted after grading, so later runs can't read it. The agent's code changes are kept as `<id>.diff`.

`run.sh <task> <A|B> <run-id> <fixture> <out-dir>` does all of the above for one run, grades it, and writes `<id>.stream.jsonl` (the full step-by-step log from `--output-format stream-json --verbose`), `<id>.session.json` (the final result event) and `<id>.meta.json` (grade, version, settings). `summarize.py <out-dir>` builds the tables.

## Tasks

Four tasks, one per type. Each is written so the answer can't be recalled from training data: the bug is planted, and the rename target is not a public API name.

| # | Type | Shape |
|---|---|---|
| 1 | Rename | Rename an internal utility used in 5+ files |
| 2 | Bug fix | Fix a planted bug that makes existing tests fail. The failing tests are in a different area from the root cause |
| 3 | Feature | Add a small, specified behavior to one utility |
| 4 | Refactor | Split one module into two without changing behavior |

Each task folder in `benchmarks/tasks/` holds `prompt.md` (the exact task text), `hidden.test.ts`, an optional `check.sh` (static check), an optional `setup.patch` (the planted bug) and `reference.patch` (a known-good solution used to validate the grader). None of these are inside the test project, so the agent can't see them.

- `prepare.sh <task> <fixture> <workdir>` makes the fresh copy for one run, applies `setup.patch`, and starts a new single-commit git history so the setup can't be read from `git log`.
- `grade.sh <task> <workdir>` prints one JSON line with the grading result.

## Grading

Graded on the outcome, not on how the agent got there.

- **Must start passing:** hidden tests for the task. They check public behavior, so any valid solution passes.
- **Must keep passing:** the full existing test suite (rerun once if it fails, see Changes), and the type check (`tsc --noEmit`).
- **Static check** where the task needs one: the old name is gone (rename), no existing test file changed (bug fix), the functions moved out of the old module (refactor).
- A run is correct only if all of these hold.
- Grader validation: every task's `reference.patch` grades correct, and every untouched starting point grades incorrect.

## Runs and order

- 3 runs per setup per task.
- Order alternates per task: A B B A A B.
- If plain-setup cost for a task varies by more than 25% across its 3 runs, 2 more runs per setup are added for that task. The 25% threshold is an assumption, not a sourced figure.
- A pilot comes first: 1 run per setup on 2 tasks, to check the harness and the test speed.

## Metrics

Taken from each run's JSON output.

| Metric | Field |
|---|---|
| Cost (primary) | `total_cost_usd` |
| Tokens per model | `modelUsage`: input, output, cache-read and cache-write tokens |
| Subagents | `subagent_stats` |
| Turns | `num_turns` |
| Wall time | `duration_ms` |
| Correctness | grading result above |

Dollar cost depends on the prices at run time. Tokens per model are reported so results can be re-priced later.

## Analysis

- Per task: mean and median cost for each setup, and the ratio B / A.
- Cost: paired permutation test on per-run differences within each task.
- Correctness: pass^3 per setup (correct in every run), plus the total correct-run counts compared with McNemar's exact test.
- LeanLoop's savings are claimed only if its correctness is not lower than plain.

## Reporting

- A summary table per task, plus the raw JSON of every run in `benchmarks/results/`.
- Scope stated plainly: one project, four tasks, one main-model setup. The results are evidence for this kind of codebase, not a general claim.

## Method sources

- Fresh headless session per run, token accounting by type, paired tests, sample fixed in advance: [FlowPlan (arXiv 2611.13241)](https://arxiv.org/html/2611.13241)
- Clean environment per trial, grade outcomes not paths, multiple trials, pass^k: [Anthropic, Demystifying evals for AI agents](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents)
- Run-to-run variance and the need for repeats: [On Randomness in Agentic Evals (arXiv 2602.07150)](https://arxiv.org/abs/2602.07150)
- Must-pass and must-keep-passing tests: [SWE-bench Verified](https://openai.com/index/introducing-swe-bench-verified/)
- Tests that reject valid solutions, and training leakage: [Why we no longer evaluate SWE-bench Verified](https://openai.com/index/why-we-no-longer-evaluate-swe-bench-verified/)
- Cost depends on prices at run time: [Aider leaderboards](https://aider.chat/docs/leaderboards)

## Results

Not measured yet. No numbers will be published here until the runs above are done.
