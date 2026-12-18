---
name: tst-memory-cpu-flamegraph-profiling
description: >-
  Use when: An endpoint, worker, or build step is CPU-bound and slow, and guessing at optimizations has failed. Identifies exact CPU hotspots, event-loop blocks, and memory leaks using CPU flamegraphs and heap snapshots before applying targeted optimizations. Produces: Baseline and post-fix CPU flamegraph or heap snapshot comparison. | Kích hoạt khi cần: Phân tích nghẽn CPU và rò rỉ bộ nhớ với Flamegraph - Xác định chính xác điểm nóng CPU, nghẽn event-loop và rò rỉ bộ nhớ bằng CPU flamegraph cùng heap snapshot trước khi tối ưu hóa mục tiêu..
---

# Profiling CPU Bottlenecks and Heap Allocations with Flamegraphs (Phân tích nghẽn CPU và rò rỉ bộ nhớ với Flamegraph)

> **Language Rule / Quy tắc ngôn ngữ:** Respond in the user's language (English or Vietnamese) or bilingually when requested.
> **Category / Danh mục:** Testing, Debugging & Quality | **Repository:** `vbc-official/tst-memory-cpu-flamegraph-profiling`
> **VI Summary:** Xác định chính xác điểm nóng CPU, nghẽn event-loop và rò rỉ bộ nhớ bằng CPU flamegraph cùng heap snapshot trước khi tối ưu hóa mục tiêu.

## 1. When to Use / Khi nào kích hoạt
- An endpoint, worker, or build step is CPU-bound and slow, and guessing at optimizations has failed.
- Process RSS or heap memory grows monotonically over time, leading to OOM kills or severe GC pauses.
- Verifying with before/after measurements that a performance fix actually reduced CPU time or allocations.

## 2. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn
- Always profile under realistic workload before optimizing; intuition about bottlenecks is frequently wrong.
- Read CPU flamegraphs by looking for wide plateaus (self-time or inclusive-time hot functions), not tall narrow stacks.
- Diagnose memory leaks by taking 3 heap snapshots (baseline, after warmup + GC, after repeated load + GC) and comparing retained objects.
- Verify every optimization with a benchmark or before/after profile under identical workload.

## 3. Required Inputs / Dữ liệu đầu vào
| Input Field | Requirement & Format |
| :--- | :--- |
| **Target Process** | Node.js, Python, Go, Rust, or browser workload to profile. |
| **Profiler Tool** | `clinic flame` / `0x` / `--cpu-prof`, `py-spy`, `pprof`, or Chrome DevTools Performance/Memory. |
| **Workload Driver** | Reproducible script or k6 scenario that exercises the slow or leaking path. |
| **Baseline Metrics** | Current latency, CPU %, heap size, and GC pause duration. |

## 4. Step-by-Step Workflow / Quy trình thực hiện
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

## 5. Rules, Formulas & Guardrails / Quy tắc kiểm soát
- Measure-First Rule: Zero premature micro-optimizations without a supporting profile or benchmark.
- 3-Snapshot Leak Rule: Only objects that survive GC across multiple load cycles are true leaks.
- Bounded-Cache Rule: Every in-memory cache must have a max size or TTL eviction policy.

## 6. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu
### Common Pitfalls to Avoid
- [!] Profiling in debug/dev mode with source maps or unminified dev checks, which distorts hot paths.
- [!] Confusing normal allocation churn before GC with an actual memory leak.
- [!] Optimizing a function that only accounts for 2% of total CPU time while ignoring a 70% plateau.

### Verification Checklist
- [ ] Baseline and post-fix CPU flamegraph or heap snapshot comparison.
- [ ] Identified root hotspot or retaining path.
- [ ] Targeted optimization with bounded memory/cache behavior.
- [ ] Verified before/after latency, CPU, or heap improvement metrics.
