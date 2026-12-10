#!/usr/bin/env bash
# T306 — make rete-pronto sul simulatore.
# Uso: banco/prova-rete-pronto.sh   (una riga per prova e ok=N fail=M)
# Niente pipefail: i controlli fanno «VBoxManage … | grep -q», e grep -q chiude
# la pipe alla prima riga; sotto carico VBoxManage prende SIGPIPE e la pipe
# fallirebbe anche con la riga trovata (T806b).
set -u
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-t306 VBOXSIM_NETNS=0 VBOXSIM_ACPI_DELAY=1
PR="${PR:-/home/user/pr6}"
OUT=/var/tmp/review-pr6-v2/t306
mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }
m() { local c="$1" tg="$2"; shift 2; (cd "$PR" && env "$@" make "$tg") >"$OUT/$c.txt" 2>&1; echo $? >"$OUT/$c.rc"; }
rc() { cat "$OUT/$1.rc"; }
k() { VBoxManage showvminfo "$1" --machinereadable | grep -qx "$2"; }
ha() { VBoxManage snapshot "$1" list --machinereadable 2>/dev/null | grep -qx "SnapshotName=\"pronto\""; }
nessuna() { ! ha net-debian && ! ha net-arch && ! ha net-rocky; }
# lancia, una per riga, le righe «  VBoxManage snapshot ... delete pronto» stampate dal kit
esegui_stampati() { grep -E '^  VBoxManage snapshot [a-z-]+ delete pronto$' "$OUT/$1.txt" | while read -r l; do eval "$l" >/dev/null; done; }
VBoxManage _sim reset; VBoxManage _sim seed
m crea rete-crea
t "rete-crea rc=0" '[[ $(rc crea) == 0 ]]'

# ── A: VM accesa o salvata ───────────────────────────────────────────
m a0 rete-avvia QUALI=net-rocky
m a1 rete-pronto
t "A1 una VM accesa: rifiuto, make 2" '[[ $(rc a1) == 2 ]] && grep -q "'\''net-rocky'\'' è '\''running'\'': prima make rete-spegni, poi controlla con make rete-stato" "$OUT/a1.txt"'
t "A1 nulla cambiato: nessuna istantanea, cavi attaccati" 'nessuna && k net-arch "cableconnected1=\"on\""'
m a2 rete-spegni; sleep 2
VBoxManage _sim state net-arch saved
m a3 rete-pronto
t "A3 una VM salvata: rifiuto con discardstate" '[[ $(rc a3) == 2 ]] && grep -q "VBoxManage discardstate net-arch" "$OUT/a3.txt" && nessuna'
VBoxManage discardstate net-arch >/dev/null 2>&1 || VBoxManage _sim state net-arch poweroff

# ── B: il caso normale, anche con QUALI ──────────────────────────────
m b1 rete-pronto QUALI=net-arch
t "B1 rc=0 (QUALI è ignorato: lavora su tutto il banco)" '[[ $(rc b1) == 0 ]]'
t "B1 istantanea pronto su tutte e tre" 'ha net-debian && ha net-arch && ha net-rocky'
t "B1 cavo NAT staccato a client e server, attaccato al router" 'k net-arch "cableconnected1=\"off\"" && k net-rocky "cableconnected1=\"off\"" && k net-debian "cableconnected1=\"on\""'
t "B1 l'istantanea contiene i cavi staccati" 'VBoxManage modifyvm net-arch --cable-connected1 on && VBoxManage snapshot net-arch restore pronto >/dev/null && k net-arch "cableconnected1=\"off\""'
t "B1 messaggio finale" 'grep -qx "Cavo NAT staccato a net-arch e net-rocky: si esce solo dal router." "$OUT/b1.txt"'

# ── C: rilancio a preparazione chiusa ────────────────────────────────
m c1 rete-pronto
t "C1 «già chiusa», make 2, tre comandi delete" '[[ $(rc c1) == 2 ]] && grep -q "La preparazione è già chiusa" "$OUT/c1.txt" && [[ $(grep -cE "^  VBoxManage snapshot [a-z-]+ delete pronto$" "$OUT/c1.txt") == 3 ]]'
esegui_stampati c1
t "C1 i comandi stampati tolgono le tre istantanee" 'nessuna'
m c2 rete-pronto
t "C2 poi rete-pronto chiude di nuovo (rc=0)" '[[ $(rc c2) == 0 ]] && ha net-debian && ha net-arch && ha net-rocky'

# ── D: istantanea fallita a metà (per esempio disco pieno) ───────────
esegui_stampati c1
VBoxManage modifyvm net-arch --cable-connected1 on; VBoxManage modifyvm net-rocky --cable-connected1 on
VBoxManage _sim fail "snapshot take" net-rocky
m d1 rete-pronto
t "D1 take fallito sul server: make 2, pronto solo su router e client" '[[ $(rc d1) == 2 ]] && ha net-debian && ha net-arch && ! ha net-rocky'
t "D1 i cavi sono già staccati prima dell'istantanea" 'k net-arch "cableconnected1=\"off\"" && k net-rocky "cableconnected1=\"off\""'
m d2 rete-pronto
t "D2 rilancio: «fermata a metà», comandi solo per le due con l'istantanea" '[[ $(rc d2) == 2 ]] && grep -q "La preparazione si è fermata a metà: '\''pronto'\'' c'\''è su net-debian net-arch, manca su net-rocky." "$OUT/d2.txt" && [[ $(grep -cE "^  VBoxManage snapshot [a-z-]+ delete pronto$" "$OUT/d2.txt") == 2 ]]'
esegui_stampati d2
m d3 rete-pronto
t "D3 seguiti i comandi, il rilancio chiude (rc=0) su tutte e tre" '[[ $(rc d3) == 0 ]] && ha net-debian && ha net-arch && ha net-rocky'

echo "ok=$ok fail=$ko"
[[ $ko == 0 ]]
