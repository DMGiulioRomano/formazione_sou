#!/usr/bin/env bash
# mini-prep.sh: la Rocky del mini-banco come alla fine del passo 7 (indirizzi, DNS nel profilo, il sito), con i comandi della lezione
cd "$(dirname "$0")"; export LAV=${LAV:-/home/user/banco}
S="ssh -p 2298 -i $LAV/vm/key -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR"
for i in $(seq 60); do ip netns exec ${N:-mini7} $S -o ConnectTimeout=15 root@127.0.0.1 true 2>/dev/null && break; sleep 2; done
ip netns exec ${N:-mini7} $S root@127.0.0.1 'hostnamectl hostname net-rocky; nmcli connection add type ethernet ifname enp0s8 con-name gestione ipv4.method manual ipv4.addresses 192.168.56.20/24 connection.autoconnect-priority 10
nmcli connection add type ethernet ifname enp0s9 con-name srv ipv4.method manual ipv4.addresses 192.168.20.20/24 ipv4.gateway 192.168.20.1 ipv4.dns 192.168.20.1 connection.autoconnect-priority 10
nmcli connection add type ethernet ifname eth0 con-name nat ipv4.method disabled ipv6.method disabled connection.autoconnect-priority 10; ip -4 -br addr'
./blocchi.py "$KIT/studio/lezioni/networking/06-dns.md" 2 | ip netns exec ${N:-mini7} $S root@127.0.0.1 'sudo() { "$@"; }; . /dev/stdin'
timeout 45 ip netns exec ${N:-mini7} $S root@127.0.0.1 'nmcli connection up gestione; nmcli connection up srv; (sleep 1; nmcli connection up nat) & sleep 2; cat /etc/resolv.conf; getent hosts sito.filiale.internal; curl -sS http://sito.filiale.internal/'
