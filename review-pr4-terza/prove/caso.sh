#!/bin/bash
# caso.sh VM CASO [ISTANTANEA]: riporta la VM all'istantanea, esegue casi/CASO.sh da root, salva il log.
# Gira sulla macchina della review: il kit parte solo dentro la VM.
P=$(cd "$(dirname "$0")" && pwd); V=$1 C=$2 I=${3:-pulita}; B=/home/user/banco/vm.sh; L=$P/../log
[ "$I" = - ] || $B mon "$V" "loadvm $I" >/dev/null
$B wait "$V" 60 || { echo "$V non risponde"; exit 1; }
cat "$P/aiuti.sh" "$P/casi/$C.sh" | timeout "${T_CASO:-900}" $B ssh "$V" "cat >/tmp/caso.sh; sudo date -s @$(date +%s) >/dev/null; sudo -i env T=${T:-xterm} bash /tmp/caso.sh" >"$L/$C.log" 2>&1
echo "$C su $V: uscita $?"
