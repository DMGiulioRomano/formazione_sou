#!/usr/bin/env bash
# SPOILER: la seconda parte riproduce il guasto della lezione 01. Non leggerla
# prima di aver fatto la lezione; il racconto è in SPOILER-guasto-01.md.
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
  ip netns del ${A}2 2>/dev/null
  ip netns del ${R}2 2>/dev/null
  ip link del br-prova-vicini 2>/dev/null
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

# ── Un vicino noto che diventa irraggiungibile, con la portante su ───────
# Secondo banco: le due schede su un bridge Linux, che fa da switch. Poi la
# porta del vicino esce dal bridge: le due schede restano UP e LOWER_UP, ma
# le trame non arrivano più. Serve a misurare i tempi e gli stati della
# tabella dei vicini descritti in arp(7) e ip-neighbour(8).
BR=br-prova-vicini
ip netns del ${A}2 2>/dev/null; ip netns del ${R}2 2>/dev/null
ip link del $BR 2>/dev/null
ip link add $BR type bridge; ip link set $BR up
ip netns add ${A}2; ip netns add ${R}2
ip link add pva type veth peer name pva-br
ip link add pvr type veth peer name pvr-br
ip link set pva netns ${A}2; ip link set pvr netns ${R}2
ip link set pva-br master $BR up; ip link set pvr-br master $BR up
ip -n ${A}2 link set pva name enp0s9 address 08:00:27:00:0a:03
ip -n ${R}2 link set pvr name enp0s9 address 08:00:27:00:14:03
ip -n ${A}2 addr add 192.168.10.10/24 dev enp0s9
ip -n ${R}2 addr add 192.168.10.20/24 dev enp0s9
ip -n ${A}2 link set enp0s9 up; ip -n ${R}2 link set enp0s9 up
sleep 1
ip netns exec ${A}2 ping -c 2 -W 1 192.168.10.20 >/dev/null 2>&1
ip link set pvr-br nomaster
sleep 1

esito "la portante resta su da entrambi i capi" "2" \
  "$(( $(ip netns exec ${A}2 ip link show enp0s9 | grep -c LOWER_UP) + $(ip netns exec ${R}2 ip link show enp0s9 | grep -c LOWER_UP) ))"

# voce portata a STALE senza aspettare i 15-45 s di REACHABLE
ip netns exec ${A}2 ip neigh change 192.168.10.20 lladdr 08:00:27:00:14:03 nud stale dev enp0s9
ip netns exec ${A}2 ip -ts monitor neigh dev enp0s9 >"$TMP/mon" 2>&1 &
mon=$!
ip netns exec ${A}2 tcpdump -n -e -i enp0s9 arp >"$TMP/arp" 2>&1 &
dmp=$!
sleep 1
inizio=$(date +%s)
ip netns exec ${A}2 ping -c 15 -W 1 192.168.10.20 >"$TMP/ping15" 2>&1
sleep 1
kill -INT $dmp 2>/dev/null; kill $mon 2>/dev/null; wait $dmp $mon 2>/dev/null

esito "da STALE il kernel passa a PROBE e poi a FAILED" "PROBE FAILED" \
  "$(awk '{print $NF}' "$TMP/mon" | grep -E '^(PROBE|FAILED)$' | head -2 | tr '\n' ' ' | sed 's/ $//')"
esito "le sonde unicast prima del primo FAILED sono tre" "3" \
  "$(awk '/> 08:00:27:00:14:03, ethertype ARP/ && /Request who-has 192.168.10.20/' "$TMP/arp" | wc -l)"
primo="$(awk '/Request who-has/ {print $1; exit}' "$TMP/arp")"
esito "la prima sonda parte dopo delay_first_probe_time, non subito" "si" \
  "$(ip netns exec ${A}2 awk -v d="$(cat /proc/sys/net/ipv4/neigh/default/delay_first_probe_time)" 'BEGIN{print (d>=4 && d<=6) ? "si" : "no"}')"
esito "dopo il primo FAILED il kernel riprova in broadcast, a gruppi di tre" "3" \
  "$(awk '/> ff:ff:ff:ff:ff:ff, ethertype ARP/' "$TMP/arp" | head -3 | wc -l)"
# a fine ping la voce può essere FAILED o già in un nuovo tentativo
# (INCOMPLETE): in entrambi i casi è lì e non è risolta
esito "la voce resta in tabella, irrisolta" "si" \
  "$(ip netns exec ${A}2 ip neigh show dev enp0s9 \
     | awk '/^192.168.10.20 (FAILED|INCOMPLETE)/{t="si"} END{print (t=="si") ? "si" : "no"}')"

# Il filtro di ip neigh contro grep
ip netns exec ${A}2 ping -c 1 -W 1 192.168.10.200 >/dev/null 2>&1
sleep 1
esito "ip neigh | grep 192.168.10.2 prende anche 192.168.10.200" "2" \
  "$(ip netns exec ${A}2 ip neigh | grep -c 192.168.10.2)"
esito "ip neigh show 192.168.10.20 prende solo quella voce" "1" \
  "$(ip netns exec ${A}2 ip neigh show 192.168.10.20 | grep -c .)"

# Riparazione: la porta torna sul bridge
ip link set pvr-br master $BR up
sleep 2
ip netns exec ${A}2 ping -c 2 -W 2 192.168.10.20 >/dev/null 2>&1
esito "rimesse sullo stesso switch, le due macchine si vedono di nuovo" "0" "$?"
# dall'altro capo la voce esisteva già: usandola passa per DELAY e diventa
# REACHABLE solo dopo la sonda, cioè delay_first_probe_time dopo. Da qui
# «qualche secondo dopo» che la lezione 01 chiede nella sua ultima «Verifica».
ip netns exec ${R}2 ping -c 2 -W 2 192.168.10.10 >/dev/null 2>&1
subito="$(ip netns exec ${R}2 ip neigh show dev enp0s9 | awk '{print $NF}')"
sleep 8
esito "subito dopo il ping la voce è in DELAY o REACHABLE" "si" \
  "$([[ "$subito" == DELAY || "$subito" == REACHABLE ]] && echo si || echo "no ($subito)")"
esito "e qualche secondo dopo il vicino è REACHABLE dall'altro capo" "192.168.10.10 lladdr 08:00:27:00:0a:03 REACHABLE" \
  "$(ip netns exec ${R}2 ip neigh show dev enp0s9 | tr -s ' ' | sed 's/ $//')"

# Limite del banco finto, non un esito: l'errore ICMP che il kernel genera
# per il pacchetto perso non torna al socket attraverso una veth, perciò qui
# `ping` non stampa la riga che stamperebbe su una macchina vera. Il kernel
# l'errore lo genera: si vede nei contatori.
printf 'nota    errore ICMP generato dal kernel: %s; righe stampate da ping: %s (vedi log/T112a.log)\n' \
  "$(ip netns exec ${A}2 nstat -az 2>/dev/null | awk '/IcmpOutDestUnreachs/{print $2}')" \
  "$(grep -c 'Destination Host Unreachable' "$TMP/ping15")"

ip netns del ${A}2 2>/dev/null; ip netns del ${R}2 2>/dev/null; ip link del $BR 2>/dev/null

printf '\nok=%d falliti=%d\n' "$ok" "$ko"
[[ $ko -eq 0 ]]
