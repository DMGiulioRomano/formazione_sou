#!/usr/bin/env bash
# su.sh <secondi> <porta|host>...: aspetta che SSH risponda, in parallelo, e dice quanto
t=$1; shift; f=$(( $(date +%s) + t ))
for h in "$@"; do ( [[ $h == *.* ]] && a=(-p 22 "root@$h") || a=(-p "$h" root@127.0.0.1)
  while (( $(date +%s) < f )); do timeout 25 ssh -o ConnectTimeout=3 -o BatchMode=yes "${a[@]}" true 2>/dev/null && { echo "$h su"; exit; }; sleep 1; done; echo "$h NO" ) & done; wait
