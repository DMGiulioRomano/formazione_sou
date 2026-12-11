#!/usr/bin/env bash
# Terza review: i comandi che 0918cf4 aggiunge ai testi, sul simulatore.
#   PR=<worktree> banco/prova-testi.sh
set -u
SIM="${SIM:-/var/tmp/review-pr6-v3/seconda/review-pr6-seconda/banco/sim}"
export PATH="$SIM:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v3/sim-testi VBOXSIM_NETNS=0 VBOXSIM_ACPI_DELAY=1
PR="${PR:-/var/tmp/review-pr6-v3/pr}"
OUT=/var/tmp/review-pr6-v3/out-testi/$(basename "$PR"); mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ok=$((ok+1)); else echo "FAIL $1"; ko=$((ko+1)); fi; }
m() { local c="$1" tg="$2"; shift 2; (cd "$PR" && env "$@" make "$tg") >"$OUT/$c.txt" 2>&1 < /dev/null; echo $? >"$OUT/$c.rc"; }
x() { local c="$1"; shift; "$@" >"$OUT/$c.txt" 2>&1; echo $? >"$OUT/$c.rc"; }
rc() { cat "$OUT/$1.rc"; }
mostra() { echo "--- $1 (rc=$(rc "$1"))"; grep -v '^0%' "$OUT/$1.txt" | sed 's/^/    /'; }
st() { VBoxManage showvminfo "$1" --machinereadable | sed -n 's/^VMState="\(.*\)"$/\1/p'; }
esiste() { VBoxManage list vms | cut -d'"' -f2 | grep -Fqx "$1"; }
ha() { VBoxManage snapshot "$1" list --machinereadable 2>/dev/null | grep -Eq "^SnapshotName(-[0-9]+)*=\"$2\"$"; }
nuovo() { VBoxManage _sim reset >/dev/null; VBoxManage _sim seed >/dev/null; }
echo "kit: $PR ($(git -C "$PR" rev-parse --short HEAD))"

# ── R12: «Smontare il banco», 00-percorso.md:147-160, nell'ordine ──────
nuovo; m s0 rete-crea; m s1 rete-pronto
x s2 bash -c 'echo y | (cd "$0" && make rete-distruggi)' "$PR"
x s3 VBoxManage snapshot lab-arch delete base-rete
x s4 VBoxManage snapshot lab-rocky delete base-rete
x s5 VBoxManage snapshot deb-base delete base-rete
# Il simulatore non conosce «hostonlynet remove» e non rifiuta di togliere
# un'istantanea con un clone collegato: quelle due frasi sono provate sul
# sorgente e sul manuale (log/T105.log).
t "R12 smontaggio nell'ordine del percorso: rete-distruggi e i tre snapshot delete escono con 0" '[[ "$(rc s2)$(rc s3)$(rc s4)$(rc s5)" == 0000 ]]'
t "R12 restano le VM di partenza, senza base-rete" 'esiste lab-arch && esiste lab-rocky && esiste deb-base && ! ha lab-arch base-rete && ! ha lab-rocky base-rete && ! ha deb-base base-rete'

# ── R14: secondo giro della lezione 01 ────────────────────────────────
nuovo; m p0 rete-crea; m p1 rete-pronto
m g1 rete-istantanea "QUALI=net-arch net-rocky" NOME=inizio-01
m g2 rete-avvia "QUALI=net-arch net-rocky"
# lavoro della lezione: qui un cambio di configurazione visibile (cavo NAT)
m g3 rete-spegni "QUALI=net-arch net-rocky"; sleep 2
m g4 rete-nat NODO=net-arch CAVO=on
# secondo giro: la riga di «Prima di cominciare»
m g5 rete-istantanea "QUALI=net-arch net-rocky" NOME=inizio-01
mostra g5
t "R14 al secondo giro rete-istantanea rifiuta e stampa i comandi" '[[ $(rc g5) == 2 ]] && grep -q "VBoxManage snapshot net-arch delete inizio-01" "$OUT/g5.txt"'
# opzione 1 del testo: «toglila e rilancia»
x g6 VBoxManage snapshot net-arch delete inizio-01
x g7 VBoxManage snapshot net-rocky delete inizio-01
m g8 rete-istantanea "QUALI=net-arch net-rocky" NOME=inizio-01
t "R14 opzione 1: la nuova inizio-01 si fa" '[[ $(rc g8) == 0 ]]'
cab="$(VBoxManage showvminfo net-arch --machinereadable | sed -n 's/^cableconnected1="\(.*\)"$/\1/p')"
echo "    cavo NAT di net-arch nella nuova inizio-01: $cab (in «pronto» è off)"
t "R14 opzione 1: la nuova inizio-01 non è lo «Stato di partenza» della lezione" '[[ "$cab" == on ]]'
# il ritorno allo stato di partenza che manca nel testo
m g9 rete-ripristina "QUALI=net-arch net-rocky"
cab="$(VBoxManage showvminfo net-arch --machinereadable | sed -n 's/^cableconnected1="\(.*\)"$/\1/p')"
t "R14 con make rete-ripristina (pronto) prima, si riparte dallo stato giusto" '[[ $(rc g9) == 0 && "$cab" == off ]]'

printf '\nok=%d fail=%d\n' "$ok" "$ko"
[[ $ko -eq 0 ]]
