#!/usr/bin/env bash
# Lezione 03, passi 1-7: comandi del testo. Uso: lez03.sh <passo>...
cd "$(dirname "$0")"; . ./amb.sh
t(){ printf '\n### %s\n' "$*"; }
cap(){ # cap <nome> <host> <secondi> <argomenti di tcpdump>
  local n=$1 h=$2 s=$3; shift 3; $h "timeout $s tcpdump -l -n $* 2>&1" > /tmp/cap.$n & }
for p in "$@"; do case $p in
1) for h in 10 20 30; do $S remoto@192.168.56.$h 'hostname; ip -br addr show enp0s9' 2>&1; done
   t "P1 Debian"; D 'ip -br link; ip route
printf "\nauto enp0s9\niface enp0s9 inet static\n    address 192.168.10.1/24\n\nauto enp0s10\niface enp0s10 inet static\n    address 192.168.20.1/24\n" | sudo tee -a /etc/network/interfaces
sudo ifup enp0s9 enp0s10; ip -br addr; ip route; ip addr show enp0s9 | grep brd' 2>&1
   t "P1 Arch"; A 'ping -c 2 192.168.10.1; echo "codice $?"' ;;
2) t "P2 Arch"; A 'ping -c 3 192.168.10.20; echo "codice $?"'
   t "P2 Rocky"; R 'sudo nmcli connection modify lan connection.id srv ipv4.addresses 192.168.20.20/24
sudo nmcli connection up srv; ip -br addr show enp0s9; ip route; nmcli -f NAME,DEVICE,FILENAME connection show
sudo grep "^id=" /etc/NetworkManager/system-connections/lan.nmconnection
ping -c 2 192.168.20.1; echo "codice $?"; ping -c 2 192.168.10.1; echo "codice $?"' 2>&1 ;;
3) t "P3 Arch"; A 'echo "Gateway=192.168.10.1" >> /etc/systemd/network/10-lan.network; cat /etc/systemd/network/10-lan.network; networkctl reload; networkctl reconfigure enp0s9; ip route; echo "-- due secondi dopo"; sleep 2; ip route; ip route get 192.168.20.20' 2>&1
   cap d Dr 14 -i any icmp; sleep 3; A 'ping -c 2 192.168.20.1; echo "codice $?"; ping -c 3 192.168.20.20; echo "codice $?"'; wait; t tcpdump; cat /tmp/cap.d
   D 'sudo nstat -n' 2>&1; A 'ping -c 3 192.168.20.20 >/dev/null'; D 'sudo nstat' 2>&1 | grep -vE '^Tcp|Octets' ;;
4) t "P4 Debian"; D 'sudo sysctl net.ipv4.ip_forward; sudo sysctl -w net.ipv4.ip_forward=1; echo "net.ipv4.ip_forward = 1" | sudo tee /etc/sysctl.d/90-router.conf' 2>&1
   cap d Dr 13 -i any icmp; cap r Rr 13 -i enp0s9 icmp; sleep 4; A 'ping -c 3 192.168.20.20; echo "codice $?"'; wait; t debian; cat /tmp/cap.d; t rocky; cat /tmp/cap.r
   R 'ip route get 192.168.10.10; nstat -n' 2>&1; A 'ping -c 3 192.168.20.20 >/dev/null'; R nstat | grep -vE '^Tcp[A-Z][a-z]+(Segs|Opens)|Octets' ;;
5) t "P5"; R 'sudo nmcli connection modify srv ipv4.gateway 192.168.20.1; sudo nmcli connection up srv; ip route; ip route get 192.168.10.10' 2>&1
   A 'sysctl net.ipv4.ip_default_ttl; ping -c 2 192.168.10.1; ping -c 2 192.168.20.20; echo "codice $?"' ;;
6) t "P6"; cap d Dr 17 -i any "icmp or arp"; sleep 3; A 'ping -c 2 -t 1 192.168.20.20; echo "codice $?"; ping -c 3 192.168.20.99; echo "codice $?"'; wait; cat /tmp/cap.d ;;
7) t "P7"; R 'systemctl is-active firewalld'; cap r Rr 16 -i enp0s9 "udp or icmp"; sleep 4; A 'traceroute -n 192.168.20.20; echo "codice $?"'; wait; cat /tmp/cap.r ;;
esac; done
