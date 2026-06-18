# BRBseq genotyping — open notes

## TODO / ask later: source of the metadata
Confirm where these come from and who maintains them:
- `metadata.csv` (384 rows) — Hannah's BRBseq sample metadata.
- `Bzea_metadata.csv` — donor germplasm table (donor_id, race, taxa_code, species, location, lat/long...). Used to join `ancestry` (race) on accession → donor_id.

Data-quality flags found 2026-06-17 (reasons to check the source):
- `metadata.csv` `species` = `Zea_mays` for ALL rows, including *Z. diploperennis* and *Z. luxurians* lines (wrong).
- `Bzea_metadata.csv` `race` inconsistent: diploperennis had two values (`Zea-diploperennis` / `Zea-diploperennis-Na`); *Z. luxurians* race = `Guatemala` (a country, not a race); ~66 blank race entries in the full table.

Workarounds already applied in `build_samplesheet.awk`: taxonomy derived from `Bzea_metadata.csv` species; diploperennis race collapsed to a single `Zea-diploperennis`. Luxurians left as `Guatemala` (not yet normalized).

## Read-group mapping (decided 2026-06-18)
`library_id = sample_id` (e.g. `PN1_SID1`) — it must be **unique** because the
pipeline uses it as the output filename stem AND as `RGID`/`RGLB`. A shared
pool value (`PN1`) collided at BaseRecalibrator, which reads all per-sample
BAMs together (SAM spec: `@RG ID` must be unique per header; GATK also requires
one `ID`→one `SM`). The **plate is the sequencing batch → `RGPU`**, stamped in
`gatk4_addorreplacereadgroups.nf` as `plate = sample_id` minus the `_SID…`
suffix. Net read groups: `RGID=RGLB=RGSM=sample_id`, `RGPU=plate (PN#)`.

## Resource allocations (sweep-derived, 2026-06-18)
Measured peak_rss/realtime from the 1/4/8/16-sample sweep (per-sample steps are
flat across N — they run one task per sample). Allocations trimmed to
~measured + margin; `×task.attempt` retry-scaling kept so an underestimate
self-heals. Per-sample memory does NOT scale with cohort size, so these hold at
379.

| step | measured peak_rss | mem alloc | cpu |
|------|------|------|-----|
| STAR_ALIGN | 23.6 GB (genome index, fixed) | 32 GB | 2 |
| AddReadGroups | 0.7 GB | 2 GB | 1 |
| MarkDuplicates | 3.5 GB | 6 GB | 1 |
| SplitNCigarReads | 2.2 GB (slow: ~9 min) | 4 GB | 1 |
| BaseRecalibrator | 1.0 GB | 4 GB | 1 |
| GatherBQSRReports | 0.3 GB | 2 GB | 1 |
| ApplyBQSR | 0.8 GB | 4 GB | 1 |
| HaplotypeCaller | not yet measured | 8 GB | 2 | (left as-is) |
| CombineGVCFs / GenotypeGVCFs | not yet measured — **only cohort-scaling steps** | 16 GB | 2 | (left as-is; size after sweep reaches them) |

Lower cpu/mem requests also raise throughput under the 32-slot `sara` cap
(STAR uses ~2 of 4 cores anyway → `star_cpus=2`; BaseRecalibrator `2→1`).
