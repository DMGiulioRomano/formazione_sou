#!/usr/bin/env bash
# SPOILER. Da inizio-04: guasto 03 corretto dopo due riparazioni diverse; poi stanze doppie e riavvio
cd "$(dirname "$0")"; export KIT="${KIT:-/home/user/corr}"; . ./amb.sh
k rete-spegni >/dev/null 2>&1; for i in $(seq 40); do [ -z "$(VBoxManage list runningvms)" ] && break; sleep 1; done
NOME=inizio-04 k rete-ripristina 2>&1 | tail -1; k rete-avvia | tail -1; ./su.sh 90 192.168.56.10 192.168.56.20 192.168.56.30
p(){ echo "  ping dalla Arch: $(A 'ping -c 2 -W 2 192.168.20.20 | grep -o "[0-9]*% packet loss"')  routes=[$(R 'nmcli -g ipv4.routes connection show srv')]"; }
g(){ ./guasto.exp 03 remoto | grep -E 'Lezione|Il server|codice'; p; }
echo "== guasto, due volte"; g; g
echo "== A: tolta la rotta"; R 'sudo nmcli connection modify srv -ipv4.routes "192.168.10.0/24 192.168.20.254"; sudo nmcli connection up srv >/dev/null' 2>&1; p; g
echo "== B: rotta verso il router giusto"; R 'sudo nmcli connection modify srv ipv4.routes "192.168.10.0/24 192.168.20.1"; sudo nmcli connection up srv >/dev/null' 2>&1; p; g
R 'sudo nmcli connection modify srv ipv4.routes ""; sudo nmcli connection up srv >/dev/null' 2>&1; p
echo "== stanze doppie sulla Debian, riavvio"; D 'printf "\nauto enp0s9\niface enp0s9 inet static\n    address 192.168.10.1/24\n\nauto enp0s10\niface enp0s10 inet static\n    address 192.168.20.1/24\n" | sudo tee -a /etc/network/interfaces >/dev/null; sudo systemctl reboot' 2>&1; sleep 8; ./su.sh 80 192.168.56.30; D 'systemctl is-active networking; ip -br -4 addr; ip route show default' 2>&1; p
echo FINE
