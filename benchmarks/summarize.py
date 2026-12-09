#!/usr/bin/env python3
"""Summarize benchmark runs.

Usage: summarize.py <results-dir>

Reads every <id>.meta.json and its <id>.session.json, prints one row per run,
then per-task medians and the LeanLoop / plain cost ratio.
"""
import json
import statistics
import sys
from pathlib import Path


def tool_counts(stream_path: Path):
    """Count tool calls in the stream-json log: main session vs inside subagents,
    plus which agent types were requested."""
    main = sub = 0
    agents = {}
    if not stream_path.exists():
        return {"tools_main": None, "tools_sub": None, "agents": {}}
    for line in stream_path.read_text().splitlines():
        try:
            e = json.loads(line)
        except ValueError:
            continue
        if e.get("type") != "assistant":
            continue
        for block in (e.get("message") or {}).get("content") or []:
            if block.get("type") != "tool_use":
                continue
            if e.get("parent_tool_use_id"):
                sub += 1
            else:
                main += 1
            if block.get("name") in ("Agent", "Task"):
                kind = (block.get("input") or {}).get("subagent_type", "default")
                agents[kind] = agents.get(kind, 0) + 1
    return {"tools_main": main, "tools_sub": sub, "agents": agents}


def load_runs(results: Path):
    runs = []
    for meta_path in sorted(results.glob("*.meta.json")):
        meta = json.loads(meta_path.read_text())
        session_path = results / f"{meta['id']}.session.json"
        try:
            session = json.loads(session_path.read_text())
        except (OSError, json.JSONDecodeError):
            session = {}
        per_model = {}
        for model, u in (session.get("modelUsage") or {}).items():
            per_model[model] = {
                "input": u.get("inputTokens", 0),
                "output": u.get("outputTokens", 0),
                "cache_read": u.get("cacheReadInputTokens", 0),
                "cache_write": u.get("cacheCreationInputTokens", 0),
                "cost_usd": u.get("costUSD", 0.0),
            }
        stats = session.get("subagent_stats") or {}
        tools = tool_counts(results / f"{meta['id']}.stream.jsonl")
        runs.append({
            "id": meta["id"],
            "task": meta["task"],
            "arm": meta["arm"],
            "correct": meta["grade"].get("correct", False),
            "cost_usd": session.get("total_cost_usd"),
            "turns": session.get("num_turns"),
            "duration_s": round((session.get("duration_ms") or 0) / 1000),
            "subagents": stats.get("spawned", 0),
            "error": session.get("is_error", True) or meta["exit"] != 0,
            "per_model": per_model,
            **tools,
        })
    return runs


def main():
    results = Path(sys.argv[1])
    runs = load_runs(results)
    print("| Run | Correct | Cost USD | Turns | Subagents | Tool calls main/sub | Agent types | Time s | Tokens by model (in/out/cache-read/cache-write) |")
    print("|---|---|---|---|---|---|---|---|---|")
    for r in runs:
        models = "; ".join(
            f"{m}: {u['input']}/{u['output']}/{u['cache_read']}/{u['cache_write']}"
            for m, u in r["per_model"].items()
        )
        cost = f"{r['cost_usd']:.3f}" if r["cost_usd"] is not None else "n/a"
        agents = ", ".join(f"{k}x{v}" for k, v in r["agents"].items()) or "-"
        print(f"| {r['id']} | {r['correct']} | {cost} | {r['turns']} | {r['subagents']} | {r['tools_main']}/{r['tools_sub']} | {agents} | {r['duration_s']} | {models} |")

    print()
    print("| Task | Plain median USD | LeanLoop median USD | Ratio B/A | Plain correct | LeanLoop correct |")
    print("|---|---|---|---|---|---|")
    for task in sorted({r["task"] for r in runs}):
        arms = {}
        for arm in ("A", "B"):
            rs = [r for r in runs if r["task"] == task and r["arm"] == arm]
            costs = [r["cost_usd"] for r in rs if r["cost_usd"] is not None]
            arms[arm] = (
                statistics.median(costs) if costs else None,
                f"{sum(r['correct'] for r in rs)}/{len(rs)}",
            )
        a, b = arms["A"][0], arms["B"][0]
        ratio = f"{b / a:.2f}" if a and b else "n/a"
        fmt = lambda x: f"{x:.3f}" if x is not None else "n/a"
        print(f"| {task} | {fmt(a)} | {fmt(b)} | {ratio} | {arms['A'][1]} | {arms['B'][1]} |")


if __name__ == "__main__":
    main()
