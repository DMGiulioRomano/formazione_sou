#!/usr/bin/env bash
# T305 — make rete-nat sul simulatore, con le VM accese in network namespace.
# Uso: banco/prova-rete-nat.sh   (una riga per prova e ok=N fail=M; serve root)
# Niente pipefail: i controlli fanno «VBoxManage … | grep -q», e grep -q chiude
# la pipe alla prima riga; sotto carico VBoxManage prende SIGPIPE e la pipe
# fallirebbe anche con la riga trovata (T806b).
set -u
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-t305 VBOXSIM_NETNS=1 VBOXSIM_ACPI_DELAY=1
PR="${PR:-/home/user/pr6}"
OUT=/var/tmp/review-pr6-v2/t305
mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }
m() { local c="$1" tg="$2"; shift 2; (cd "$PR" && env "$@" make "$tg") >"$OUT/$c.txt" 2>&1; echo $? >"$OUT/$c.rc"; }
rc() { cat "$OUT/$1.rc"; }
k() { VBoxManage showvminfo "$1" --machinereadable | grep -qx "$2"; }
# stato del collegamento visto dalla VM: la scheda 1 è enp0s3
link() { ip -n "$1" -o link show enp0s3; }
VBoxManage _sim reset; VBoxManage _sim seed

# ── argomenti e guardiani, prima del banco ───────────────────────────
m a1 rete-nat
t "A1 senza argomenti: uso, make 2" '[[ $(rc a1) == 2 ]] && grep -q "^Uso: NODO=<vm> CAVO=on|off make rete-nat" "$OUT/a1.txt"'
m a2 rete-nat NODO=net-arch CAVO=si
t "A2 CAVO=si: uso" '[[ $(rc a2) == 2 ]] && grep -q "^Uso:" "$OUT/a2.txt"'
m a3 rete-nat NODO=lab-arch CAVO=off
t "A3 VM fuori dal banco: rifiuto, lab-arch intatta" '[[ $(rc a3) == 2 ]] && grep -q "'\''lab-arch'\'' non è una VM del banco" "$OUT/a3.txt" && k lab-arch "cableconnected1=\"on\""'
m a4 rete-nat NODO=net-arch CAVO=off
t "A4 banco non creato: «non registrata»" '[[ $(rc a4) == 2 ]] && grep -q "VM '\''net-arch'\'' non registrata: prima make rete-crea" "$OUT/a4.txt"'

m crea rete-crea
t "rete-crea rc=0" '[[ $(rc crea) == 0 ]]'

# ── VM spenta: cambia la configurazione ──────────────────────────────
m b1 rete-nat NODO=net-arch CAVO=off
t "B1 VM spenta: «cavo NAT off», configurazione off" '[[ $(rc b1) == 0 ]] && grep -qx "net-arch: cavo NAT off" "$OUT/b1.txt" && k net-arch "cableconnected1=\"off\""'
m b2 rete-avvia QUALI=net-arch
t "B2 accesa dopo: enp0s3 senza portante dentro la VM" 'link net-arch | grep -q "NO-CARRIER"'

# ── VM accesa: stacca e riattacca al volo ────────────────────────────
m c1 rete-nat NODO=net-arch CAVO=on
t "C1 VM accesa, CAVO=on: enp0s3 con portante" 'sleep 1; link net-arch | grep -v -q "NO-CARRIER" && link net-arch | grep -q "state UP"'
m c2 rete-nat NODO=net-arch CAVO=off
t "C2 VM accesa, CAVO=off: enp0s3 senza portante" 'link net-arch | grep -q "NO-CARRIER"'
t "C2 e la configurazione lo ricorda (SaveSettings)" 'k net-arch "cableconnected1=\"off\""'
m c3 rete-nat NODO=net-arch CAVO=off
t "C3 stesso comando di nuovo: idempotente" '[[ $(rc c3) == 0 ]]'

# ── VM salvata e in pausa ────────────────────────────────────────────
m d0 rete-spegni QUALI=net-arch; sleep 2
VBoxManage _sim state net-arch saved
m d1 rete-nat NODO=net-arch CAVO=on
t "D1 VM salvata: modifyvm passa" '[[ $(rc d1) == 0 ]] && k net-arch "cableconnected1=\"on\""'
VBoxManage _sim state net-arch poweroff
m d2 rete-avvia QUALI=net-arch
VBoxManage controlvm net-arch pause
m d3 rete-nat NODO=net-arch CAVO=off
t "D3 VM in pausa: errore di VirtualBox (R08), make 2" '[[ $(rc d3) == 2 ]] && grep -q "already locked for a session" "$OUT/d3.txt"'
t "D3 e il cavo resta com'era" 'k net-arch "cableconnected1=\"on\""'
VBoxManage controlvm net-arch resume; VBoxManage controlvm net-arch poweroff 2>/dev/null

echo "ok=$ok fail=$ko"
[[ $ko == 0 ]]
