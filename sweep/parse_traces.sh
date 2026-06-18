#!/bin/bash
# Summarize actual resource use from each sweep run's trace.tsv.
# Usage: bash sweep/parse_traces.sh
set -euo pipefail
BASE=/rsstu/users/r/rrellan/BZea/brbseq

for N in 1 4 8 16; do
  T="$BASE/results_sweep/n${N}/pipeline_info/trace.tsv"
  echo "==================== N=${N} samples ===================="
  if [[ ! -s "$T" ]]; then echo "  (no trace yet: $T)"; continue; fi
  # columns: name status exit realtime %cpu peak_rss peak_vmem  (header-driven)
  awk -F'\t' '
    NR==1{ for(i=1;i<=NF;i++) c[$i]=i; next }
    {
      proc=$c["name"]; sub(/ \(.*/,"",proc)         # strip per-task tag
      rss=$c["peak_rss"]; cpu=$c["%cpu"]; rt=$c["realtime"]; st=$c["status"]
      printf "  %-34s %-9s cpu=%-7s time=%-10s peak_rss=%s\n", proc, st, cpu, rt, rss
    }' "$T" | sort
done
echo
echo "Tip: peak_rss is the real memory high-water mark; compare CombineGVCFs/GenotypeGVCFs across N to extrapolate toward 379."
