#!/usr/bin/env bash
# banco2.sh <log> <comando...>: sul secondo banco accende le tre VM se sono spente, aspetta, poi lancia i comandi (uno per argomento)
cd "$(dirname "$0")"; . ./amb.sh; l=$1; shift; mkdir -p "$(dirname "$l")"
{ VBoxManage list runningvms | grep -q net-rocky || { k rete-avvia > /dev/null; aspetta 10 20 30; sleep 15; }
for c in "$@"; do echo "#### $c [$(date +%T)]"; eval "$c"; done; echo "#### FINITO [$(date +%T)]"; } > "$l" 2>&1
