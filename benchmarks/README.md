# Benchmark method

Goal: measure how much plan usage LeanLoop saves compared with plain Claude Code on the same tasks, without losing correctness.

## Setup

- Same repo, same commit, same Claude Code version, same plan.
- Fresh session for every run (`/clear` before each).
- Arm A: plain prompt. Arm B: the same prompt prefixed with `/leanloop`.
- Run each task 3 times per arm and report the median.

## Tasks

| # | Type | Example |
|---|---|---|
| 1 | Rename | Rename a function used in 5+ files |
| 2 | Bug fix | Make one failing test pass |
| 3 | Feature | Add an endpoint with a test |
| 4 | Refactor | Split one large module into two |

## What to record

| Metric | How |
|---|---|
| Usage | `/usage` before and after each run (percentage of the session limit) |
| Tokens | `/cost` or the session transcript, if available on your plan |
| Correctness | The task's test passes, with no new failures in the suite |
| Wall time | Start to final answer |

## Results

Not measured yet. No numbers will be published here until the runs above are done.
