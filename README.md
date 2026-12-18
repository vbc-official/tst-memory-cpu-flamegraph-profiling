# Profiling CPU Bottlenecks and Heap Allocations with Flamegraphs (Phân tích nghẽn CPU và rò rỉ bộ nhớ với Flamegraph)

> **Category / Danh mục:** Testing, Debugging & Quality | **Repository:** `vbc-official/tst-memory-cpu-flamegraph-profiling` | **License:** MIT

- **EN:** Identifies exact CPU hotspots, event-loop blocks, and memory leaks using CPU flamegraphs and heap snapshots before applying targeted optimizations.
- **VI:** **Phân tích nghẽn CPU và rò rỉ bộ nhớ với Flamegraph** - Xác định chính xác điểm nóng CPU, nghẽn event-loop và rò rỉ bộ nhớ bằng CPU flamegraph cùng heap snapshot trước khi tối ưu hóa mục tiêu.

---

## 1. Overview & Core Capabilities / Tổng quan & Chức năng

This bilingual SEO skill equips AI agents and practitioners with a complete, repeatable execution workflow for **Profiling CPU Bottlenecks and Heap Allocations with Flamegraphs** (**Phân tích nghẽn CPU và rò rỉ bộ nhớ với Flamegraph**):
1. **Input Schema Enforcement / Kiểm tra đầu vào:** Validates 4 required input fields before execution begins.
2. **Structured 5-Step Workflow / Quy trình 5 bước chuẩn:** Guides execution from discovery and standards checks through final deliverable generation.
3. **Guardrails & Quality Gate / Kiểm soát chất lượng:** Enforces domain rules, highlights common failure modes, and provides a 4-item verification checklist.

## 2. When to Use & Sample Prompts / Khi nào sử dụng & Câu lệnh mẫu

- An endpoint, worker, or build step is CPU-bound and slow, and guessing at optimizations has failed.
- Process RSS or heap memory grows monotonically over time, leading to OOM kills or severe GC pauses.
- Verifying with before/after measurements that a performance fix actually reduced CPU time or allocations.

**Sample Prompts (EN / VI):**
- *"Use `tst-memory-cpu-flamegraph-profiling` to execute Profiling CPU Bottlenecks and Heap Allocations with Flamegraphs for my current project."*
- *"Áp dụng skill `tst-memory-cpu-flamegraph-profiling` (Phân tích nghẽn CPU và rò rỉ bộ nhớ với Flamegraph) cho dự án hiện tại và xuất checklist nghiệm thu."*
- *"Generate the required input template and verification checklist for Profiling CPU Bottlenecks and Heap Allocations with Flamegraphs."*

## 3. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn

- Always profile under realistic workload before optimizing; intuition about bottlenecks is frequently wrong.
- Read CPU flamegraphs by looking for wide plateaus (self-time or inclusive-time hot functions), not tall narrow stacks.
- Diagnose memory leaks by taking 3 heap snapshots (baseline, after warmup + GC, after repeated load + GC) and comparing retained objects.
- Verify every optimization with a benchmark or before/after profile under identical workload.

## 4. Required Inputs / Dữ liệu đầu vào

| Input Field | Requirement & Format |
| :--- | :--- |
| **Target Process** | Node.js, Python, Go, Rust, or browser workload to profile. |
| **Profiler Tool** | `clinic flame` / `0x` / `--cpu-prof`, `py-spy`, `pprof`, or Chrome DevTools Performance/Memory. |
| **Workload Driver** | Reproducible script or k6 scenario that exercises the slow or leaking path. |
| **Baseline Metrics** | Current latency, CPU %, heap size, and GC pause duration. |

**Sample JSON Payload (`input.json`):**
```json
{
  "Target Process": "<Node.js, Python, Go, Rust, or browser workload t>",
  "Profiler Tool": "<`clinic flame` / `0x` / `--cpu-prof`, `py-spy`, >",
  "Workload Driver": "<Reproducible script or k6 scenario that exercise>",
  "Baseline Metrics": "<Current latency, CPU %, heap size, and GC pause >"
}
```

