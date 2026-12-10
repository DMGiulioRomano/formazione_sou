#!/usr/bin/env bash
# T312 — make lab-distruggi su una VM di partenza che ha cloni collegati (il
# banco), sul simulatore con l'albero dei dischi di T302.
# Uso: banco/prova-lab-distruggi.sh   (una riga per prova e ok=N fail=M)
# Niente pipefail: i controlli fanno «VBoxManage … | grep -q», e grep -q chiude
# la pipe alla prima riga; sotto carico VBoxManage prende SIGPIPE e la pipe
# fallirebbe anche con la riga trovata (T806b).
set -u
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-t312 VBOXSIM_NETNS=0 VBOXSIM_ACPI_DELAY=1
PR="${PR:-/home/user/pr6}"
OUT=/var/tmp/review-pr6-v2/t312
mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }
m() { local c="$1" tg="$2"; shift 2; (cd "$PR" && printf 'y\n' | env "$@" make "$tg") >"$OUT/$c.txt" 2>&1; echo $? >"$OUT/$c.rc"; }
rc() { cat "$OUT/$1.rc"; }
esiste() { VBoxManage list vms | grep -q "^\"$1\" "; }
# il disco base di lab-rocky, dal suo nome nel simulatore
base_rocky() { ls /var/tmp/review-pr6-v2/sim-t312/disks | grep -c '^lab-rocky-base.vdi$'; }

# ── A: con il banco in piedi ─────────────────────────────────────────
VBoxManage _sim reset; VBoxManage _sim seed
m crea rete-crea
m a1 lab-distruggi VM=lab-rocky
t "A1 lab-distruggi della VM di partenza: errore, make 2" '[[ $(rc a1) == 2 ]] && grep -q "because it has 1 child media" "$OUT/a1.txt"'
t "A1 «VM eliminata» non compare" '! grep -q "eliminata" "$OUT/a1.txt"'
t "A1 lab-rocky non è più registrata" '! esiste lab-rocky'
t "A1 il suo disco base resta (lo usa il clone)" '[[ $(base_rocky) == 1 ]]'
t "A1 net-rocky resta accessibile e si accende" 'VBoxManage showvminfo net-rocky --machinereadable >/dev/null && (cd "$PR" && make rete-avvia QUALI=net-rocky >/dev/null) && (cd "$PR" && make rete-spegni QUALI=net-rocky >/dev/null)'
m a2 rete-crea
t "A2 rete-crea ora si ferma: «Manca la VM di partenza 'lab-rocky'»" '[[ $(rc a2) == 2 ]] && grep -qx "Manca la VM di partenza '\''lab-rocky'\''." "$OUT/a2.txt"'
t "A2 e consiglia di installare Debian (R05)" 'grep -q "Debian si installa con: VM=deb-base make lab-crea" "$OUT/a2.txt"'
m a3 lab-distruggi VM=lab-rocky
t "A3 rilancio di lab-distruggi: «non registrata, salto», rc=0" '[[ $(rc a3) == 0 ]] && grep -qx "VM '\''lab-rocky'\'' non registrata, salto." "$OUT/a3.txt"'
sleep 2

# ── B: nell'ordine giusto, prima il banco ────────────────────────────
VBoxManage _sim reset; VBoxManage _sim seed
m crea2 rete-crea
m b1 rete-distruggi
m b2 lab-distruggi VM=lab-rocky
t "B prima rete-distruggi, poi lab-distruggi: «VM 'lab-rocky' eliminata.»" '[[ $(rc b2) == 0 ]] && grep -qx "VM '\''lab-rocky'\'' eliminata." "$OUT/b2.txt" && [[ $(base_rocky) == 0 ]]'

echo "ok=$ok fail=$ko"
[[ $ko == 0 ]]
