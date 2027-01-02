#!/usr/bin/env bash
# SPOILER-compat10.sh: il guasto lanciato con la bash 3.2.57 di macOS (BASH32=<eseguibile>) e senza chiave SSH, con le password
cd "$(dirname "$0")"; . ./amb.sh; export KIT; T=$(mktemp -d); trap 'rm -rf $T' EXIT; cp senza-chiave/ssh $T/
printf '#!/bin/sh\nexec %s "$@"\n' "${BASH32:?}" > $T/bash; chmod +x $T/bash
echo "bash del kit: $($T/bash -c 'echo $BASH_VERSION')"
PATH=$T:$PATH ./guasto.exp 10 remoto remoto remoto remoto 2>&1 | tr -d '\r' | grep -v '^$' | tail -8
A 'curl -6 -sS -m 5 http://sito.filiale.internal/ 2>&1 | tail -1'
D 'sudo journalctl -b -t sudo --no-pager | grep -c "ra-param\|linea"; sudo grep -rl "router lifetime" /run /tmp /var/tmp /etc 2>/dev/null | head' 