## 5. Step-by-Step Workflow / Quy trình thực hiện từng bước

### Step 1: Capture Baseline Metrics and Warm Up
  - Run the workload driver for a short warmup so JIT compilation and caches stabilize.
  - Record baseline p95 latency, throughput, CPU utilization, and heap used.

### Step 2: Record CPU Flamegraph or Heap Snapshot Diff
  - For CPU: attach the sampling profiler (`node --cpu-prof`, `py-spy record`, `pprof`) during steady load and generate an interactive SVG flamegraph.
  - For Memory: force GC, capture Snapshot 1, run N iterations, force GC, capture Snapshot 2, and inspect objects allocated between snapshots that remain retained.

### Step 3: Locate the Dominant Bottleneck
  - Identify the widest frame(s) in the flamegraph (e.g., synchronous JSON parse, regex backtracking, N+1 serialization, unindexed scan).
  - In heap diffs, trace the retaining path (closured variables, unbounded `Map` caches, unremoved event listeners) preventing GC.

### Step 4: Implement One Targeted Fix
  - Optimize the identified hotspot (e.g., streaming, memoization with LRU bound, removing O(N^2) loop, fixing listener leak).
  - Keep the change focused so its impact can be measured cleanly.

### Step 5: Re-Profile and Confirm Measurable Gain
  - Re-run the exact same workload and profiler to capture the after-fix flamegraph or heap trajectory.
  - Document the before/after delta in CPU %, latency, or retained heap bytes.

## 6. Rules, Formulas & Guardrails / Quy tắc & Định mức kiểm soát

- Measure-First Rule: Zero premature micro-optimizations without a supporting profile or benchmark.
- 3-Snapshot Leak Rule: Only objects that survive GC across multiple load cycles are true leaks.
- Bounded-Cache Rule: Every in-memory cache must have a max size or TTL eviction policy.

## 7. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu

### Common Pitfalls to Avoid
- [!] Profiling in debug/dev mode with source maps or unminified dev checks, which distorts hot paths.
- [!] Confusing normal allocation churn before GC with an actual memory leak.
- [!] Optimizing a function that only accounts for 2% of total CPU time while ignoring a 70% plateau.

### Verification Checklist
- [ ] Baseline and post-fix CPU flamegraph or heap snapshot comparison.
- [ ] Identified root hotspot or retaining path.
- [ ] Targeted optimization with bounded memory/cache behavior.
- [ ] Verified before/after latency, CPU, or heap improvement metrics.

## 8. Installation & Repository Layout / Hướng dẫn Cài đặt & Cấu trúc Kho

### Quick Install / Cài đặt nhanh
```bash
git clone https://github.com/vbc-official/tst-memory-cpu-flamegraph-profiling.git
```

- **Antigravity Plugin:** Copy this repository into `%USERPROFILE%\.gemini\config\plugins\tst-memory-cpu-flamegraph-profiling` (Windows) or `~/.gemini/config/plugins/tst-memory-cpu-flamegraph-profiling` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** Copy `skills/tst-memory-cpu-flamegraph-profiling/` into `.agents/skills/tst-memory-cpu-flamegraph-profiling` or `.claude/skills/tst-memory-cpu-flamegraph-profiling`.

### Repository Layout / Cấu trúc tệp
```text
tst-memory-cpu-flamegraph-profiling/
├── SKILL.md                              # Bilingual EN/VI agent instruction specification
├── skills/tst-memory-cpu-flamegraph-profiling/SKILL.md         # Plugin-compatible skill path
├── plugin.json                           # Antigravity plugin manifest
├── README.md                             # Bilingual EN/VI user & SEO guide
└── assets/icon.svg
```

## License / Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
