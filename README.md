# genotype_rnaseq

GATK4 RNA-seq germline SNP calling pipeline for the inv4m project. DSL2 / Nextflow.

Adapted from the per-step bash scripts originally used on the NCSU `sara` LSF
cluster. Layout follows nf-core conventions (`main.nf` + `modules/`/`subworkflows/`/`conf/`).

---

## Pipeline

```
samplesheet (CSV)
      │
      ▼
ALIGN_PREPROCESS
  STAR_ALIGN ─► GATK4_ADDORREPLACEREADGROUPS ─► GATK4_MARKDUPLICATES ─► GATK4_SPLITNCIGARREADS
      │
      ▼
JOINT_BQSR
  GATK4_BASERECALIBRATOR (scatter by chromosome, all BAMs jointly)
      ─► GATK4_GATHERBQSRREPORTS
      ─► GATK4_APPLYBQSR (per sample; libraries merged via multi-`-I`)
      │
      ▼
JOINT_GENOTYPING
  GATK4_HAPLOTYPECALLER (per sample, GVCF mode)
      ─► GATK4_COMBINEGVCFS
      ─► GATK4_GENOTYPEGVCFS
      ─► GATK4_SELECTVARIANTS  (biallelic SNPs only)
      ─► GATK4_VARIANTFILTRATION  (RNA-seq best-practice hard filters)
      ─► BCFTOOLS_PASS  (drop FAIL records)
```

