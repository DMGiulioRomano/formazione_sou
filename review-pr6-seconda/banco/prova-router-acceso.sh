#!/usr/bin/env bash
# T507 — Lezione 01 con tutto il banco acceso (make rete-avvia senza QUALI):
# durante la caccia al guasto, cosa cattura tcpdump sulla Rocky, con il filtro
# del passo 6 e senza filtro, mentre la Arch fa il ping del «Sintomo».
# Nel simulatore tutte le schede di una VM accesa sono su: è il caso peggiore
# rispetto a una Debian che lascia giù le schede non configurate.
# Serve root. Uso: banco/prova-router-acceso.sh   (dettagli: SPOILER sez. 10)
set -uo pipefail
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-t507 VBOXSIM_NETNS=1 \
  VBOXSIM_ACPI_DELAY=0 VBOXSIM_LINKUP_DELAY=1
PR="${PR:-/home/user/pr6}"
OUT=/var/tmp/review-pr6-v2/t507
mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }
m() { local c="$1"; shift; (cd "$PR" && env "$@" make "${MK[@]}" </dev/null) >"$OUT/$c.txt" 2>&1; echo $? >"$OUT/$c.rc"; }
rc() { cat "$OUT/$1.rc"; }
trame() { grep -cE '^[0-9]{2}:[0-9]{2}:' "$1"; }
[[ $EUID -eq 0 ]] || { echo "serve root" >&2; exit 2; }
trap 'VBoxManage _sim reset >/dev/null 2>&1' EXIT

VBoxManage _sim reset; VBoxManage _sim seed
MK=(rete-crea); m crea
VBoxManage _sim guest net-arch enp0s8 192.168.56.10/24
VBoxManage _sim guest net-rocky enp0s8 192.168.56.20/24
VBoxManage _sim guest net-debian enp0s8 192.168.56.30/24
MK=(rete-pronto); m pronto
VBoxManage _sim guest net-arch enp0s9 192.168.10.10/24
VBoxManage _sim guest net-rocky enp0s9 192.168.10.20/24
MK=(rete-avvia); m avvia
sleep 3
t "tutto il banco acceso: tre VM" '[[ $(rc crea)$(rc pronto)$(rc avvia) == 000 ]] && [[ $(ip netns list | grep -cE "^net-(arch|debian|rocky)( |$)") == 3 ]]'
MK=(rete-guasto); m guasto LEZIONE=01
t "rete-guasto con tre VM accese: rc=0" '[[ $(rc guasto) == 0 ]]'

# La caccia: tcpdump sulla Rocky (con il filtro del passo 6, poi senza) mentre
# la Arch fa il ping del «Sintomo»
cattura() { # cattura <nome> [filtro...]
  local n="$1"; shift
  ip netns exec net-rocky tcpdump -n -e -i enp0s9 "$@" > "$OUT/$n.txt" 2>&1 & local p=$!
  sleep 1
  ip netns exec net-arch ping -c 15 192.168.10.20 > "$OUT/$n-ping.txt" 2>&1
  sleep 1
  kill -INT "$p" 2>/dev/null; wait "$p" 2>/dev/null
}
cattura filtro arp or icmp
cattura tutto
t "con il filtro del passo 6 (arp or icmp) la Rocky non cattura nulla" '[[ $(trame "$OUT/filtro.txt") == 0 ]]'
t "senza filtro: tutte le trame catturate sono IPv6 (registrate per lo SPOILER)" '! grep -qE "ethertype (ARP|IPv4)" "$OUT/tutto.txt"'
trame "$OUT/tutto.txt" > "$OUT/tutto-conteggio.txt"

# Caso opposto: il router si accende dopo il guasto, mentre la Rocky ascolta
MK=(rete-spegni); m spegni; sleep 1
MK=(rete-avvia); m avvia2 QUALI="net-arch net-rocky"
sleep 3
for f in filtro2 tutto2; do
  if [[ $f == filtro2 ]]; then set -- arp or icmp; else set --; fi
  ip netns exec net-rocky tcpdump -n -e -i enp0s9 "$@" > "$OUT/$f.txt" 2>&1 & p=$!
  sleep 1
  MK=(rete-avvia); m "avvia-router-$f" QUALI=net-debian
  sleep 6
  kill -INT "$p" 2>/dev/null; wait "$p" 2>/dev/null
  MK=(rete-spegni); m "spegni-router-$f" QUALI=net-debian; sleep 1
done
t "router acceso dopo il guasto: rc=0" '[[ $(rc spegni)$(rc avvia2)$(rc avvia-router-filtro2)$(rc avvia-router-tutto2) == 0000 ]]'
t "router acceso dopo il guasto: con il filtro del passo 6 nulla" '[[ $(trame "$OUT/filtro2.txt") == 0 ]]'
t "router acceso dopo il guasto: senza filtro solo IPv6 (registrate per lo SPOILER)" '! grep -qE "ethertype (ARP|IPv4)" "$OUT/tutto2.txt"'
trame "$OUT/tutto2.txt" > "$OUT/tutto2-conteggio.txt"

# Il kernel di questo container non ha IPv6: il filtro del passo 6, compilato,
# dice quali trame passano comunque
tcpdump -d 'arp or icmp' > "$OUT/bpf.txt" 2>&1
t "il filtro «arp or icmp» lascia passare solo ARP e IPv4 con protocollo ICMP, non IPv6" '
  grep -q "jeq *#0x806" "$OUT/bpf.txt" && grep -q "jeq *#0x800" "$OUT/bpf.txt" && grep -q "jeq *#0x1 " "$OUT/bpf.txt" && ! grep -q 0x86dd "$OUT/bpf.txt"'

echo "ok=$ok fail=$ko"
(( ko == 0 ))
