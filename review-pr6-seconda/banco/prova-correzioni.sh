#!/usr/bin/env bash
# T311 — le correzioni di 7e01a60 ai reperti R01 e R06 della prima review.
# (R02-R05 sono provati in prova-rete-crea.sh S6, prova-rete-nat.sh A,
#  prova-lab-clona.sh A, prova-rete-pronto.sh D.)
# Uso: banco/prova-correzioni.sh   (una riga per prova e ok=N fail=M)
# Niente pipefail: i controlli fanno «VBoxManage … | grep -q», e grep -q chiude
# la pipe alla prima riga; sotto carico VBoxManage prende SIGPIPE e la pipe
# fallirebbe anche con la riga trovata (T806b).
set -u
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-t311 VBOXSIM_NETNS=0 VBOXSIM_ACPI_DELAY=1
PR="${PR:-/home/user/pr6}"
OUT=/var/tmp/review-pr6-v2/t311
mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }
m() { local c="$1" tg="$2"; shift 2; (cd "$PR" && env "$@" make "$tg") >"$OUT/$c.txt" 2>&1; echo $? >"$OUT/$c.rc"; }
rc() { cat "$OUT/$1.rc"; }
st() { VBoxManage showvminfo "$1" --machinereadable | sed -n 's/^VMState="\(.*\)"$/\1/p'; }

# ── R01: conflitti fra reti host-only, con maschere diverse ──────────
# nome lower upper maschera atteso(conflitto|libera)
while read -r nome basso alto masc atteso; do
  VBoxManage _sim reset; VBoxManage _sim seed
  VBoxManage hostonlynet add --name="$nome" --netmask="$masc" --lower-ip="$basso" --upper-ip="$alto" --enable
  m "r01-$nome" rete-crea
  if [[ "$atteso" == conflitto ]]; then
    t "R01 $nome $basso/$masc: conflitto, nessun clone" "[[ \$(rc r01-$nome) == 2 ]] && grep -q 'Altre reti host-only coprono già 192.168.56.0' '$OUT/r01-$nome.txt' && ! VBoxManage list vms | grep -q '^\"net-'"
  else
    t "R01 $nome $basso/$masc: nessun conflitto, banco creato" "[[ \$(rc r01-$nome) == 0 ]]"
  fi
done <<'EOF'
stessa24 192.168.56.100 192.168.56.200 255.255.255.0 conflitto
larga20 192.168.48.1 192.168.48.50 255.255.240.0 conflitto
larga16 192.168.0.1 192.168.0.50 255.255.0.0 conflitto
stretta28 192.168.56.33 192.168.56.40 255.255.255.240 conflitto
vicina24 192.168.57.1 192.168.57.50 255.255.255.0 libera
altra16 10.0.0.1 10.0.0.50 255.255.0.0 libera
EOF

# ── R06 della prima review, parte non corretta: è R07 di questa ──────
VBoxManage _sim reset; VBoxManage _sim seed
m crea rete-crea
VBoxManage _sim state net-arch saved
m r06a rete-pronto
t "R06 corretto dove c'è il guardiano: rete-pronto rifiuta la VM salvata" '[[ $(rc r06a) == 2 ]] && grep -q "discardstate net-arch" "$OUT/r06a.txt"'
m r06b rete-avvia QUALI=net-arch
t "R06 a metà (R07): rete-avvia la riprende senza avviso" '[[ $(rc r06b) == 0 ]] && [[ "$(st net-arch)" == running ]] && ! grep -q "stato salvato" "$OUT/r06b.txt" && grep -q "startvm torna prima della fine del boot" "$OUT/r06b.txt"'

echo "ok=$ok fail=$ko"
[[ $ko == 0 ]]
