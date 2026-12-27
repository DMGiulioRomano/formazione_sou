#!/usr/bin/env bash
# Lezione 02, passi 1-6: comandi del testo, uscite nel log
cd "$(dirname "$0")"; . ./amb.sh
t(){ printf '\n### %s\n' "$*"; }
cap(){ Rr "timeout $1 tcpdump -l -n -e -i enp0s9 arp or icmp 2>&1" > /tmp/cap02 & sleep 4; }
t "P0"; for h in 10 20; do $S remoto@192.168.56.$h 'hostname; ip -br addr show enp0s9'; done
t "P1 Arch"; A 'ip -4 addr show enp0s9; ip -4 route show dev enp0s9'
t "P1 Rocky"; R 'ip -4 addr show enp0s9; ip -4 route show dev enp0s9'
t "P2 Arch"; A 'for i in 192.168.10.20 192.168.10.200 192.168.10.255 192.168.20.20 192.168.10.10; do ip route get $i; done; ip route show table local' 2>&1
t "P3"; cap 22; A 'date +%T; ping -c 3 192.168.10.20; echo "codice $?"; date +%T; time ping -c 3 192.168.10.200; echo "codice $?"; time ping -c 3 192.168.20.20; echo "codice $?"' 2>&1; wait; cat /tmp/cap02
t "P4"; A 'ping -c 3 192.168.10.020; ping -c 3 192.168.010.020; getent ahosts 192.168.010.020; which man; ls /usr/share/man/man3/inet_aton* 2>&1' 2>&1
t "P5"; A 'ip addr add 192.168.11.77/23 brd + dev enp0s9; ip -4 addr show enp0s9; ip route; ip route get 192.168.10.20; ip route get 192.168.11.5; ip addr del 192.168.11.77/23 dev enp0s9; echo dopo; ip route' 2>&1
t "P6"; A 'ip addr add 192.168.10.150/24 brd + dev enp0s9; ip -4 addr show enp0s9; ip route; ip route get 192.168.10.20' 2>&1
cap 14; A 'ping -c 2 -I 192.168.10.150 192.168.10.20' 2>&1; wait; cat /tmp/cap02; R 'ip neigh show dev enp0s9'
