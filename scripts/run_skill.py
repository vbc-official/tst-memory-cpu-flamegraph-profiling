#!/usr/bin/env python3
"""Python runner and input validator for tst-memory-cpu-flamegraph-profiling."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "115",
  "slug": "tst-memory-cpu-flamegraph-profiling",
  "title": "Profiling CPU Bottlenecks and Heap Allocations with Flamegraphs",
  "description": "Identifies exact CPU hotspots, event-loop blocks, and memory leaks using CPU flamegraphs and heap snapshots before applying targeted optimizations.",
  "category": "Testing, Debugging & Quality",
  "language": "en",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Target Process",
      "detail": "Node.js, Python, Go, Rust, or browser workload to profile."
    },
    {
      "field": "Profiler Tool",
      "detail": "`clinic flame` / `0x` / `--cpu-prof`, `py-spy`, `pprof`, or Chrome DevTools Performance/Memory."
    },
    {
      "field": "Workload Driver",
      "detail": "Reproducible script or k6 scenario that exercises the slow or leaking path."
    },
    {
      "field": "Baseline Metrics",
      "detail": "Current latency, CPU %, heap size, and GC pause duration."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Capture Baseline Metrics and Warm Up",
      "actions": [
        "Run the workload driver for a short warmup so JIT compilation and caches stabilize.",
        "Record baseline p95 latency, throughput, CPU utilization, and heap used."
      ]
    },
    {
      "stepTitle": "Record CPU Flamegraph or Heap Snapshot Diff",
      "actions": [
        "For CPU: attach the sampling profiler (`node --cpu-prof`, `py-spy record`, `pprof`) during steady load and generate an interactive SVG flamegraph.",
        "For Memory: force GC, capture Snapshot 1, run N iterations, force GC, capture Snapshot 2, and inspect objects allocated between snapshots that remain retained."
      ]
    },
    {
      "stepTitle": "Locate the Dominant Bottleneck",
      "actions": [
        "Identify the widest frame(s) in the flamegraph (e.g., synchronous JSON parse, regex backtracking, N+1 serialization, unindexed scan).",
        "In heap diffs, trace the retaining path (closured variables, unbounded `Map` caches, unremoved event listeners) preventing GC."
      ]
    },
    {
      "stepTitle": "Implement One Targeted Fix",
      "actions": [
        "Optimize the identified hotspot (e.g., streaming, memoization with LRU bound, removing O(N^2) loop, fixing listener leak).",
        "Keep the change focused so its impact can be measured cleanly."
      ]
    },
    {
      "stepTitle": "Re-Profile and Confirm Measurable Gain",
      "actions": [
        "Re-run the exact same workload and profiler to capture the after-fix flamegraph or heap trajectory.",
        "Document the before/after delta in CPU %, latency, or retained heap bytes."
      ]
    }
  ],
  "rules": [
    "Measure-First Rule: Zero premature micro-optimizations without a supporting profile or benchmark.",
    "3-Snapshot Leak Rule: Only objects that survive GC across multiple load cycles are true leaks.",
    "Bounded-Cache Rule: Every in-memory cache must have a max size or TTL eviction policy."
  ],
  "pitfalls": [
    "Profiling in debug/dev mode with source maps or unminified dev checks, which distorts hot paths.",
    "Confusing normal allocation churn before GC with an actual memory leak.",
    "Optimizing a function that only accounts for 2% of total CPU time while ignoring a 70% plateau."
  ],
  "checklist": [
    "Baseline and post-fix CPU flamegraph or heap snapshot comparison.",
    "Identified root hotspot or retaining path.",
    "Targeted optimization with bounded memory/cache behavior.",
    "Verified before/after latency, CPU, or heap improvement metrics."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
