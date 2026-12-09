#!/usr/bin/env bash
# T304 — rete-stato, rete-avvia, rete-spegni e MAX_ACCESE sul simulatore.
# Uso: banco/prova-rete-vita.sh   (una riga per prova e ok=N fail=M)
set -uo pipefail
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-t304 VBOXSIM_NETNS=0 VBOXSIM_ACPI_DELAY=1
PR="${PR:-/home/user/pr6}"
OUT=/var/tmp/review-pr6-v2/t304
mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }
# m <caso> <target> [VAR=val ...]: make nel kit, uscita in $OUT/<caso>.txt, codice in .rc
m() { local c="$1" tg="$2"; shift 2; (cd "$PR" && env "$@" make "$tg") >"$OUT/$c.txt" 2>&1; echo $? >"$OUT/$c.rc"; }
rc() { cat "$OUT/$1.rc"; }
st() { VBoxManage showvminfo "$1" --machinereadable | sed -n 's/^VMState="\(.*\)"$/\1/p'; }
VBoxManage _sim reset; VBoxManage _sim seed

# ── rete-stato prima del banco ───────────────────────────────────────
m a0 rete-stato
t "A0 rete-stato senza banco: rc=0" '[[ $(rc a0) == 0 ]]'
t "A0 tre righe «non creata», router per primo" '[[ $(grep -c "non creata$" "$OUT/a0.txt") == 3 ]] && head -1 "$OUT/a0.txt" | grep -q "^net-debian "'
t "A0 «Reti host-only:» senza reti" 'grep -qx "Reti host-only:" "$OUT/a0.txt"'

m crea rete-crea
t "rete-crea rc=0" '[[ $(rc crea) == 0 ]]'

# ── rete-stato a banco spento ────────────────────────────────────────
m a1 rete-stato
t "A1 tre VM poweroff, istantanea «—»" '[[ $(grep -cE "^net-(debian|arch|rocky) +poweroff +istantanea: —$" "$OUT/a1.txt") == 3 ]]'
t "A1 router: quattro schede, la 4 su srv" 'sed -n "/^net-debian/,/^net-arch/p" "$OUT/a1.txt" | grep -qE "^    scheda 4  intnet +srv +cavo on +080027001E04$"'
t "A1 client: tre schede, scheda 1 nat con rete «-»" 'sed -n "/^net-arch/,/^net-rocky/p" "$OUT/a1.txt" | grep -qE "^    scheda 1  nat +- +cavo on +080027000A01$" && [[ $(sed -n "/^net-arch/,/^net-rocky/p" "$OUT/a1.txt" | grep -c "^    scheda") == 3 ]]'
t "A1 scheda 2 su gestione (hostonlynetwork)" 'grep -qE "^    scheda 2  hostonlynetwork +gestione +cavo on +0800270014" "$OUT/a1.txt"'
t "A1 la rete gestione è elencata, rientrata" 'grep -qx "    Name:            gestione" "$OUT/a1.txt"'

# ── rete-avvia ───────────────────────────────────────────────────────
m b1 rete-avvia
t "B1 rete-avvia rc=0" '[[ $(rc b1) == 0 ]]'
t "B1 ordine di accensione: router, client, server" '[[ "$(grep -o "^Waiting for VM \"[a-z-]*\"" "$OUT/b1.txt" | tr -d "\"" | cut -d" " -f4 | tr "\n" " ")" == "net-debian net-arch net-rocky " ]]'
t "B1 avviso sul boot" 'grep -q "startvm torna prima della fine del boot" "$OUT/b1.txt"'
m b2 rete-avvia
t "B2 di nuovo: «Già accese», rc=0" '[[ $(rc b2) == 0 ]] && grep -qx "Già accese: net-debian net-arch net-rocky" "$OUT/b2.txt"'

# ── rete-spegni ──────────────────────────────────────────────────────
m c1 rete-spegni
t "C1 rete-spegni: tre «spegnimento chiesto»" '[[ $(grep -c ": spegnimento chiesto$" "$OUT/c1.txt") == 3 ]]'
sleep 2
t "C1 dopo il ritardo ACPI le tre sono poweroff" '[[ "$(st net-debian)$(st net-arch)$(st net-rocky)" == poweroffpoweroffpoweroff ]]'

# ── QUALI ────────────────────────────────────────────────────────────
m d1 rete-avvia QUALI=net-arch
t "D1 QUALI=net-arch accende solo il client" '[[ "$(st net-arch)" == running && "$(st net-debian)" == poweroff && "$(st net-rocky)" == poweroff ]]'
m d2 rete-avvia "QUALI=net-arch net-rocky"
t "D2 QUALI con due nomi: accende solo quella spenta" '[[ $(grep -c "^Waiting for VM" "$OUT/d2.txt") == 1 ]] && [[ "$(st net-rocky)" == running ]]'
m d3 rete-spegni QUALI=net-rocky
sleep 2
t "D3 rete-spegni QUALI=net-rocky spegne solo il server" '[[ "$(st net-rocky)" == poweroff && "$(st net-arch)" == running ]]'

# ── MAX_ACCESE ───────────────────────────────────────────────────────
VBoxManage _sim state lab-arch running
m e1 rete-avvia MAX_ACCESE=3
t "E1 client e lab-arch accese, limite 3: rifiuta (2+2>3)" '[[ $(rc e1) != 0 ]] && grep -q "Con queste sarebbero 4 VM accese, il limite è 3." "$OUT/e1.txt"'
t "E1 elenca le accese, anche quella fuori dal banco" 'grep -qx "  lab-arch" "$OUT/e1.txt" && grep -qx "  net-arch" "$OUT/e1.txt"'
t "E1 nessuna VM accesa dal rifiuto" '[[ "$(st net-debian)" == poweroff && "$(st net-rocky)" == poweroff ]]'
VBoxManage _sim state lab-arch paused
m e2 rete-avvia MAX_ACCESE=3
t "E2 una VM fuori in pausa conta come accesa (la RAM resta presa)" '[[ $(rc e2) != 0 ]] && grep -q "sarebbero 4 VM accese" "$OUT/e2.txt"'
m e3 rete-avvia MAX_ACCESE=4
t "E3 con MAX_ACCESE=4 passa" '[[ $(rc e3) == 0 ]] && [[ "$(st net-debian)$(st net-rocky)" == runningrunning ]]'

echo "ok=$ok fail=$ko"
[[ $ko == 0 ]]
