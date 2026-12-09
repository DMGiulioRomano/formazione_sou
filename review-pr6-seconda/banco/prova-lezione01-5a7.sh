#!/usr/bin/env bash
# T503 — Lezione 01, passi 5-7, sul banco creato dal kit della PR in network
# namespace (simulatore, VBOXSIM_NETNS=1). Riprende lo stato di fine passo 4:
# gli indirizzi su lan sono salvati nelle VM con `_sim guest`, come il passo 4
# li rende permanenti. Il namespace radice fa da Mac.
# Serve root. Dura circa 90 s; con VELOCE=1 salta l'attesa di 65 s del passo 5.
# Uso: banco/prova-lezione01-5a7.sh
set -uo pipefail
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-t503 VBOXSIM_NETNS=1 \
  VBOXSIM_ACPI_DELAY=0 VBOXSIM_LINKUP_DELAY=1
PR="${PR:-/home/user/pr6}"
OUT=/var/tmp/review-pr6-v2/t503
VELOCE="${VELOCE:-0}"
mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }
m() { local c="$1"; shift; (cd "$PR" && env "$@" make "${MK[@]}" </dev/null) >"$OUT/$c.txt" 2>&1; echo $? >"$OUT/$c.rc"; }
rc() { cat "$OUT/$1.rc"; }
A() { ip netns exec net-arch "$@"; }
R() { ip netns exec net-rocky "$@"; }
[[ $EUID -eq 0 ]] || { echo "serve root" >&2; exit 2; }
trap 'VBoxManage _sim reset >/dev/null 2>&1' EXIT

# ── Stato di fine passo 4 ────────────────────────────────────────────
VBoxManage _sim reset; VBoxManage _sim seed
MK=(rete-crea); m crea
VBoxManage _sim guest net-arch enp0s8 192.168.56.10/24
VBoxManage _sim guest net-rocky enp0s8 192.168.56.20/24
VBoxManage _sim guest net-debian enp0s8 192.168.56.30/24
MK=(rete-pronto); m pronto
MK=(rete-istantanea); m ist QUALI="net-arch net-rocky" NOME=inizio-01
VBoxManage _sim guest net-arch enp0s9 192.168.10.10/24
VBoxManage _sim guest net-rocky enp0s9 192.168.10.20/24
MK=(rete-avvia); m avvia QUALI="net-arch net-rocky"
sleep 2
t "fine passo 4: kit rc=0, 192.168.10.10 e .20 su enp0s9" '
  [[ $(rc crea)$(rc pronto)$(rc ist)$(rc avvia) == 0000 ]] &&
  ip -n net-arch -br addr show enp0s9 | grep -q 192.168.10.10/24 && ip -n net-rocky -br addr show enp0s9 | grep -q 192.168.10.20/24'

# ── Passo 5 ──────────────────────────────────────────────────────────
A ip neigh show dev enp0s9 > "$OUT/p5-prima.txt"
A ping -c 3 192.168.10.20 > "$OUT/p5-ping.txt" 2>&1; echo $? > "$OUT/p5-ping.rc"
A ip neigh show dev enp0s9 > "$OUT/p5-dopo.txt"
R ip neigh show dev enp0s9 > "$OUT/p5-rocky.txt"
t "passo 5: prima del ping la Arch non ha la Rocky" '! grep -q "^192.168.10.20 " "$OUT/p5-prima.txt"'
t "passo 5, Verifica: il ping risponde (3 su 3)" '[[ $(cat "$OUT/p5-ping.rc") == 0 ]] && grep -q "3 received" "$OUT/p5-ping.txt"'
t "passo 5, Verifica: la voce della Rocky ha il MAC 08:00:27:00:14:03, REACHABLE" 'grep -qE "^192\.168\.10\.20 lladdr 08:00:27:00:14:03 REACHABLE" "$OUT/p5-dopo.txt"'
t "passo 5: anche la Rocky ha imparato la Arch" 'grep -qE "^192\.168\.10\.10 lladdr 08:00:27:00:0a:03 " "$OUT/p5-rocky.txt"'
if [[ "$VELOCE" != 1 ]]; then
  sleep 65
  A ip neigh show dev enp0s9 > "$OUT/p5-minuto.txt"
  t "passo 5: dopo un minuto senza traffico la voce resta, in STALE" 'grep -qE "^192\.168\.10\.20 lladdr 08:00:27:00:14:03 STALE" "$OUT/p5-minuto.txt"'
fi

