#!/usr/bin/env bash
# T313 — rete-avvia e rete-spegni con una VM del banco in pausa.
# Uso: banco/prova-pausa.sh   (una riga per prova e ok=N fail=M)
set -uo pipefail
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-t313 VBOXSIM_NETNS=0 VBOXSIM_ACPI_DELAY=1
PR="${PR:-/home/user/pr6}"
OUT=/var/tmp/review-pr6-v2/t313
mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }
m() { local c="$1" tg="$2"; shift 2; (cd "$PR" && env "$@" make "$tg") >"$OUT/$c.txt" 2>&1; echo $? >"$OUT/$c.rc"; }
rc() { cat "$OUT/$1.rc"; }
st() { VBoxManage showvminfo "$1" --machinereadable | sed -n 's/^VMState="\(.*\)"$/\1/p'; }
VBoxManage _sim reset; VBoxManage _sim seed
m crea rete-crea

# ── A: router in pausa, client e server spenti, MAX_ACCESE=3 ─────────
m a0 rete-avvia QUALI=net-debian
VBoxManage controlvm net-debian pause
m a1 rete-avvia
t "A1 rifiuto per il limite: la VM in pausa è contata due volte (1+3=4)" '[[ $(rc a1) == 2 ]] && grep -qx "Con queste sarebbero 4 VM accese, il limite è 3." "$OUT/a1.txt"'
t "A1 nessuna VM accesa" '[[ "$(st net-arch)$(st net-rocky)" == poweroffpoweroff ]]'

# ── B: con MAX_ACCESE=4 il limite non ferma più ──────────────────────
m b1 rete-avvia MAX_ACCESE=4
t "B1 startvm sul router in pausa fallisce: make 2" '[[ $(rc b1) == 2 ]] && grep -q "already locked by a session" "$OUT/b1.txt"'
t "B1 e il ciclo si ferma: client e server restano spenti" '[[ "$(st net-arch)$(st net-rocky)" == poweroffpoweroff ]]'
t "B1 nessun messaggio del kit sulla pausa" '! grep -qi "pausa\|paused" "$OUT/b1.txt"'

# ── C: rete-spegni con il router in pausa ────────────────────────────
m c0 rete-avvia "QUALI=net-arch net-rocky" MAX_ACCESE=4
m c1 rete-spegni
sleep 2
t "C1 rete-spegni spegne le accese e tace sul router in pausa (R06): rc=0" '[[ $(rc c1) == 0 ]] && [[ $(grep -c "spegnimento chiesto" "$OUT/c1.txt") == 2 ]] && ! grep -q net-debian "$OUT/c1.txt"'
t "C1 il router è ancora in pausa" '[[ "$(st net-debian)" == paused ]]'
m c2 rete-pronto
t "C2 rete-pronto lo vede: «'\''net-debian'\'' è '\''paused'\'': prima make rete-spegni»" '[[ $(rc c2) == 2 ]] && grep -q "'\''net-debian'\'' è '\''paused'\'': prima make rete-spegni" "$OUT/c2.txt"'
m c3 rete-spegni
t "C3 ma rete-spegni di nuovo non fa nulla: giro a vuoto" '[[ $(rc c3) == 0 ]] && [[ ! -s "$OUT/c3.txt" || $(grep -vc "^make" "$OUT/c3.txt") == 0 ]] && [[ "$(st net-debian)" == paused ]]'

echo "ok=$ok fail=$ko"
[[ $ko == 0 ]]
