#!/usr/bin/env bash

AVVISO=$1
CRITICO=$2
MOUNT=${3:-/}

[[ $AVVISO =~ ^[0-9]+$ ]] || { echo "soglia $AVVISO non numerica" >&2 && exit 3; }
[[ $CRITICO =~ ^[0-9]+$ ]] || { echo "soglia $CRITICO non numerica" >&2 && exit 3; }
[ "$AVVISO" -lt "$CRITICO" ] || { echo "soglia di avviso è maggioredi soglia critica $AVVISO >= $CRITICO" >&2 && exit 3; }

# Il punto di mount è usato come regex: i punti vengono resi letterali,
# ma gli altri caratteri speciali ([ ] * ^ \) no, quindi '/v[a]r' trova /var.
# Con bash >= 5.2 la sostituzione ${…//…} tratta & e \ in modo diverso: riprovare.

mount_line=$(tail -n +2 | grep " ${MOUNT//./\\.}$") || { echo "$0: Mount inesistente" >&2 && exit 3; }
read -r _ _ _ _ percentuale _ <<< "$mount_line" 

if [ "${percentuale%\%}" -lt "$AVVISO" ]; then
    echo "OK $MOUNT $percentuale"
elif [ "${percentuale%\%}" -ge "$CRITICO" ]; then
    echo "CRITICAL $MOUNT $percentuale" && exit 2
else echo "WARNING $MOUNT $percentuale" && exit 1
fi
