#!/usr/bin/env bash
# giro08.sh <cartella dei log> <parte>...: parti di lez08.sh una dopo l'altra, un log per parte
cd "$(dirname "$0")"; . ./amb.sh; export KIT; g=$1; shift; mkdir -p "../log/$g"
for p in "$@"; do LOG="../log/$g" ./lez08.sh "$p" > "../log/$g/${p/:/-}.log" 2>&1; echo "$g $p: codice $? [$(date +%T)] $(grep -h '^flussi, fase' "../log/$g/${p/:/-}.log" | tr '\n' ' ')"; done
