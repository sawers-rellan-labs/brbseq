#!/bin/bash
#BSUB -J genotype_rnaseq
#BSUB -o genotype_rnaseq_%J.out
#BSUB -e genotype_rnaseq_%J.err
#BSUB -n 1
#BSUB -R "rusage[mem=8GB]"
#BSUB -W 72:00
#BSUB -q serial

# RNA-seq germline SNP genotyping pipeline.
# Submits the Nextflow orchestrator to a compute node so a long-
# running driver process is not killed by login-node policies.
#
# Usage:
#   1. Create the rnagt conda env (once):
#        mamba env create -f rnagt.yaml
#   2. Edit the PATH CONFIGURATION block below.
#   3. From the directory containing your samplesheet:
#        bsub < /path/to/run_genotype.sh

# NOTE: strict mode is enabled AFTER `conda activate` below. Sourcing
# ~/.bashrc and conda's init reference unbound vars / return non-zero, which
# trip `set -u`/`set -e` and kill the job before it starts.

# ============================================================
# PATH CONFIGURATION — edit these for your run
# ============================================================

GENOME="/rsstu/users/r/rrellan/sara/ref/Zm-B73-REFERENCE-NAM-5.0.fa"
GENOME_FAI="${GENOME}.fai"
GENOME_DICT="/rsstu/users/r/rrellan/sara/ref/Zm-B73-REFERENCE-NAM-5.0.dict"
STAR_INDEX="/rsstu/users/r/rrellan/sara/ref/STAR_index"
GTF="/rsstu/users/r/rrellan/sara/ref/Zea_mays.Zm-B73-REFERENCE-NAM-5.0.56.gtf"
KNOWN_SITES="/rsstu/users/r/rrellan/sara/ref/zea_mays.vcf.gz"
KNOWN_SITES_IDX="${KNOWN_SITES}.tbi"
# Absolute paths so the launch is independent of the submission cwd.
SAMPLESHEET="/rsstu/users/r/rrellan/BZea/brbseq/samplesheet.csv"
# Dedicated run dir keeps the (large) work/ and results/ isolated from the repo.
RUN_DIR="/rsstu/users/r/rrellan/BZea/brbseq/run_full"
OUTDIR="${RUN_DIR}/results"
WORKDIR="${RUN_DIR}/work"

# Optional: gene interval list for GenotypeGVCFs (leave empty to skip)
INTERVALS=""

# Single conda env that holds the orchestrator (nextflow) AND
# every per-process tool (STAR, GATK4, bcftools, htslib).
# Built from rnagt.yaml.
RNAGT_ENV="/share/maize/frodrig4/conda/env/rnagt"

# ============================================================
# LAUNCH
# ============================================================

source ~/.bashrc
conda activate "${RNAGT_ENV}"
set -euo pipefail   # safe now that ~/.bashrc + conda are sourced

# Absolute pipeline dir (BASH_SOURCE is unreliable under `bsub < script`, which
# runs an LSF-spooled copy). main.nf, nextflow.config and conf/ live here.
PIPELINE_DIR="/rsstu/users/r/rrellan/BZea/brbseq"

# Run from an isolated dir so .nextflow/, work/ and results/ stay self-contained
# and -resume always finds this run's cache.
mkdir -p "${RUN_DIR}"
cd "${RUN_DIR}"

echo "========================================================"
echo "RNA-seq Germline Genotyping Pipeline"
echo "Samplesheet : ${SAMPLESHEET}"
echo "Output      : ${OUTDIR}"
echo "Conda env   : ${RNAGT_ENV}"
echo "Started     : $(date)"
echo "========================================================"

# Build optional intervals argument
INTERVALS_ARG=""
if [[ -n "${INTERVALS}" ]]; then
    INTERVALS_ARG="--intervals ${INTERVALS}"
fi

nextflow run "${PIPELINE_DIR}/main.nf" \
    -profile lsf \
    -resume \
    -work-dir         "${WORKDIR}" \
    --samplesheet     "${SAMPLESHEET}" \
    --genome          "${GENOME}" \
    --genome_fai      "${GENOME_FAI}" \
    --genome_dict     "${GENOME_DICT}" \
    --star_index      "${STAR_INDEX}" \
    --gtf             "${GTF}" \
    --known_sites     "${KNOWN_SITES}" \
    --known_sites_idx "${KNOWN_SITES_IDX}" \
    --outdir          "${OUTDIR}" \
    --conda_star      "${RNAGT_ENV}" \
    --conda_gatk      "${RNAGT_ENV}" \
    --conda_bcftools  "${RNAGT_ENV}" \
    ${INTERVALS_ARG}

echo "========================================================"
echo "Pipeline completed : $(date)"
echo "Final VCF          : ${OUTDIR}/vcf/snps_pass.vcf.gz"
echo "Reports            : ${OUTDIR}/pipeline_info/"
echo "========================================================"
