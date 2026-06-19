#!/bin/bash
#BSUB -J nf_watchdog
#BSUB -o /rsstu/users/r/rrellan/BZea/brbseq/run_full/watchdog_%J.out
#BSUB -n 1
#BSUB -R "rusage[mem=1GB]"
#BSUB -W 24:00
#BSUB -q serial

# ============================================================
# Watchdog for the genotype_rnaseq Nextflow run.
#
# Detects the LSF "Cannot open your job file" phantom-stall: a task
# killed at dispatch without writing .exitcode, which leaves Nextflow
# polling it as SUBMITTED forever and hangs the whole run. When that is
# confirmed (a SUBMITTED task whose jobId is absent from LSF, persisting
# across several checks), it kill+resumes the orchestrator — the same
# manual fix, automated.
#
# Runs on a compute node under LSF, so it SURVIVES login/VCL logout and
# the Claude session ending. Submit with:  bsub < run_watchdog.sh
# Watch it with:  tail -f run_full/watchdog_<jobid>.out
# Stop it with:   bkill -J nf_watchdog
# ============================================================

set -u
RUN_DIR=/rsstu/users/r/rrellan/BZea/brbseq/run_full
LOG=$RUN_DIR/.nextflow.log
LAUNCHER=/rsstu/users/r/rrellan/BZea/brbseq/run_genotype.sh
FINAL_VCF=$RUN_DIR/results/vcf/snps_pass.vcf.gz
ORCH_NAME=genotype_rnaseq

POLL=300            # seconds between checks
STALL_CHECKS=3      # consecutive phantom sightings before acting (~15 min)
MAX_RESUBMITS=6     # safety cap to avoid resubmit storms

prev_stuck=""
stuck_count=0
resubmits=0

stamp(){ date '+%F %T'; }
log(){ echo "$(stamp) $*"; }

log "watchdog started (host $(hostname)); watching $RUN_DIR"

while true; do
    # 1. Done? final callset present -> exit cleanly.
    if [ -f "$FINAL_VCF" ]; then
        log "final VCF present ($FINAL_VCF) -> run complete, watchdog exiting"
        exit 0
    fi

    # 2. Is the orchestrator running?
    orch=$(bjobs -J "$ORCH_NAME" -o "jobid stat" -noheader 2>/dev/null | awk '$2=="RUN"{print $1; exit}')

    if [ -z "$orch" ]; then
        # No orchestrator and no final VCF -> the driver died; resume from cache.
        if [ "$resubmits" -ge "$MAX_RESUBMITS" ]; then
            log "orchestrator gone, no VCF, but hit MAX_RESUBMITS=$MAX_RESUBMITS -> giving up, manual check needed"
            exit 1
        fi
        log "orchestrator not running and no final VCF -> resubmitting (resubmit #$((resubmits+1)))"
        bsub < "$LAUNCHER"
        resubmits=$((resubmits+1))
        prev_stuck=""; stuck_count=0
        sleep "$POLL"; continue
    fi

    # 3. Phantom-stall check: the most recent SUBMITTED task in the log whose
    #    jobId LSF no longer knows about.
    jid=$(grep "status: SUBMITTED" "$LOG" 2>/dev/null | tail -1 | grep -oE "jobId: [0-9]+" | awk '{print $2}')
    if [ -n "$jid" ] && ! bjobs "$jid" >/dev/null 2>&1; then
        if [ "$jid" = "$prev_stuck" ]; then
            stuck_count=$((stuck_count+1))
        else
            prev_stuck="$jid"; stuck_count=1
        fi
        log "phantom candidate jobId=$jid (absent from LSF) stuck_count=$stuck_count/$STALL_CHECKS"
        if [ "$stuck_count" -ge "$STALL_CHECKS" ]; then
            if [ "$resubmits" -ge "$MAX_RESUBMITS" ]; then
                log "CONFIRMED phantom on $jid but hit MAX_RESUBMITS -> giving up, manual check needed"
                exit 1
            fi
            log "CONFIRMED phantom stall on $jid -> bkill orchestrator $orch + resume (resubmit #$((resubmits+1)))"
            bkill "$orch"
            sleep 20
            bsub < "$LAUNCHER"
            resubmits=$((resubmits+1))
            prev_stuck=""; stuck_count=0
            sleep "$POLL"; continue
        fi
    else
        # job is known to LSF (healthy) -> reset the counter
        prev_stuck=""; stuck_count=0
    fi

    sleep "$POLL"
done
