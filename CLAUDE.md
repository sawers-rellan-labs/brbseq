# CLAUDE.md — brbseq project

## RULE: remind, never act unprompted

For the pending cleanup below (and any destructive/irreversible action — deletes, prunes,
overwrites, job kills), **only remind the user it's outstanding. Do NOT perform it** until the
user explicitly says go in that session. Surfacing the reminder is the whole job; acting is not.

## ⚠️ PENDING ACTION — surface this at startup

**`run_full/work/` is ~230 GB of stale Nextflow scratch awaiting cleanup — DO NOT auto-delete.**

The RNAseq base-genotyping run is complete (final outputs in `run_full/results/`, 379
allelic-count tables verified). Before `work/` can be pruned, two file types that live
**only in `work/`** must first be published to `results/` — they are NOT currently copied out:

- **GVCFs** (`*.g.vcf.gz` + `.tbi`) — needed to re-genotype later (e.g. add samples) without
  re-running HaplotypeCaller.
- **Recalibrated BAMs** (`*_recal.bam` + `.bai`) — the CollectAllelicCounts source; needed to
  recompute counts at new/different sites.

`publishDir` is `copy` mode, so `results/` (1.1 GB) survives a `work/` delete — but `rm -rf work/`
also kills `-resume` and destroys the unpublished GVCFs/BAMs.

**Plan (publish-then-prune): copy recal BAMs + GVCFs → `results/`, verify copies, THEN `rm -rf run_full/work/`.**
User decision 2026-06-20: **not cleaning yet.** Remind, do not act, until the user says go.

---

## Pipeline at a glance

- Nextflow DSL2 RNAseq germline SNP genotyping. Entry: `main.nf`; configs in `conf/`
  (`base.config` = resources, `lsf.config` = executor, `modules.config` = publishDir).
- Run via `bsub < run_genotype.sh` (driver runs Nextflow on a compute node). LSF cluster `Hazel`,
  queue `sara`. Tools + nextflow all in conda env `/share/maize/frodrig4/conda/env/rnagt`.
- Latest full run lives in `run_full/` (isolated work/ + results/). Driver `.out` lands in the
  **submission cwd** (repo root), not `run_full/`.
- Resources were right-sized from trace.tsv + HaplotypeCaller PairHMM threading enabled in
  commit `221fbc7` (branch `brbseq-adapt`) — takes effect on the next fresh run only.
