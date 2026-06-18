# NOTE — BRBseq genotyping runs ON THE CLUSTER (Hazel / LSF) via `rnagt`

**Date:** 2026-06-09

## TL;DR
Send this to Hazel. Genotype the BRBseq samples with the existing Nextflow pipeline
**`rnagt`** (`bsub < run_genotype.sh`, `-profile lsf`), then bring the VCF back here, intersect
with the wideseq panel, and feed RTIGER. It was already run for inv4m on Hazel — confirmed by
`run_genotype.sh` (`#BSUB -q sara`, conda env at `/share/maize/frodrig4/conda/env/rnagt`).

- Repo: **https://github.com/sawers-rellan-labs/rnagt** (DSL2/Nextflow, nf-core-style layout;
  created 2026-04-21, no commit history; LSF/Hazel-shaped).
- Pipeline: STAR_ALIGN → AddRG → MarkDuplicates → SplitNCigarReads → joint BQSR (scatter by chr)
  → HaplotypeCaller(GVCF) → CombineGVCFs → GenotypeGVCFs → SelectVariants(biallelic SNP) →
  VariantFiltration(RNA hard filters) → BCFTOOLS_PASS. Final VCF: `results/vcf/snps_pass.vcf.gz`.

## ⚠️ Main adaptation issue — SE vs PE
- `rnagt` **starts from FASTQ and re-aligns with STAR** (it does NOT reuse Hannah's BAMs).
  Samplesheet columns: `sample_id,library_id,fastq_1,fastq_2`.
- inv4m was **paired-end**; **BRBseq is single-end** (Hannah's STAR: one
  `clean_reads/PN#_SID#_clean.fastq.gz` per sample, `--readFilesIn` single file).
  → Before running, check the STAR module handles an empty `fastq_2` (single-end). If not,
    that's the one code change needed (SE branch in the STAR_ALIGN module / leave fastq_2 blank).
- Point fastqs at `.../hannah/clean_reads/PN#_SID#_clean.fastq.gz` (already trimmed/rRNA-filtered).
  Re-aligning is fine (rnagt does AddRG/MarkDup/SplitNCigar/BQSR that Hannah's BAMs lack anyway).
- Caveat (same as before): BRBseq UMIs are NOT in the reads → `MarkDuplicates` is positional on
  3′ RNA-seq. Accept it (pipeline default) or revisit if allele fractions look off.

## Concrete run on Hazel
1. `git clone https://github.com/sawers-rellan-labs/rnagt` on Hazel; `cd rnagt`.
2. Conda env: reuse `/share/maize/frodrig4/conda/env/rnagt` (already built), or
   `mamba env create -f rnagt.yaml`.
3. Build `samplesheet.csv` with `metadata/build_samplesheet.awk` (joins
   `metadata.csv` + `Bzea_metadata.csv` and applies the inv4m taxonomy), one row per sample:
   `sample_id=PN#_SID#`, `library_id=PN#` (BRBseq pool), `fastq_1=.../03_trimmed/PN#_SID#_trimmed.fq.gz`,
   `fastq_2=` (empty, single-end). One row per available fastq (379 in the summer batch).
4. Edit the PATH CONFIG block in `run_genotype.sh` (defaults already correct for the sara ref):
   - `GENOME=/rsstu/users/r/rrellan/sara/ref/Zm-B73-REFERENCE-NAM-5.0.fa` (+ `.fai`, `.dict`) ✓
   - `STAR_INDEX=/rsstu/users/r/rrellan/sara/ref/NAM5_CHR`
   - `GTF=/rsstu/users/r/rrellan/sara/ref/Zea_mays.Zm-B73-REFERENCE-NAM-5.0.56.gtf`
   - `KNOWN_SITES=/rsstu/users/r/rrellan/sara/ref/zea_mays.vcf.gz` (+ `.tbi`) — confirm it exists
   - `OUTDIR=./results`; `INTERVALS=""` (or a gene interval list to speed GenotypeGVCFs)
5. `bsub < run_genotype.sh`  →  output `results/vcf/snps_pass.vcf.gz`.

## After the cluster run (back here)
6. Intersect `snps_pass.vcf.gz` with the wideseq B73-vs-teo panel
   (`BZea/bzeaseq/wideseq_ref/wideseq_all.pos` / `wideseq_chr*.vcf.gz`):
   `bcftools view -R wideseq_all.pos snps_pass.vcf.gz` → cohort SNPs ∩ wideseq = RTIGER markers.
7. Extract per-sample `FORMAT/AD` → RTIGER 6-col (`Chr Pos RefBase RefCount AltBase AltCount`,
   RefCount=AD[0]=B73, AltCount=AD[1]=teo). One file per sample under `data/brbseq/counts/`.
8. Autotune RTIGER per donor (rigidity0=50) → common schema → compare vs skim / MolBreeding
   array / consensus-map sim. (Downstream RTIGER genotyping steps, tracked separately.)

## Local scratch this session (safe to delete; nothing written to the mount)
`data/brbseq/` (gitignored): `ref/` reference copy, `sites/wideseq_all.pos.gz(.tbi)`,
`bam/PN1_SID10_*.bam` test BAM. `bcftools` 1.23.1 brew-installed. The local mpileup approach is
abandoned in favor of `rnagt` on the cluster.