# ── Passo 6 ──────────────────────────────────────────────────────────
R ip neigh flush dev enp0s9
ip netns exec net-rocky tcpdump -n -e -i enp0s9 arp or icmp > "$OUT/p6-tcpdump.txt" 2>&1 & TD=$!
sleep 2
A ip neigh flush dev enp0s9
A ping -c 2 192.168.10.20 > "$OUT/p6-ping.txt" 2>&1
sleep 11
kill -INT "$TD" 2>/dev/null; wait "$TD" 2>/dev/null
grep -E 'ARP|IPv4' "$OUT/p6-tcpdump.txt" | sed -E 's/^[0-9:.]+ //' > "$OUT/p6-trame.txt"
t "passo 6: prima trama, richiesta ARP della Arch a ff:ff:ff:ff:ff:ff" 'head -1 "$OUT/p6-trame.txt" | grep -q "^08:00:27:00:0a:03 > ff:ff:ff:ff:ff:ff, ethertype ARP.*Request who-has 192.168.10.20 tell 192.168.10.10"'
t "passo 6: seconda, la risposta ARP della Rocky, diretta alla Arch" 'sed -n 2p "$OUT/p6-trame.txt" | grep -q "^08:00:27:00:14:03 > 08:00:27:00:0a:03, ethertype ARP.*Reply 192.168.10.20 is-at 08:00:27:00:14:03"'
t "passo 6: poi due echo request e due echo reply, alternati" '[[ "$(sed -n 3,6p "$OUT/p6-trame.txt" | grep -o "echo request\|echo reply" | tr "\n" ,)" == "echo request,echo reply,echo request,echo reply," ]]'
t "passo 6: una sola trama verso ff:ff:ff:ff:ff:ff" '[[ $(grep -c "> ff:ff:ff:ff:ff:ff" "$OUT/p6-trame.txt") == 1 ]]'
t "passo 6: «una decina di secondi dopo»: la verifica ARP in unicast fra le due" '[[ $(sed -n "7,\$p" "$OUT/p6-trame.txt" | grep -c "ethertype ARP") -ge 1 ]] && ! sed -n "7,\$p" "$OUT/p6-trame.txt" | grep -q "ff:ff:ff:ff:ff:ff"'
t "passo 6, Verifica: tcpdump chiude con tre righe di conteggio" '[[ $(grep -c "packets captured\|packets received by filter\|packets dropped by kernel" "$OUT/p6-tcpdump.txt") == 3 ]]'

# ── Passo 7 ──────────────────────────────────────────────────────────
ping -c 2 -W 2 192.168.56.20 > "$OUT/p7-mac-gestione.txt" 2>&1; echo $? > "$OUT/p7-mac-gestione.rc"
ping -c 2 -W 2 192.168.10.20 > "$OUT/p7-mac-lan.txt" 2>&1; echo $? > "$OUT/p7-mac-lan.rc"
ip route get 192.168.56.20 > "$OUT/p7-route-gestione.txt" 2>&1
ip route get 192.168.10.20 > "$OUT/p7-route-lan.txt" 2>&1
A ping -c 2 -W 2 192.168.56.1 > "$OUT/p7-arch-mac.txt" 2>&1; echo $? > "$OUT/p7-arch-mac.rc"
A ping -c 2 -W 2 10.0.2.2 > "$OUT/p7-arch-nat.txt" 2>&1; echo $? > "$OUT/p7-arch-nat.rc"
t "passo 7: Mac → 192.168.56.20 risponde, e la rotta esce dal bridge di gestione" '[[ $(cat "$OUT/p7-mac-gestione.rc") == 0 ]] && grep -q "dev h-gestione" "$OUT/p7-route-gestione.txt"'
t "passo 7: Mac → 192.168.10.20 non risponde, e la rotta non è quella di gestione" '[[ $(cat "$OUT/p7-mac-lan.rc") != 0 ]] && ! grep -q "dev h-gestione" "$OUT/p7-route-lan.txt"'
t "passo 7: Arch → 192.168.56.1 (il Mac) risponde" '[[ $(cat "$OUT/p7-arch-mac.rc") == 0 ]]'
t "passo 7: Arch → 10.0.2.2: errore immediato «Network is unreachable», rc=2" '[[ $(cat "$OUT/p7-arch-nat.rc") == 2 ]] && grep -q "Network is unreachable" "$OUT/p7-arch-nat.txt"'

echo "ok=$ok fail=$ko"
(( ko == 0 ))
