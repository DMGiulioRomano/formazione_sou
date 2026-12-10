#!/usr/bin/env bash
# T603 — Rocky 9.8: lezione 01, passi 2-6, i riquadri della Rocky.
#
# Prerequisito: net-rocky.qcow2 preparato da prova-rocky-t602.sh (VM accesa
# o spenta). Questa prova fa ciò che fa rete-pronto per la Rocky (spegne,
# stacca il cavo NAT, istantanea interna «pronto» del disco), riaccende,
# entra dalla rete di gestione (192.168.56.20) e lancia i comandi dei passi
# 2-6 scritti per la Rocky. La Arch è un network namespace sul ponte vb-lan
# con il MAC del kit (08:00:27:00:0a:03): qui si prova la Rocky, non la Arch.
# Il cavo di enp0s9 si stacca e riattacca con set_link del monitor di QEMU,
# l'equivalente di setlinkstate3 off/on.
set -uo pipefail
B="$(cd "$(dirname "$0")" && pwd)"
R=/var/tmp/review-pr6-v2/rocky
Q="$B/rocky-qemu.sh"
D=$R/net-rocky.qcow2
OUT=$R/t603; rm -rf "$OUT"; mkdir -p "$OUT"
ok=0; ko=0
esito() { if [ "$1" = 0 ]; then echo "ok   $2"; ok=$((ok+1)); else echo "FALLITO $2"; ko=$((ko+1)); fi; }
SSHOPT=(-i "$R/id_t6" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null
        -o LogLevel=ERROR -o ConnectTimeout=5 -o BatchMode=yes)
# shellcheck disable=SC2029  # il comando si compone qui di proposito
vm() { ssh "${SSHOPT[@]}" remoto@192.168.56.20 "$@"; }
# shellcheck disable=SC2029
root() { printf 'remoto\n' | ssh "${SSHOPT[@]}" remoto@192.168.56.20 "sudo -S -p '' bash -c $(printf %q "$1")"; }
A() { ip netns exec arch-t603 "$@"; }

[ -f "$D" ] || { echo "manca net-rocky.qcow2 (prova-rocky-t602.sh)" >&2; exit 2; }

# rete-pronto per la Rocky: spenta, cavo NAT staccato, istantanea
"$Q" spegni "$D" >/dev/null 2>&1 || true
# Al primo giro l'istantanea nasce dallo stato lasciato da T602; ai giri
# successivi si torna a quella, come fa rete-ripristina.
if qemu-img snapshot -l "$D" | grep -qw pronto; then
    qemu-img snapshot -a pronto "$D"; esito $? "ripristino dell'istantanea «pronto» di net-rocky"
else
    qemu-img snapshot -c pronto "$D"; esito $? "istantanea «pronto» del disco di net-rocky"
fi
pkill -f 'dnsmasq.*vb-gestione' 2>/dev/null || true   # dopo la preparazione il DHCP non serve
"$Q" avvia "$D" clone 2220 >/dev/null
"$Q" mon "$D" 'set_link nat off' >/dev/null           # cableconnected1 off
"$Q" mon "$D" 'info network' > "$OUT/qemu-rete.txt"

# La «Arch» su lan
ip netns del arch-t603 2>/dev/null || true
ip link del t603-arch 2>/dev/null || true
ip netns add arch-t603
ip link add t603-arch type veth peer name enp0s9 netns arch-t603
ip link set t603-arch master vb-lan up
A ip link set enp0s9 address 08:00:27:00:0a:03
A ip link set lo up; A ip link set enp0s9 up
A ip addr add 192.168.10.10/24 dev enp0s9

t=0; until vm true 2>/dev/null; do sleep 5; t=$((t+5)); [ $t -lt 900 ] || break; done
vm true; esito $? "ssh remoto@192.168.56.20 dopo rete-pronto (~${t}s dall'accensione)"

