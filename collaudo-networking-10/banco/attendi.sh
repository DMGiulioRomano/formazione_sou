#!/usr/bin/env bash
# attendi.sh <file di log> <espressione> [secondi]: aspetta una riga, al massimo 50 secondi per volta
for i in $(seq "${3:-50}"); do grep -qE -- "$2" "$1" 2>/dev/null && break; sleep 1; done; tail -n 3 "$1" | cut -c1-200
