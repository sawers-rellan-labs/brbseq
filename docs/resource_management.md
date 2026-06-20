# Resource management — RNAseq base-genotyping pipeline

Per-process CPU, memory, and time allocations for the Nextflow RNAseq germline
SNP-genotyping pipeline, the empirical basis for them, and how they were tuned.

All allocations live in [`conf/base.config`](../conf/base.config) and scale with
`task.attempt` (so retries get more headroom; `errorStrategy = 'retry'`,
`maxRetries = 2`). STAR's resources come from `params.star_*`.

## Pipeline DAG

![Pipeline DAG](pipeline_dag.svg)

*Process-level schema (rendered by `nextflow run … -preview -with-dag`). Includes
the `CollectAllelicCounts` step that produces per-sample REF/ALT count tables for
downstream RTIGER ancestry calls.*

---

## Observed resource profile

Aggregated from a completed 379-sample run's `pipeline_info/trace.tsv`
(`peak_rss` = actual peak resident memory; `%cpu` > 100 % = multi-threaded).
Sorted by where the cost actually is.

| Process | n | CPU avg / max | **Peak RSS** avg / max | Runtime avg / max |
|---|---:|---|---|---|
| **STAR_ALIGN** | 379 | 118 % / 152 % | **23.6 G** / 23.6 G | 134 s / 319 s |
| **GATK4_COMBINEGVCFS** | 1 | 100 % | **16.3 G** / 16.3 G | 6 h 8 m |
| GATK4_HAPLOTYPECALLER | 379 | 103 % / 105 % | 2.6 G / 3.2 G | 26 m / 33 m |
| GATK4_MARKDUPLICATES | 379 | 91 % / 95 % | 2.5 G / 2.9 G | 16 s / 40 s |
| GATK4_GENOTYPEGVCFS | 1 | 100 % | 2.2 G / 2.2 G | 4 h 0 m |
| GATK4_SPLITNCIGARREADS | 379 | 95 % / 98 % | 1.9 G / 2.3 G | 126 s / 670 s |
| GATK4_BASERECALIBRATOR | 10 | 88 % / 93 % | 1.5 G / 1.6 G | 6 m / 11 m |
| GATK4_VARIANTFILTRATION | 1 | 96 % | 0.76 G | 352 s |
| GATK4_SELECTVARIANTS | 1 | 86 % | 0.74 G | 25 s |
| GATK4_COLLECTALLELICCOUNTS | 379 | 90 % / 92 % | 0.73 G / 0.74 G | 19 s / 26 s |
| GATK4_APPLYBQSR | 379 | 91 % / 96 % | 0.72 G / 0.74 G | 23 s / 71 s |
| GATK4_ADDORREPLACEREADGROUPS | 379 | 90 % / 94 % | 0.44 G | 10 s / 28 s |
| GATK4_GATHERBQSRREPORTS | 1 | 63 % | 0.37 G | 10 s |
| BCFTOOLS_PASS | 1 | 89 % | 0.02 G | 27 s |

### Key observations

- **STAR is the memory driver** at ~23.6 G peak (genome-index load) — the one
  process that genuinely needs a large request.
- **The two singleton joint steps are the wall-clock bottlenecks**: CombineGVCFs
  (16.3 G, ~6 h) and GenotypeGVCFs (2.2 G, ~4 h) — together ~10 h. For these, *time*
  is the cost; GenotypeGVCFs barely uses memory.
- **Everything else is essentially single-threaded** (~90–100 % CPU) except STAR
  (~150 %). Per-sample GATK steps reserving > 1 cpu waste a core unless the tool is
  told to use it (see HaplotypeCaller threading below).
- The per-sample `CollectAllelicCounts` step is tiny: ~0.74 G, ~20 s.

---

## Right-sizing (committed)

Memory/time bases were originally 5–15× the observed peaks. Trimmed to ~1.5–2×
peak, keeping `task.attempt` retry-scaling as the safety net so an underestimate
*escalates on retry* rather than hard-failing.

| Process | Memory before → after | Time before → after | Observed peak |
|---|---|---|---|
| MARKDUPLICATES | 6 → **4 GB** | — | 2.9 G |
| BASERECALIBRATOR | 32 → **8 GB** | 24 h → **4 h** | 1.6 G / 11 m |
| APPLYBQSR | 4 → **2 GB** | — | 0.74 G |
| COMBINEGVCFS | 32 → **24 GB** | — | 16.3 G *(headroom kept)* |
| GENOTYPEGVCFS | 32 → **8 GB** | — | 2.2 G |
| COLLECTALLELICCOUNTS | 8 → **2 GB** | 2 h → **1 h** | 0.74 G / 20 s |

Left unchanged: **STAR_ALIGN** (23.6 G, set via `params.star_mem`).

Cutting the high-multiplicity per-sample steps (MarkDup, ApplyBQSR × 379) frees
reserved-but-unused RAM, so more tasks pack onto each node → better `sara`-queue
throughput.

### HaplotypeCaller PairHMM threading

HaplotypeCaller reserves `cpus = 2` but ran ~single-threaded (~100 % CPU), wasting a
core on all 379 calls. The fix passes `--native-pair-hmm-threads ${task.cpus}` in
[`modules/local/gatk4_haplotypecaller.nf`](../modules/local/gatk4_haplotypecaller.nf)
so the PairHMM stage actually uses both reserved cores. Using `task.cpus` keeps it
consistent if the cpu count changes.

### `perJobMemLimit`

`perJobMemLimit = true` is set in [`conf/lsf.config`](../conf/lsf.config). Without it,
Nextflow's LSF executor splits the memory request per-slot (emitting `-M = memory/cpus`),
and on this cluster (`LSB_MEMLIMIT_ENFORCE=Y`) that hard-caps a multi-cpu task's single
JVM at a fraction of the reserved memory. `perJobMemLimit` makes Nextflow emit the full
whole-job `-M` so the reserved memory is actually usable.

> **All of the above takes effect on the next *fresh* run only** — these changes alter
> task hashes, so a `-resume` would re-run HaplotypeCaller and everything downstream.

---

## How to regenerate this data

**Resource profile** — after any run, aggregate the trace:

```bash
# trace.tsv columns: name(4) status(5) duration(8) realtime(9) %cpu(10) peak_rss(11)
awk -F'\t' '…' run_full/results/pipeline_info/trace.tsv   # see git history for the full aggregator
```

The Nextflow run also writes `pipeline_info/report.html` (interactive resource report)
and `timeline.html`.

**Pipeline DAG** — process-level schema without executing anything:

```bash
nextflow run main.nf -profile lsf -preview -with-dag docs/pipeline_dag.svg \
    --samplesheet … --genome … <params>
```

`-preview` resolves the workflow graph without running tasks; `-with-dag` renders a
process-level (input-abstracted) SVG via graphviz `dot`.