# Passo 2 — Le schede
vm 'ip -br link; echo ---; nmcli device' > "$OUT/passo2.txt" 2>&1
[ "$(awk '/^---/{exit} {n++} END{print n}' "$OUT/passo2.txt")" = 4 ]; esito $? "passo 2: ip -br link stampa 4 righe"
grep -E '^enp0s3 ' "$OUT/passo2.txt" | head -1 > "$OUT/passo2-enp0s3.txt"
grep -q 'NO-CARRIER' "$OUT/passo2-enp0s3.txt"; esito $? "passo 2: enp0s3 senza portante: $(tr -s ' ' < "$OUT/passo2-enp0s3.txt")"
grep -E '^enp0s9 +ethernet +connecting \(getting IP configuration\) +Wired connection 1' "$OUT/passo2.txt" >/dev/null
esito $? "passo 2: nmcli device, enp0s9 «connecting (getting IP configuration)» con «Wired connection 1»"

# Passo 3 — Il cavo e lo switch
vm 'timeout 40 ip monitor link dev enp0s9' > "$OUT/passo3-monitor.txt" 2>&1 &
mpid=$!
sleep 3
"$Q" mon "$D" 'set_link n3 off' >/dev/null
sleep 6
vm 'ip -br link show enp0s9; nmcli -t device | grep ^enp0s9' > "$OUT/passo3-staccato.txt" 2>&1
grep -q 'NO-CARRIER' "$OUT/passo3-staccato.txt"; esito $? "passo 3: cavo staccato, enp0s9 NO-CARRIER"
grep -q '^enp0s9:ethernet:unavailable' "$OUT/passo3-staccato.txt"; esito $? "passo 3: cavo staccato, nmcli device «unavailable»"
"$Q" mon "$D" 'set_link n3 on' >/dev/null
sleep 8
wait "$mpid" 2>/dev/null
vm 'ip -br link show enp0s9; nmcli -t device | grep ^enp0s9' > "$OUT/passo3-riattaccato.txt" 2>&1
grep -q 'LOWER_UP' "$OUT/passo3-riattaccato.txt"; esito $? "passo 3: riattaccato, LOWER_UP"
grep -q '^enp0s9:ethernet:connecting' "$OUT/passo3-riattaccato.txt"; esito $? "passo 3: riattaccato, NetworkManager riprende a chiedere l'indirizzo"
root 'journalctl -k -n 30 | grep enp0s9' > "$OUT/passo3-giornale.txt" 2>&1
grep -q 'e1000: enp0s9 NIC Link is Down' "$OUT/passo3-giornale.txt"; esito $? "passo 3: giornale «e1000: enp0s9 NIC Link is Down»"
grep -q 'e1000: enp0s9 NIC Link is Up 1000 Mbps Full Duplex' "$OUT/passo3-giornale.txt"; esito $? "passo 3: giornale «e1000: enp0s9 NIC Link is Up 1000 Mbps Full Duplex»"
grep -c . "$OUT/passo3-monitor.txt" > "$OUT/passo3-monitor-righe.txt"

# Passo 4 — Gli indirizzi
root 'nmcli connection add type ethernet ifname enp0s9 con-name lan ipv4.method manual ipv4.addresses 192.168.10.20/24 connection.autoconnect-priority 10 && nmcli connection up lan' > "$OUT/passo4-nmcli.txt" 2>&1
esito $? "passo 4: profilo lan aggiunto e attivato"
vm 'ip -br addr show enp0s9; echo ---; ip route; echo ---; ip addr show enp0s9; echo ---; nmcli -t device' > "$OUT/passo4.txt" 2>&1
grep -q '^enp0s9 .*192.168.10.20/24' "$OUT/passo4.txt"; esito $? "passo 4: enp0s9 192.168.10.20/24"
! grep -q '^default' "$OUT/passo4.txt"; esito $? "passo 4: nessuna rotta default"
grep -E '^192.168.10.0/24 ' "$OUT/passo4.txt" > "$OUT/passo4-rotta.txt"
# La lezione scrive «metric 102»; dopo rete-pronto il NAT è staccato e la
# metrica è un'altra (R22): la prova registra il valore osservato.
grep -q 'metric 101 *$' "$OUT/passo4-rotta.txt"; esito $? "passo 4 (R22): la rotta di lan finisce con metric 101, non 102: $(cat "$OUT/passo4-rotta.txt")"
grep -E '^192.168.56.0/24 ' "$OUT/passo4.txt" > "$OUT/passo4-rotta-gestione.txt"
grep -q 'inet 192.168.10.20/24 .*noprefixroute' "$OUT/passo4.txt"; esito $? "passo 4: l'indirizzo ha noprefixroute"

