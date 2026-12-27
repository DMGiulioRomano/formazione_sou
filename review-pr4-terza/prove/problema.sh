#!/bin/bash
# problema.sh VM NN P: prepara il problema una volta, poi prova ogni soluzione SPOILER/NN_P_*.sh ripartendo
# dallo stesso stato (istantanea «prep»). *_g_* deve passare (0), *_i_* deve essere bocciata (1).
P=$(cd "$(dirname "$0")" && pwd); v=$1 n=$2 p=$3; B=/home/user/banco/vm.sh; D=$P/../log/SPOILER; L=/home/user/banco/vivi/p${n}_$p${PROP:+_prop}.log
r() { cat "$P/aiuti.sh" - | timeout 1500 $B ssh "$v" "cat >/tmp/caso.sh; sudo date -s @$(date +%s) >/dev/null; sudo -i bash /tmp/caso.sh" 2>&1; }
{ $B mon "$v" "loadvm pulita" >/dev/null; $B wait "$v" 60
  [ -z "${PROP:-}" ] || tar -C "$PROP/lab/linux" -cf - prepara.sh verifica.sh lib | $B ssh "$v" 'tar -C formazione_sou/lab/linux -xf -'
  echo "zitto \$K/prepara.sh $n $p; verifica $n $p | grep -c '^  NO'; verifica $n $p | tail -3; sync" | r
  T=60 $B mon "$v" "savevm prep" >/dev/null
  for s in ${S:-"$P"/SPOILER/${n}_${p}_*.sh}; do [ -f "$s" ] || s=$P/SPOILER/$s; echo; echo "#### $(basename "$s"): $(head -1 "$s")"
    $B mon "$v" "loadvm prep" >/dev/null; $B wait "$v" 60
    { echo "cat >/tmp/sol.sh <<'FINESOL'"; cat "$s"; echo FINESOL; echo "cd /root; bash /tmp/sol.sh >/tmp/sol.out 2>&1; echo \"[soluzione: uscita \$?]\"; tail -${CODA:-4} /tmp/sol.out | sed 's/^/    /'; verifica $n $p --dettagli | grep -A3 '^  NO\|^  nota\|uscita\|supera\|passa'"; } | r
  done; } >"$L" 2>&1
echo "$n $p${PROP:+ prop} su $v: $(grep -c '^####' "$L") soluzioni"; mv -f "$L" "$D/"
