#!/usr/bin/env bash
# SPOILER. Riparazioni del guasto 02, ognuna seguita da «Rifai il guasto»
cd "$(dirname "$0")"; . ./amb.sh
s(){ A 'ping -c 1 -W 2 192.168.10.20 | grep -o "[0-9]*% packet loss"; ping -c 1 -W 2 -I 192.168.10.150 192.168.10.20 | grep -o "[0-9]*% packet loss"' | tr '\n' ' '; echo "$(R 'nmcli -t -f NAME,DEVICE connection show | grep enp0s9')"; }
A 'ip addr add 192.168.10.150/24 dev enp0s9 2>/dev/null'
g(){ ./guasto.exp 02 remoto | grep -E 'Lezione|Il banco|Il server|codice'; echo "   .10 / .150: $(s)"; }
echo "== guasto"; g
echo "== A: /24 nel profilo"; R 'p="$(nmcli -g GENERAL.CONNECTION device show enp0s9)"; sudo nmcli connection modify "$p" ipv4.addresses 192.168.10.20/24; sudo nmcli connection up "$p" >/dev/null' 2>&1; echo "   riparato: $(s)"; g
echo "== B: rotta verso l'altra metà"; R 'p="$(nmcli -g GENERAL.CONNECTION device show enp0s9)"; sudo nmcli connection modify "$p" +ipv4.routes 192.168.10.128/25; sudo nmcli connection up "$p" >/dev/null' 2>&1; echo "   riparato: $(s)"; g
echo "== C: profilo rifatto con un altro nome"; R 'p="$(nmcli -g GENERAL.CONNECTION device show enp0s9)"; sudo nmcli connection delete "$p" >/dev/null; sudo nmcli connection add type ethernet con-name server-lan ifname enp0s9 ipv4.method manual ipv4.addresses 192.168.10.20/24 >/dev/null; sudo nmcli connection up server-lan >/dev/null' 2>&1; sleep 1; echo "   riparato: $(s)"; g
