#!/usr/bin/env bash
# confronta.sh <giro1> <giro2>: gli stessi passi in due giri, tolto ciò che cambia per natura (ore, porte effimere, numeri di sequenza, PID)
cd "$(dirname "$0")/../log" || exit 1
f() { grep -vE '^########|^mac\$|Waiting|snapshot' "$1" | sed -E 's/^[0-9:.]+ (enp|IP)/\1/; s/(192\.168\.10\.10)\.[0-9]{5}/\1.PORTA/g; s/(seq|ack|val|ecr) [0-9]+/\1 N/g; s/pid=[0-9]+/pid=N/g; s/MainPID=[0-9]+/MainPID=N/; s/after [0-9]+/after N/; s/after [0-9]+ m/after N m/; s/in [0-9.]+ sec/in N sec/; s/[0-9]{4,5}\+/N+/; s/(IP .*: )[0-9]+(\*? 1\/0\/1)/\1N\2/; s/^(Date|Last-Modified):.*/\1/' | grep -vE '^(real|user|sys)|Main PID|PID:|Memory|CPU|Active:|└─|├─'; }
for p in "$1"/*.log; do n=$(basename "$p"); [ -f "$2/$n" ] || { echo "$n: manca in $2"; continue; }
  if d=$(diff <(f "$p" | sort) <(f "$2/$n" | sort)); then echo "$n: uguale"; else echo "$n: $(echo "$d" | grep -c '^[<>]') righe diverse"; [ -z "$V" ] || echo "$d" | grep '^[<>]' | cut -c1-170 | head -"$V"; fi; done
exit 0
