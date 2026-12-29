#!/usr/bin/env bash
# giro-review.sh <giro> <parte>...: le parti di lez06.sh, ognuna nel suo log log/<giro>/<parte>.log, una dopo l'altra
cd "$(dirname "$0")"; G=$1; shift; export LOG=../log/$G; mkdir -p "$LOG"
for p in "$@"; do s=$(date +%s); ./lez06.sh "$p" > "$LOG/$p.log" 2>&1; echo "$p: codice $?, $(( $(date +%s)-s )) s"; done