# Passo 5 — Il primo ping e i vicini
A ip neigh show dev enp0s9 > "$OUT/passo5-arch-prima.txt"
A ping -c 3 192.168.10.20 > "$OUT/passo5-ping.txt" 2>&1; esito $? "passo 5: ping dalla Arch alla Rocky"
A ip neigh show dev enp0s9 > "$OUT/passo5-arch-dopo.txt"
grep -q '192.168.10.20 lladdr 08:00:27:00:14:03' "$OUT/passo5-arch-dopo.txt"; esito $? "passo 5: nella Arch la Rocky ha il MAC 08:00:27:00:14:03"
vm 'ip neigh show dev enp0s9' > "$OUT/passo5-rocky.txt" 2>&1
grep -q '192.168.10.10 lladdr 08:00:27:00:0a:03' "$OUT/passo5-rocky.txt"; esito $? "passo 5: nella Rocky la Arch ha il MAC 08:00:27:00:0a:03"

# Passo 6 — Dentro il cavo
root 'ip neigh flush dev enp0s9'
root 'timeout -s INT 25 tcpdump -n -e -i enp0s9 arp or icmp' > "$OUT/passo6-tcpdump.txt" 2>&1 &
tpid=$!
sleep 6
A ip neigh flush dev enp0s9
A ping -c 2 192.168.10.20 > "$OUT/passo6-ping.txt" 2>&1
wait "$tpid" 2>/dev/null
grep -E '^[0-9]{2}:' "$OUT/passo6-tcpdump.txt" > "$OUT/passo6-righe.txt"
grep -q '08:00:27:00:0a:03 > Broadcast, ethertype ARP' "$OUT/passo6-righe.txt"; esito $? "passo 6: richiesta ARP verso «Broadcast» (la parola, come dice la lezione alla riga 260)"
! grep -q 'ff:ff:ff:ff:ff:ff' "$OUT/passo6-righe.txt"; esito $? "passo 6: nessuna riga con ff:ff:ff:ff:ff:ff"
grep -q 'ICMP echo request' "$OUT/passo6-righe.txt" && grep -q 'ICMP echo reply' "$OUT/passo6-righe.txt"; esito $? "passo 6: echo request e reply"
grep -q 'packets captured' "$OUT/passo6-tcpdump.txt"; esito $? "passo 6: alla fine le righe di conteggio"
grep -o -w 'Broadcast' "$OUT/passo6-righe.txt" | head -1 > "$OUT/passo6-broadcast.txt"
root 'tcpdump --version 2>&1 | head -2' > "$OUT/tcpdump-versione.txt"

# Le pagine di manuale citate dalla lezione
vm 'command -v man; man -w tcpdump; man -w pcap-filter; rpm -q man-db man-pages libpcap' > "$OUT/man.txt" 2>&1
echo "nota: man: $(tr '\n' ' ' < "$OUT/man.txt")"

ip netns del arch-t603 2>/dev/null; ip link del t603-arch 2>/dev/null
echo "ok=$ok fail=$ko   (uscite in $OUT; la VM resta accesa)"
[ "$ko" -eq 0 ]
