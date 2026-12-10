#!/bin/bash
# Runs scripts 01 to 07 on the MADE-UP files, with the classifier stub. Execution test only.
set -uo pipefail
W="$(cd "$(dirname "$0")/.." && pwd)"
export DATA_DIR="$W/test/data" OUT_DIR="$W/out" SWITCHES_FILE="$W/test/test_switches.R" CLASSIFIER_BACKEND=stub_every_third
for s in 01_positions 02_panel 03_sample 04_keywords 05_classify 06_adopters 07_estimate; do
  Rscript "$W/code/$s.R" > "$W/out/$s.log" 2>&1
  rc=$?
  grep -v -e "built under R version" -e "^Warning message" "$W/out/$s.log"
  if [ $rc -ne 0 ]; then echo "FAILED at $s (exit $rc)"; exit 1; fi
done
echo "all scripts ran"
