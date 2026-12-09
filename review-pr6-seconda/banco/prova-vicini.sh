#!/usr/bin/env bash
# Prove ripetibili per i passi 5-7 della lezione 01 (T111), in network namespace.
# Imita due VM sulla rete interna `lan`: stessi nomi di scheda, stessi MAC del banco.
#   08:00:27:00:0a:03 = net-arch,  scheda 3   (config.sh: 080027 00 <id in hex> <scheda>)
#   08:00:27:00:14:03 = net-rocky, scheda 3
# Serve root e il supporto ai network namespace. Con VELOCE=1 salta l'attesa di 65 s.
set -uo pipefail

A=t111arch
R=t111rocky
TMP="$(mktemp -d)"
ok=0; ko=0
VELOCE="${VELOCE:-0}"

pulisci() {
  ip netns del $A 2>/dev/null
  ip netns del $R 2>/dev/null
  rm -rf "$TMP"
}
trap pulisci EXIT

esito() { # esito "nome" "atteso" "ottenuto"
  if [[ "$2" == "$3" ]]; then printf 'ok      %s\n' "$1"; ok=$((ok+1))
  else printf 'FALLITO %s\n        atteso:   %s\n        ottenuto: %s\n' "$1" "$2" "$3"; ko=$((ko+1)); fi
}

if [[ $EUID -ne 0 ]]; then echo "serve root" >&2; exit 2; fi

ip netns del $A 2>/dev/null; ip netns del $R 2>/dev/null
ip netns add $A
ip netns add $R
ip link add t111a type veth peer name t111r
ip link set t111a netns $A
ip link set t111r netns $R
ip -n $A link set t111a name enp0s9 address 08:00:27:00:0a:03
ip -n $R link set t111r name enp0s9 address 08:00:27:00:14:03
ip -n $A addr add 192.168.10.10/24 dev enp0s9
ip -n $R addr add 192.168.10.20/24 dev enp0s9
ip -n $A link set enp0s9 up
ip -n $R link set enp0s9 up
sleep 1

# ── Passo 5: la tabella dei vicini ───────────────────────────────────────
vuota="$(ip netns exec $A ip neigh show dev enp0s9 | wc -l)"
esito "passo 5: prima del ping la tabella della Arch non ha la Rocky" "0" "$vuota"

ip netns exec $A ping -c 3 -W 2 192.168.10.20 >"$TMP/ping" 2>&1
esito "passo 5: il ping risponde" "0" "$?"

dopo="$(ip netns exec $A ip neigh show dev enp0s9 | tr -s ' ' | sed 's/ $//')"
esito "passo 5: subito dopo, MAC della Rocky e stato REACHABLE" \
  "192.168.10.20 lladdr 08:00:27:00:14:03 REACHABLE" "$dopo"

if [[ "$VELOCE" != 1 ]]; then
  sleep 65
  tardi="$(ip netns exec $A ip neigh show dev enp0s9 | tr -s ' ' | sed 's/ $//')"
  esito "passo 5: dopo un minuto senza traffico la voce resta, in STALE" \
    "192.168.10.20 lladdr 08:00:27:00:14:03 STALE" "$tardi"
fi

# ── Passo 6: tcpdump -n -e ───────────────────────────────────────────────
cattura() { # cattura <file> <secondi da aspettare dopo il ping> <opzioni di tcpdump...>
  local f="$1" coda="$2"; shift 2
  ip netns exec $R ip neigh flush dev enp0s9
  ip netns exec $A ip neigh flush dev enp0s9
  ip netns exec $R tcpdump "$@" -i enp0s9 arp or icmp >"$f" 2>&1 &
  local p=$!
  sleep 2
  ip netns exec $A ping -c 2 -W 2 192.168.10.20 >/dev/null 2>&1
  sleep "$coda"
  kill -INT $p 2>/dev/null
  wait $p 2>/dev/null
}

# la coda di 11 s copre la sonda NUD che la Rocky manda ~5 s dopo l'ultimo ping,
# cioè quello che la lezione fa vedere con «una decina di secondi dopo il ping»
cattura "$TMP/con-n" 11 -n -e
cattura "$TMP/senza-n" 3 -e

esito "passo 6: con -n la destinazione broadcast è numerica" \
  "1" "$(grep -c '> ff:ff:ff:ff:ff:ff, ethertype ARP' "$TMP/con-n")"
esito "passo 6: con -n la parola Broadcast non compare" \
  "0" "$(grep -c Broadcast "$TMP/con-n")"
esito "passo 6: senza -n compare la parola Broadcast" \
  "1" "$(grep -c '> Broadcast, ethertype ARP' "$TMP/senza-n")"
esito "passo 6: la prima trama è la richiesta ARP in broadcast" \
  "Request" "$(grep -o 'Request\|Reply' "$TMP/con-n" | head -1)"
esito "passo 6: tcpdump chiude con tre righe di conteggio" "3" \
  "$(grep -c 'packets captured\|packets received by filter\|packets dropped by kernel' "$TMP/con-n")"
esito "passo 6: dopo il ping arriva la sonda NUD unicast della Rocky" \
  "1" "$(grep -c '08:00:27:00:14:03 > 08:00:27:00:0a:03, ethertype ARP (0x0806).*Request who-has 192.168.10.10' "$TMP/con-n")"

# ── Passo 7: ping su una scheda senza indirizzo (cavo NAT staccato) ──────
ip netns exec $A ping -c 2 -W 2 10.0.2.2 >"$TMP/nat" 2>&1
rcnat=$?
esito "passo 7: ping al NAT senza rotta esce subito con errore (rc=2)" "2" "$rcnat"
esito "passo 7: il messaggio è «connect: Network is unreachable»" \
  "1" "$(grep -c 'connect: Network is unreachable' "$TMP/nat")"

printf '\nok=%d falliti=%d\n' "$ok" "$ko"
[[ $ko -eq 0 ]]
