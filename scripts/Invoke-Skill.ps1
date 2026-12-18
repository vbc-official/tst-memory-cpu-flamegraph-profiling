<#
.SYNOPSIS
PowerShell runner for standalone skill repository tst-memory-cpu-flamegraph-profiling.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal', 'Playbook')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/tst-memory-cpu-flamegraph-profiling'
)

$ErrorActionPreference = 'Stop'
$SkillId = '115'
$SkillSlug = 'tst-memory-cpu-flamegraph-profiling'
$RepoUrl = 'https://github.com/vbc-official/tst-memory-cpu-flamegraph-profiling.git'

$RequiredInputs = @(
    @{ Field = 'Target Process'; Detail = 'Node.js, Python, Go, Rust, or browser workload to profile.' },
    @{ Field = 'Profiler Tool'; Detail = '`clinic flame` / `0x` / `--cpu-prof`, `py-spy`, `pprof`, or Chrome DevTools Performance/Memory.' },
    @{ Field = 'Workload Driver'; Detail = 'Reproducible script or k6 scenario that exercises the slow or leaking path.' },
    @{ Field = 'Baseline Metrics'; Detail = 'Current latency, CPU %, heap size, and GC pause duration.' }
)
$Checklist = @(
    'Baseline and post-fix CPU flamegraph or heap snapshot comparison.',
    'Identified root hotspot or retaining path.',
    'Targeted optimization with bounded memory/cache behavior.',
    'Verified before/after latency, CPU, or heap improvement metrics.'
)

$WorkflowSteps = @(
    @{ Step = 'Capture Baseline Metrics and Warm Up'; Actions = @('Run the workload driver for a short warmup so JIT compilation and caches stabilize.', 'Record baseline p95 latency, throughput, CPU utilization, and heap used.') },
    @{ Step = 'Record CPU Flamegraph or Heap Snapshot Diff'; Actions = @('For CPU: attach the sampling profiler (`node --cpu-prof`, `py-spy record`, `pprof`) during steady load and generate an interactive SVG flamegraph.', 'For Memory: force GC, capture Snapshot 1, run N iterations, force GC, capture Snapshot 2, and inspect objects allocated between snapshots that remain retained.') },
    @{ Step = 'Locate the Dominant Bottleneck'; Actions = @('Identify the widest frame(s) in the flamegraph (e.g., synchronous JSON parse, regex backtracking, N+1 serialization, unindexed scan).', 'In heap diffs, trace the retaining path (closured variables, unbounded `Map` caches, unremoved event listeners) preventing GC.') },
    @{ Step = 'Implement One Targeted Fix'; Actions = @('Optimize the identified hotspot (e.g., streaming, memoization with LRU bound, removing O(N^2) loop, fixing listener leak).', 'Keep the change focused so its impact can be measured cleanly.') },
    @{ Step = 'Re-Profile and Confirm Measurable Gain'; Actions = @('Re-run the exact same workload and profiler to capture the after-fix flamegraph or heap trajectory.', 'Document the before/after delta in CPU %, latency, or retained heap bytes.') }
)
$Rules = @(
    'Measure-First Rule: Zero premature micro-optimizations without a supporting profile or benchmark.',
    '3-Snapshot Leak Rule: Only objects that survive GC across multiple load cycles are true leaks.',
    'Bounded-Cache Rule: Every in-memory cache must have a max size or TTL eviction policy.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Profiling CPU Bottlenecks and Heap Allocations with Flamegraphs'
            Category = 'Testing, Debugging & Quality'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Playbook' {
        Write-Output "Playbook for $SkillSlug ($SkillId)"
        for ($i = 0; $i -lt $WorkflowSteps.Count; $i++) {
            Write-Output ("{0}. {1}" -f ($i + 1), $WorkflowSteps[$i].Step)
            foreach ($act in $WorkflowSteps[$i].Actions) { Write-Output "   - $act" }
        }
        Write-Output "Rules:"
        foreach ($r in $Rules) { Write-Output "  * $r" }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
