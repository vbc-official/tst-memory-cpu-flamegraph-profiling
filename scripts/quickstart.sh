#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="115"
SKILL_SLUG="tst-memory-cpu-flamegraph-profiling"
REPO_URL="https://github.com/vbc-official/tst-memory-cpu-flamegraph-profiling.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Target Process" "Node.js, Python, Go, Rust, or browser workload to profile."
  printf '  - %s: %s\n' "Profiler Tool" "`clinic flame` / `0x` / `--cpu-prof`, `py-spy`, `pprof`, or Chrome DevTools Performance/Memory."
  printf '  - %s: %s\n' "Workload Driver" "Reproducible script or k6 scenario that exercises the slow or leaking path."
  printf '  - %s: %s\n' "Baseline Metrics" "Current latency, CPU %, heap size, and GC pause duration."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Baseline and post-fix CPU flamegraph or heap snapshot comparison."
  printf '%s\n' "2. [ ] Identified root hotspot or retaining path."
  printf '%s\n' "3. [ ] Targeted optimization with bounded memory/cache behavior."
  printf '%s\n' "4. [ ] Verified before/after latency, CPU, or heap improvement metrics."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
