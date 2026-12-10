#!/usr/bin/env bash
# T307 — make rete-istantanea e make rete-ripristina sul simulatore.
# Uso: banco/prova-rete-istantanea.sh   (una riga per prova e ok=N fail=M)
# Niente pipefail: i controlli fanno «VBoxManage … | grep -q», e grep -q chiude
# la pipe alla prima riga; sotto carico VBoxManage prende SIGPIPE e la pipe
# fallirebbe anche con la riga trovata (T806b).
set -u
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-t307 VBOXSIM_NETNS=0 VBOXSIM_ACPI_DELAY=1
PR="${PR:-/home/user/pr6}"
OUT=/var/tmp/review-pr6-v2/t307
mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }
m() { local c="$1" tg="$2"; shift 2; (cd "$PR" && env "$@" make "$tg") >"$OUT/$c.txt" 2>&1; echo $? >"$OUT/$c.rc"; }
rc() { cat "$OUT/$1.rc"; }
k() { VBoxManage showvminfo "$1" --machinereadable | grep -qx "$2"; }
st() { VBoxManage showvminfo "$1" --machinereadable | sed -n 's/^VMState="\(.*\)"$/\1/p'; }
ha() { VBoxManage snapshot "$1" list --machinereadable 2>/dev/null | grep -qE "^SnapshotName(-[0-9]+)*=\"$2\"$"; }
DUE="net-arch net-rocky"
VBoxManage _sim reset; VBoxManage _sim seed
m crea rete-crea
m pronto rete-pronto
t "banco creato e pronto" '[[ $(rc crea) == 0 && $(rc pronto) == 0 ]]'

# ── A: rete-istantanea ───────────────────────────────────────────────
m a1 rete-istantanea
t "A1 senza NOME: uso, make 2" '[[ $(rc a1) == 2 ]] && grep -q "^Uso: NOME=<nome> make rete-istantanea" "$OUT/a1.txt"'
m a2 rete-istantanea "QUALI=$DUE" NOME=inizio-01
t "A2 comando della lezione: rc=0, istantanea sulle due" '[[ $(rc a2) == 0 ]] && ha net-arch inizio-01 && ha net-rocky inizio-01 && ! ha net-debian inizio-01'
t "A2 messaggio" 'grep -qx "Istantanea '\''inizio-01'\'' su: net-arch net-rocky" "$OUT/a2.txt"'
VBoxManage _sim state net-rocky saved
m a3 rete-istantanea "QUALI=$DUE" NOME=altra
t "A3 una VM salvata: rifiuto prima di toccarne una" '[[ $(rc a3) == 2 ]] && grep -q "VBoxManage discardstate net-rocky" "$OUT/a3.txt" && ! ha net-arch altra'
VBoxManage _sim state net-rocky poweroff

# ── B: take fallito a metà (log/T203.log sez. E) ─────────────────────
VBoxManage _sim fail "snapshot take" net-rocky
m b1 rete-istantanea "QUALI=$DUE" NOME=prova-b
t "B1 take fallito sul secondo: make 2, istantanea solo sul primo" '[[ $(rc b1) == 2 ]] && ha net-arch prova-b && ! ha net-rocky prova-b'
t "B1 nessun messaggio del kit sul fallimento a metà" '! grep -q "a metà" "$OUT/b1.txt"'
m b2 rete-istantanea "QUALI=$DUE" NOME=prova-b
t "B2 rilancio: rifiuto «ha già un'istantanea», nessun rimedio stampato" '[[ $(rc b2) == 2 ]] && grep -qx "'\''net-arch'\'' ha già un'\''istantanea '\''prova-b'\''." "$OUT/b2.txt" && ! grep -q "delete" "$OUT/b2.txt"'
m b3 rete-ripristina "QUALI=$DUE" NOME=prova-b
t "B3 e rete-ripristina la rifiuta: manca sul secondo" '[[ $(rc b3) == 2 ]] && grep -qx "'\''net-rocky'\'' non ha un'\''istantanea '\''prova-b'\''." "$OUT/b3.txt"'
VBoxManage snapshot net-arch delete prova-b >/dev/null
m b4 rete-istantanea "QUALI=$DUE" NOME=prova-b
t "B4 tolta a mano dal primo, il rilancio passa" '[[ $(rc b4) == 0 ]] && ha net-arch prova-b && ha net-rocky prova-b'

# ── C: rete-ripristina ───────────────────────────────────────────────
m c0 rete-avvia "QUALI=$DUE"
m c1 rete-ripristina "QUALI=$DUE" NOME=inizio-01
t "C1 VM accese: rifiuto, make 2" '[[ $(rc c1) == 2 ]] && grep -q "prima make rete-spegni" "$OUT/c1.txt"'
m c2 rete-spegni "QUALI=$DUE"; sleep 2
VBoxManage modifyvm net-arch --cable-connected3 off
m c3 rete-ripristina "QUALI=$DUE" NOME=inizio-01
t "C3 spente: rc=0, la modifica è annullata" '[[ $(rc c3) == 0 ]] && k net-arch "cableconnected3=\"on\""'
t "C3 messaggio" 'grep -qx "Ripristinata '\''inizio-01'\'' su: net-arch net-rocky" "$OUT/c3.txt"'
t "C3 l'istantanea resta (si può ripristinare di nuovo)" 'ha net-arch inizio-01 && ha net-rocky inizio-01'
VBoxManage _sim state net-arch saved
m c4 rete-ripristina "QUALI=$DUE" NOME=inizio-01
t "C4 una VM salvata è ammessa: lo stato salvato si butta" '[[ $(rc c4) == 0 ]] && [[ "$(st net-arch)" == poweroff ]]'
m c5 rete-ripristina NOME=inizio-01
t "C5 senza QUALI: il router non ha inizio-01, rifiuto prima di toccare le altre" '[[ $(rc c5) == 2 ]] && grep -qx "'\''net-debian'\'' non ha un'\''istantanea '\''inizio-01'\''." "$OUT/c5.txt"'
VBoxManage modifyvm net-arch --cable-connected1 on
m c6 rete-ripristina
t "C6 senza NOME: ripristina pronto su tutto il banco" '[[ $(rc c6) == 0 ]] && grep -qx "Ripristinata '\''pronto'\'' su: net-debian net-arch net-rocky" "$OUT/c6.txt" && k net-arch "cableconnected1=\"off\""'

# ── D: istantanea presa a VM accesa ──────────────────────────────────
m d0 rete-avvia QUALI=net-arch
m d1 rete-istantanea QUALI=net-arch NOME=calda
t "D1 a VM accesa l'istantanea si fa (comprende la RAM)" '[[ $(rc d1) == 0 ]] && ha net-arch calda'
m d2 rete-spegni QUALI=net-arch; sleep 2
m d3 rete-ripristina QUALI=net-arch NOME=calda
t "D3 ripristinata, la VM torna nello stato salvato" '[[ $(rc d3) == 0 ]] && [[ "$(st net-arch)" == saved ]]'

echo "ok=$ok fail=$ko"
[[ $ko == 0 ]]
