#!/usr/bin/env bash
# T501 — Il banco creato dal kit della PR, con le VM come network namespace
# (simulatore, VBOXSIM_NETNS=1), contro la topologia di 00-percorso.md
# (tabella delle schede, disegno, passo 4 e «Verifica»).
# Il namespace radice fa da Mac: ha 192.168.56.1 sul bridge di `gestione`.
# Gli indirizzi della scheda di gestione dentro le VM (passo 3) si mettono con
# `_sim guest`, come se il sistema della VM li avesse salvati.
# Serve root. Uso: banco/prova-banco-netns.sh
set -uo pipefail
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-t501 VBOXSIM_NETNS=1 \
  VBOXSIM_ACPI_DELAY=0 VBOXSIM_LINKUP_DELAY=1
PR="${PR:-/home/user/pr6}"
OUT=/var/tmp/review-pr6-v2/t501
mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }
m() { local c="$1"; shift; (cd "$PR" && make "$@" </dev/null) >"$OUT/$c.txt" 2>&1; echo $? >"$OUT/$c.rc"; }
rc() { cat "$OUT/$1.rc"; }
[[ $EUID -eq 0 ]] || { echo "serve root" >&2; exit 2; }

schede() { ip -n "$1" -br link | awk '{print $1}' | sed 's/@.*//' | grep -v '^lo$' | sort | tr '\n' ' '; }
mac() { ip -n "$1" -br link show "$2" | awk '{print $3}'; }
# porte di un bridge, come <vm>:<scheda>, ordinate
porte() {
  local b="$1" p v
  for p in $(ip -br link show master "$b" | awk '{print $1}' | sed 's/@.*//'); do
    v="$(VBoxManage _sim dump | python3 -c 'import json,sys; s=json.load(sys.stdin); i=int(sys.argv[1]); print([v["name"] for v in s["vms"].values() if v["idx"]==i][0])' "$(sed 's/^s\([0-9]*\)n.*/\1/' <<< "$p")")"
    echo "$v:${p##*n}"
  done | sort | tr '\n' ' '
}

VBoxManage _sim reset; VBoxManage _sim seed
m crea rete-crea
t "rete-crea: rc=0" '[[ $(rc crea) == 0 ]]'
# Passo 3: l'indirizzo fisso della scheda di gestione, salvato nella VM
VBoxManage _sim guest net-arch enp0s8 192.168.56.10/24
VBoxManage _sim guest net-rocky enp0s8 192.168.56.20/24
VBoxManage _sim guest net-debian enp0s8 192.168.56.30/24
m avvia rete-avvia
t "rete-avvia: rc=0 e tre namespace" '[[ $(rc avvia) == 0 ]] && [[ $(ip netns list | grep -cE "^net-(arch|debian|rocky)( |$)") == 3 ]]'

# Tabella delle schede
t "net-arch: enp0s3 enp0s8 enp0s9"            '[[ "$(schede net-arch)" == "enp0s3 enp0s8 enp0s9 " ]]'
t "net-rocky: enp0s3 enp0s8 enp0s9"           '[[ "$(schede net-rocky)" == "enp0s3 enp0s8 enp0s9 " ]]'
t "net-debian: enp0s3 enp0s8 enp0s9 enp0s10"  '[[ "$(schede net-debian)" == "enp0s10 enp0s3 enp0s8 enp0s9 " ]]'
t "MAC 08:00:27:00:<id>:<scheda> (id 10, 20, 30 in esadecimale)" '
  for x in net-arch:0a net-rocky:14 net-debian:1e; do
    for n in 1:enp0s3 2:enp0s8 3:enp0s9; do
      [[ "$(mac ${x%%:*} ${n#*:})" == "08:00:27:00:${x#*:}:0${n%%:*}" ]] || exit 1
    done
  done
  [[ "$(mac net-debian enp0s10)" == "08:00:27:00:1e:04" ]]'
t "MAC tutti diversi (10 schede)" '[[ $(for v in net-arch net-rocky net-debian; do ip -n $v -br link | awk "\$1!=\"lo\"{print \$3}"; done | sort -u | wc -l) == 10 ]]'

# Disegno: chi sta su quale rete
porte i-lan  > "$OUT/porte-lan.txt"
porte i-srv  > "$OUT/porte-srv.txt"
porte h-gestione > "$OUT/porte-gestione.txt"
t "lan: le schede 3 di net-arch, net-debian e net-rocky (lezioni 01-02)" '[[ "$(cat "$OUT/porte-lan.txt")" == "net-arch:3 net-debian:3 net-rocky:3 " ]]'
t "srv: solo la scheda 4 di net-debian"       '[[ "$(cat "$OUT/porte-srv.txt")" == "net-debian:4 " ]]'
t "gestione: le schede 2 delle tre VM"        '[[ "$(cat "$OUT/porte-gestione.txt")" == "net-arch:2 net-debian:2 net-rocky:2 " ]]'
t "gestione: il Mac è 192.168.56.1/24"        'ip -br addr show h-gestione | grep -q "192.168.56.1/24"'

# Passo 2: prima di rete-pronto il cavo NAT è attaccato a tutti
t "prima di rete-pronto: enp0s3 con il cavo su tutte e tre" '
  for v in net-arch net-rocky net-debian; do ip -n $v link show enp0s3 | grep -q NO-CARRIER && exit 1; done; true'

# Passo 4
m spegni rete-spegni
sleep 1
m pronto rete-pronto
m avvia2 rete-avvia
sleep 2
t "passo 4: rete-spegni, rete-pronto, rete-avvia: rc=0" '[[ $(rc spegni)$(rc pronto)$(rc avvia2) == 000 ]]'
t "dopo rete-pronto: cavo NAT staccato al client e al server" '
  ip -n net-arch link show enp0s3 | grep -q NO-CARRIER && ip -n net-rocky link show enp0s3 | grep -q NO-CARRIER'
t "dopo rete-pronto: cavo NAT attaccato al router" '! ip -n net-debian link show enp0s3 | grep -q NO-CARRIER'
t "Verifica: dal Mac rispondono .10, .20 e .30" '
  for h in 10 20 30; do ping -c1 -W1 192.168.56.$h || exit 1; done'
ip netns exec net-arch nc -l 192.168.56.10 22 >/dev/null 2>&1 & srv=$!
sleep 0.5
t "passo 4: dal Mac una connessione TCP a 192.168.56.10:22 arriva" 'nc -z -w1 192.168.56.10 22'
kill "$srv" 2>/dev/null; wait "$srv" 2>/dev/null
t "Verifica: nel client e nel server nessuna rotta default (nel simulatore nessuno ne dà)" '
  ! ip -n net-arch route | grep -q ^default && ! ip -n net-rocky route | grep -q ^default'
t "gestione non porta da una rete di lavoro all'altra: dal client 192.168.20.1 non risponde" '! ip netns exec net-arch ping -c1 -W1 192.168.20.1'

# Riaccensione e ripristino: stessa rete
m spegni2 rete-spegni; sleep 1
m rip rete-ripristina
m avvia3 rete-avvia; sleep 2
t "rete-ripristina e riaccensione: stesse schede, stessi MAC, gestione risponde" '
  [[ $(rc rip)$(rc avvia3) == 00 ]] && [[ "$(mac net-arch enp0s9)" == "08:00:27:00:0a:03" ]] && ping -c1 -W1 192.168.56.20'

m spegni3 rete-spegni; sleep 1
VBoxManage _sim reset
echo "ok=$ok fail=$ko"
(( ko == 0 ))