The pipeline mirrors GATK4's published RNA-seq germline best practices and is
conceptually equivalent to a stripped-down [nf-core/rnavar](https://nf-co.re/rnavar/),
optimised for the inv4m maize reference setup.

---

## Requirements

- Conda (or mamba). A single environment, `rnagt`, covers everything: the
  Nextflow orchestrator (`nextflow >= 23.04`) plus every per-process tool
  (STAR, GATK4, bcftools, htslib). Picard utilities are invoked via the GATK4
  wrapper (`gatk AddOrReplaceReadGroups`, `gatk MarkDuplicates`), so no
  standalone `picard` package is needed.
  - Create with: `mamba env create -f rnagt.yaml`
  - The launcher activates `rnagt` on a compute node and points all three
    per-process conda params (`--conda_star`, `--conda_gatk`,
    `--conda_bcftools`) at the same env.
- LSF if using the `lsf` profile.

`run_genotype.sh` submits the orchestrator itself to a compute node via
`bsub` — long-running drivers on the `sara` cluster login nodes are killed by
admins.

---

## Inputs

### Samplesheet (`--samplesheet`)

CSV with header. **One row per library.** Multiple libraries belonging to the
same biological sample share a `sample_id` and are merged into a single
recalibrated BAM by `ApplyBQSR` before HaplotypeCaller (see *Assumptions*).

```
sample_id,library_id,fastq_1,fastq_2
3056,L01_S1,/data/L01_S1_R1.fastq.gz,/data/L01_S1_R2.fastq.gz
3056,L02_S1,/data/L02_S1_R1.fastq.gz,/data/L02_S1_R2.fastq.gz
3057,L01_S2,/data/L01_S2_R1.fastq.gz,/data/L01_S2_R2.fastq.gz
```

| Column      | Meaning                                                                      |
|-------------|------------------------------------------------------------------------------|
| `sample_id` | Biological sample identifier (becomes `RGSM` and the output GVCF/VCF ID).   |
| `library_id`| Library identifier (becomes `RGID`/`RGLB`/`RGPU` and per-library file stem).|
| `fastq_1`   | R1 FASTQ (gzipped). Absolute paths recommended.                              |
| `fastq_2`   | R2 FASTQ (gzipped). Absolute paths recommended.                              |

A template lives at `samplesheet_template.csv`.

### References

| Param              | What it is                                       |
|--------------------|--------------------------------------------------|
| `--genome`         | Genome FASTA (e.g. `Zm-B73-REFERENCE-NAM-5.0.fa`)|
| `--genome_fai`     | `samtools faidx` index of the FASTA              |
| `--genome_dict`    | Picard sequence dictionary (`.dict`)             |
| `--star_index`     | Directory containing a built STAR index          |
| `--gtf`            | Gene annotation GTF (matching the genome build)  |
| `--known_sites`    | Bgzipped VCF of known variants for BQSR          |
| `--known_sites_idx`| Tabix index for the known-sites VCF              |

---

## Usage

### LSF (production)

Three steps to deploy on the `sara` cluster:

1. **Create the conda env** (once):
   ```bash
   mamba env create -f rnagt.yaml
   ```
2. **Edit `run_genotype.sh`**: set `RNAGT_ENV` to the absolute path of the
   env you just created, and update the reference/sample paths in the
   `PATH CONFIGURATION` block.
3. **Submit from the directory containing `samplesheet.csv`**:
   ```bash
   bsub < /path/to/inv4m/scripts/01_hpc_pipelines/nextflow/rnagt/run_genotype.sh
   ```

The launcher submits the Nextflow orchestrator itself to a compute node — login
nodes on the `sara` cluster will kill long-running processes, so do **not** run
`nextflow` directly from a login session.

### Local / interactive

```bash
nextflow run main.nf -profile local \
  --samplesheet     samplesheet.csv \
  --genome          /path/to/genome.fa \
  --genome_fai      /path/to/genome.fa.fai \
  --genome_dict     /path/to/genome.dict \
  --star_index      /path/to/star_index/ \
  --gtf             /path/to/annotation.gtf \
  --known_sites     /path/to/known_sites.vcf.gz \
  --known_sites_idx /path/to/known_sites.vcf.gz.tbi \
  --outdir          ./results \
  -resume
```

### Help

```bash
nextflow run main.nf --help
```

---

## Parameters

### Required

`--samplesheet --genome --genome_fai --genome_dict --star_index --gtf --known_sites --known_sites_idx`

### Optional

| Param            | Default                  | Notes                                                    |
|------------------|--------------------------|----------------------------------------------------------|
| `--outdir`       | `./results`              | Where final VCFs, QC, and reports are published.          |
| `--chromosomes`  | `1,2,3,4,5,6,7,8,9,10`   | Comma-separated chromosomes for the BQSR scatter.         |
| `--intervals`    | (none)                   | Optional intervals file passed to `GenotypeGVCFs` as `--force-output-intervals`. |
| `--conda_star`   | `star`                   | Conda env name or absolute path for STAR.                |
| `--conda_gatk`   | `gatk4`                  | Conda env name or absolute path for GATK4 / Picard.       |
| `--conda_bcftools`| `bcftools`              | Conda env name or absolute path for bcftools.            |
| `--star_cpus`    | `8`                      | STAR thread count.                                        |
| `--star_mem`     | `32 GB`                  | STAR memory request.                                      |
| `--star_time`    | `4h`                     | STAR wall-clock request.                                  |

### Profiles

| Profile | Effect                                       |
|---------|----------------------------------------------|
| `lsf`   | `executor=lsf`, `queue=sara`, throttled submit. |
| `local` | `executor=local` for laptops / dev runs.     |

---

## Outputs

```
results/
├── vcf/
│   ├── raw.vcf.gz            # GenotypeGVCFs output (pre-filter)
│   ├── snps_pass.vcf.gz      # biallelic SNPs passing all filters
│   └── *.tbi
├── qc/
│   ├── star/                 # *Log.final.out per library
│   └── markdup/              # MarkDuplicates metrics per library
└── pipeline_info/
    ├── timeline.html
    ├── report.html
    ├── trace.tsv
    └── dag.svg
```

The final analysis-ready callset is `results/vcf/snps_pass.vcf.gz`.

---

## Variant filtering

Hard-filter thresholds applied in `GATK4_VARIANTFILTRATION` (RNA-seq best-practice
defaults):

| Annotation | Threshold | Filter name |
|------------|-----------|-------------|
| QD         | < 2.0     | QD2         |
| FS         | > 30.0    | FS30        |
| SOR        | > 3.0     | SOR3        |
| MQ         | < 40.0    | MQ40        |

Plus a 35 bp window / 3-SNP cluster filter to mask dense clusters around splice
junctions.

`BCFTOOLS_PASS` then drops every record whose `FILTER` is anything other than
`.` or `PASS`.

---

## Assumptions and design notes

- **Library-to-sample merge happens at ApplyBQSR.** All preprocessing
  (`STAR_ALIGN` → `GATK4_ADDORREPLACEREADGROUPS` → `GATK4_MARKDUPLICATES` →
  `GATK4_SPLITNCIGARREADS`) runs per library. Per-library split BAMs are then
  grouped by `sample_id`, and `GATK4_APPLYBQSR` takes all libraries belonging
  to one sample as multiple `-I` inputs and emits a single merged
  `${sample_id}_recal.bam`. This mirrors the original bash pipeline's
  `apply_BQSR.sh` arguments-file pattern. `HaplotypeCaller` then runs once per
  biological sample on that merged BAM. The merged BAM keeps per-library
  `@RG` headers, so HC sees the multiple libraries but treats them as one
  sample (shared `RGSM`).
- **Joint BQSR.** `BaseRecalibrator` is scattered across chromosomes but each
  scatter sees *every* per-library split BAM, producing one recalibration table
  per chromosome. `GatherBQSRReports` merges them into a single table that
  `ApplyBQSR` applies cohort-wide. This produces a recalibration informed by
  all samples and libraries jointly.
- **GVCF workflow.** HaplotypeCaller runs per sample in `-ERC GVCF` mode; cohort
  joint genotyping happens once in `GenotypeGVCFs`. Suited to the small-to-mid
  cohort sizes typical for inv4m (<100 samples).
- **Resources scale on retry.** Memory and wall time multiply by `task.attempt`,
  so OOM retries actually request more RAM. STAR is the exception — its index
  footprint is fixed, so its resources are static and tunable via
  `--star_cpus / --star_mem / --star_time`.
- **References stage as bundles.** Genome FASTA + `.fai` + `.dict` and known-sites
  VCF + `.tbi` are passed to processes as channel tuples, so the index always
  lands next to its primary file in the work directory.

---

## File layout

```
rnagt/
├── main.nf                                  # entrypoint, params + samplesheet validation
├── nextflow.config                          # manifest, params, profiles
├── conf/
│   ├── base.config                          # per-process resources (with task.attempt scaling)
│   ├── lsf.config                           # executor=lsf, queue=sara
│   └── modules.config                       # publishDir directives
├── workflows/
│   └── genotype_rnaseq.nf                   # top-level workflow, channel construction
├── subworkflows/local/
│   ├── align_preprocess.nf
│   ├── joint_bqsr.nf
│   └── joint_genotyping.nf
├── modules/local/                           # one process per file
│   ├── star_align.nf
│   ├── gatk4_addorreplacereadgroups.nf
│   ├── gatk4_markduplicates.nf
│   ├── gatk4_splitncigarreads.nf
│   ├── gatk4_baserecalibrator.nf
│   ├── gatk4_gatherbqsrreports.nf
│   ├── gatk4_applybqsr.nf
│   ├── gatk4_haplotypecaller.nf
│   ├── gatk4_combinegvcfs.nf
│   ├── gatk4_genotypegvcfs.nf
│   ├── gatk4_selectvariants.nf
│   ├── gatk4_variantfiltration.nf
│   └── bcftools_pass.nf
├── samplesheet_template.csv
├── run_genotype.sh                          # LSF launcher (orchestrator runs on a compute node)
└── README.md
```

---

## Resuming a run

```bash
# from inside the run directory
nextflow run /path/to/main.nf -profile lsf -resume \
  --samplesheet samplesheet.csv [other args...]
```

`run_genotype.sh` already includes `-resume`, so re-submitting a failed run will
pick up from the last successful task as long as the `work/` directory is intact.
