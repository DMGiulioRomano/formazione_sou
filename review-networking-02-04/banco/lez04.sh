#!/usr/bin/env bash
# Lezione 04, passi 1-5: comandi del testo. Uso: lez04.sh <passo>...
cd "$(dirname "$0")"; . ./amb.sh
t(){ printf '\n### %s\n' "$*"; }
cap(){ local s=$1; shift; Dr "timeout $s tcpdump -l -n $* 2>&1" > /tmp/cap.4 & }
pul(){ grep -vE 'WARNING|Promisc|verbose|listening' /tmp/cap.4; }
for p in "$@"; do case $p in
1) for h in 10 20 30; do $S remoto@192.168.56.$h 'hostname; ip route show default' 2>&1; done
   t "P1 Debian"; D 'ip route get 1.1.1.1; ping -c 2 1.1.1.1; echo "codice $?"'; cap 14 -i any "icmp or arp"; sleep 4; t "P1 Arch"; A 'ping -c 3 1.1.1.1; echo "codice $?"'; wait; pul ;;
2) t "P2 Debian"; D 'echo "[$(sudo nft list ruleset)]"; sudo nft add table ip nat
sudo nft add chain ip nat postrouting "{ type nat hook postrouting priority srcnat; }"
sudo nft add rule ip nat postrouting oifname "enp0s3" masquerade
sudo nft list ruleset' 2>&1
   cap 14 -i any icmp; sleep 4; A 'ping -c 2 1.1.1.1; echo "codice $?"'; R 'ping -c 2 1.1.1.1; echo "codice $?"'; wait; pul
   bash -c 'echo "sudo nft add chain ip nat postrouting { type nat hook postrouting priority srcnat; }" | bash -n' ;;
3) t "P3"; Dr 'cp -r /opt/banco/conntrack/usr /; conntrack --version'
   A 'ping -c 1 1.1.1.1 | grep loss'; R "curl -sS -o /dev/null -w '%{http_code}\n' http://1.1.1.1"; D 'sudo conntrack -L; echo; sudo conntrack -L -d 1.1.1.1' 2>&1 ;;
4) t "P4"; A "sysctl net.ipv4.ip_local_port_range; curl -sS -o /dev/null -w '%{http_code} porta %{local_port}\n' --local-port 40000 http://1.1.1.1"
   R "curl -sS -o /dev/null -w '%{http_code} porta %{local_port}\n' --local-port 40000 http://1.1.1.1"; D 'uname -r; sudo conntrack -L -p tcp --dport 80' 2>&1
   A "echo rilancio; curl -sS -o /dev/null -w '%{http_code} porta %{local_port}\n' --local-port 40000 http://1.1.1.1" 2>&1; tail -n 3 /var/tmp/rete24/web.log ;;
5) t "P5"; D 'systemctl is-enabled nftables; cat /etc/nftables.conf; echo ----; sudo nft list table ip nat | sudo tee -a /etc/nftables.conf
sudo nft -c -f /etc/nftables.conf; echo "codice $?"; sudo systemctl enable --now nftables; sudo nft list ruleset; sudo systemctl reboot' 2>&1 ;;
6) t "P5 dopo il riavvio"; D 'sudo nft list table ip nat; systemctl is-active nftables; sudo nft list ruleset | grep -c masquerade' 2>&1; A 'ping -c 2 1.1.1.1; echo "codice $?"'; R "curl -sS -o /dev/null -w '%{http_code}\n' http://1.1.1.1" ;;
esac; done
