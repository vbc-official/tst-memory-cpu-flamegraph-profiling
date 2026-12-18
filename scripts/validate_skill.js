#!/usr/bin/env node
"use strict";

const fs = require("fs");
const path = require("path");

const SKILL_SPEC = {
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
};

function buildTemplate() {
  const tpl = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    tpl[item.field] = "";
  }
  return tpl;
}

function validateInput(payload) {
  const present = [];
  const missing = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const val = payload[item.field];
    if (val === undefined || val === null || String(val).trim() === "") missing.push(item.field);
    else present.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const score = total > 0 ? Math.round((present.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missing.length === 0, readinessPercent: score, presentFields: present, missingFields: missing };
}

function main() {
  const args = process.argv.slice(2);
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const target = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(target, JSON.stringify(buildTemplate(), null, 2) + "\n", "utf8");
    console.log("Created template:", target);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const result = validateInput(JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")));
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  if (args.includes("--checklist")) {
    SKILL_SPEC.checklist.forEach((item, i) => console.log(`${i + 1}. [ ] ${item}`));
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    requiredFields: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (require.main === module) {
  main();
}

module.exports = { SKILL_SPEC, buildTemplate, validateInput };
