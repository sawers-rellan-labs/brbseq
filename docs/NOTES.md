# BRBseq genotyping — open notes

## TODO / ask later: source of the metadata
Confirm where these come from and who maintains them:
- `metadata.csv` (384 rows) — Hannah's BRBseq sample metadata.
- `Bzea_metadata.csv` — donor germplasm table (donor_id, race, taxa_code, species, location, lat/long...). Used to join `ancestry` (race) on accession → donor_id.

Data-quality flags found 2026-06-17 (reasons to check the source):
- `metadata.csv` `species` = `Zea_mays` for ALL rows, including *Z. diploperennis* and *Z. luxurians* lines (wrong).
- `Bzea_metadata.csv` `race` inconsistent: diploperennis had two values (`Zea-diploperennis` / `Zea-diploperennis-Na`); *Z. luxurians* race = `Guatemala` (a country, not a race); ~66 blank race entries in the full table.

Workarounds already applied in `build_samplesheet.awk`: taxonomy derived from `Bzea_metadata.csv` species; diploperennis race collapsed to a single `Zea-diploperennis`. Luxurians left as `Guatemala` (not yet normalized).
