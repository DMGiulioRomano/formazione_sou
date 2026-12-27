#!/bin/bash
# caso.sh VM CASO [ISTANTANEA]: riporta la VM all'istantanea, esegue casi/CASO.sh da root, salva il log.
# Gira sulla macchina della review: il kit parte solo dentro la VM.
P=$(cd "$(dirname "$0")" && pwd); V=$1 C=$2 I=${3:-pulita}; B=/home/user/banco/vm.sh; L=$P/../log
[ "$I" = - ] || $B mon "$V" "loadvm $I" >/dev/null
$B wait "$V" 60 || { echo "$V non risponde"; exit 1; }
# PROP=cartella: il kit con proposte.diff al posto di quello della PR; il log prende il suffisso _prop.
[ -z "${PROP:-}" ] || { tar -C "$PROP/lab/linux" -cf - prepara.sh verifica.sh lib | $B ssh "$V" 'tar -C formazione_sou/lab/linux -xf -'; S=_prop; }
cat "$P/aiuti.sh" $(ls "$P/casi/$C.sh" "$P/SPOILER/$C.sh" 2>/dev/null | head -1) | timeout "${T_CASO:-3000}" $B ssh "$V" "cat >/tmp/caso.sh; sudo date -s @$(date +%s) >/dev/null; sudo -i env T=${T:-xterm} bash /tmp/caso.sh" >"/home/user/banco/vivi/$C${S:-}.log" 2>&1
r=$?; mv -f "/home/user/banco/vivi/$C${S:-}.log" "$L/"
echo "$C${S:-} su $V: uscita $r"
