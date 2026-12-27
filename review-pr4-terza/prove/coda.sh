#!/bin/bash
# coda.sh VM CASO[:VAR=VALORE;...]...: i casi uno dopo l'altro sulla stessa VM.
P=$(cd "$(dirname "$0")" && pwd); v=$1; shift
for c; do "$P/caso.sh" "$v" "$c"; done
