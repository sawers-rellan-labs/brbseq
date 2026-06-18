#!/usr/bin/awk -f
# Build rnagt samplesheet + re-conventioned metadata using the inv4m taxonomic
# hierarchy (taxon_L1 -> taxon_L2 -> ancestry -> accession -> f1 -> bc1 -> bc2 -> NIL).
# Inputs (in order): fastq_list  Bzea_metadata.csv  metadata.csv
# Usage: awk -f build_samplesheet.awk FASTQDIR=<dir> fastq_list Bzea_metadata.csv metadata.csv

BEGIN { FS=","; OFS="\t" }

# ---- file 1: list of sample_ids that actually have a fastq ----
FNR==NR && ARGIND==1 { has_fq[$1]=1; next }

# ---- file 2: Bzea_metadata.csv  (key donor_id=col5; race=7, taxa_code=8, species=9) ----
ARGIND==2 {
  if (FNR==1) next
  race[$5]=$7; tcode[$5]=$8; sp[$5]=$9
  next
}

# ---- file 3: metadata.csv ----
# 1 sample_id 2 species 3 accession 4 elevation 5 taxa 6 teo-species 7 check
# 8 Genotype 9 inv4m_genotype 10 tissue 11 date 12 plate_pos 13 plate 14 batch
ARGIND==3 && FNR==1 {
  print "sample_id","NIL","accession","f1","bc1","bc2",\
        "taxon_L1","taxon_L2","ancestry","taxa_label","Inv4m","check",\
        "elevation","tissue","date","plate","plate_pos","batch","fastq_1" > META
  print "sample_id,library_id,fastq_1,fastq_2" > SHEET
  next
}
ARGIND==3 {
  sid=$1; acc=$3; nil=$8
  if (!(sid in has_fq)) { skipped++; next }   # only samples with a fastq

  f1=substr(nil,1,10); bc1=substr(nil,1,13); bc2=substr(nil,1,16)

  # taxon_L2 + ancestry from Bzea_metadata join (authoritative); fall back for checks
  sp2 = (acc in sp) ? sp[acc] : "NA"
  anc = (acc in race) ? race[acc] : "NA"
  tcd = (acc in tcode) ? tcode[acc] : $5

  # taxon_L1 from full species string
  if (sp2 ~ /^Zea diploperennis/)      L1="Z_diploperennis"
  else if (sp2 ~ /^Zea luxurians/)     L1="Z_luxurians"
  else if (sp2 ~ /^Zea mays/)          L1="Z_mays"
  else if ($7=="yes")                  L1="check"      # B73 / Purple check
  else                                 L1="NA"

  # ancestry = race only for mexicana; everything else NA
  anc = (sp2 ~ /mexicana/ && (acc in race)) ? race[acc] : "NA"

  inv = ($9=="yes") ? "donor" : "recurrent"

  fq = FASTQDIR "/" sid "_trimmed.fq.gz"

  print sid,nil,acc,f1,bc1,bc2,L1,sp2,anc,tcd,inv,$7,$4,$10,$11,$13,$12,$14,fq >> META
  # library_id = sample_id: must be unique (it is the RGID/RGLB key and the
  # per-sample output filename stem; the plate is the PN# prefix). RGPU=plate
  # is derived in the AddReadGroups module.
  print sid","sid","fq"," >> SHEET
  n++
}
END { printf "wrote %d sample rows (skipped %d metadata rows w/o fastq)\n", n, skipped > "/dev/stderr" }
