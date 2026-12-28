#!/usr/bin/env bash
# SPOILER: gli indizi seguiti uno per uno, la riparazione, e la verifica dopo il riavvio
cd "$(dirname "$0")"; . ./amb.sh
C="curl -sS -m 5 -o /dev/null -w '%{http_code}\n' http://1.1.1.1; echo \"codice \$?\""
echo "== indizio 1"; D 'sudo timeout 9 tcpdump -n -i enp0s9 2>/dev/null' & sleep 3; A "$C"; wait
echo "== indizio 2"; A 'ip route get 1.1.1.1; ip route'
echo "== indizio 3"; D 'sudo timeout 14 tcpdump -n -v -i enp0s9 "port 67 or port 68" 2>/dev/null | grep -A20 "Reply" | tail -20' & sleep 3; A 'networkctl reconfigure enp0s9'; wait
echo "== riparato sul server"; D 'sudo sed -i "s/^dhcp-option=option:router,.*/dhcp-option=option:router,192.168.10.1/" /etc/dnsmasq.d/lan.conf; sudo dnsmasq --test --conf-file=/etc/dnsmasq.d/lan.conf; sudo systemctl restart dnsmasq'
echo "== indizio 4: senza toccare la Arch"; A "$C"
A 'networkctl reconfigure enp0s9'; sleep 8; echo "== dopo reconfigure"; A "$C"
