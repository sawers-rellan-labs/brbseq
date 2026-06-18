#!/bin/bash
# Resource-profiling sweep: run the pipeline on 1/4/8/16 samples and capture
# actual per-task peak RSS / CPU / walltime from each run's trace.tsv.
# Each N gets its own outdir + work-dir so traces stay separate.
set -euo pipefail

BASE=/rsstu/users/r/rrellan/BZea/brbseq
REF=/rsstu/users/r/rrellan/sara/ref
ENV=/share/maize/frodrig4/conda/env/rnagt
cd "$BASE"

for N in ${@:-1 4 8 16}; do
  SS="$BASE/sweep/samplesheet_n${N}.csv"
  OUT="$BASE/results_sweep/n${N}"
  RUNDIR="$BASE/sweep_run/n${N}"        # own launch dir -> own .nextflow/ session lock
  WORK="$RUNDIR/work"
  mkdir -p "$OUT" "$WORK"
  bsub -J "rnagt_n${N}" -o "$BASE/sweep/n${N}.%J.out" -e "$BASE/sweep/n${N}.%J.err" \
       -n 1 -R "rusage[mem=8GB]" -W 16:00 -q serial <<EOF
source ~/.bashrc
conda activate $ENV
cd $RUNDIR
nextflow run $BASE/main.nf -profile lsf -resume \\
  --samplesheet     $SS \\
  --genome          $REF/Zm-B73-REFERENCE-NAM-5.0.fa \\
  --genome_fai      $REF/Zm-B73-REFERENCE-NAM-5.0.fa.fai \\
  --genome_dict     $REF/Zm-B73-REFERENCE-NAM-5.0.dict \\
  --star_index      $REF/STAR_index \\
  --gtf             $REF/Zea_mays.Zm-B73-REFERENCE-NAM-5.0.56.gtf \\
  --known_sites     $REF/zea_mays.vcf.gz \\
  --known_sites_idx $REF/zea_mays.vcf.gz.tbi \\
  --conda_star      $ENV \\
  --conda_gatk      $ENV \\
  --conda_bcftools  $ENV \\
  --outdir          $OUT \\
  -work-dir         $WORK
EOF
done
