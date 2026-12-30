#!/usr/bin/env bash
# affermazioni08.sh <parte>...: ciò che la lezione 08 dice e che i suoi passi non provano. Banco acceso, allo «Stato finale».
#   attesa     il DHCP con un lease di due minuti: con la regola il client lo rinnova e lo tiene, senza la regola perde l'indirizzo (circa 6 minuti)
#   dhcpcd     il router rinnova l'indirizzo di enp0s3 con il firewall acceso
#   regole     lo script del ritorno: errori nel file, tieni dalla stessa sessione, due prove di fila, ritorno scaduto
#   stopreload stop, restart, reload e un file sbagliato
#   ipv6       il router in IPv6, prima e dopo
#   trace      traceroute dalla Arch alla Rocky
cd "$(dirname "$0")"; . ./amb.sh; dico() { printf '\n######## %s  [%s]\n' "$*" "$(date +%T)"; }
ind() { A 'ip -4 -br addr show enp0s9'; }
attesa() { dico "attesa: lease di due minuti, con la regola"; D 'sudo cp /etc/dnsmasq.d/lan.conf /tmp/lan.conf; sudo sed -i "/^dhcp-range/s/,12h/,2m/; /^dhcp-host/s/,12h//" /etc/dnsmasq.d/lan.conf; grep -E "^dhcp-(range|host)" /etc/dnsmasq.d/lan.conf; sudo systemctl restart dnsmasq'
  A 'networkctl renew enp0s9'; for i in 1 2 3 4 5; do sleep 35; echo "$(date +%T) $(ind)"; done; D 'sudo journalctl -u dnsmasq --since -4min --no-pager | grep -c DHCPACK'
  D 'sudo cp /tmp/lan.conf /etc/dnsmasq.d/lan.conf; sudo systemctl restart dnsmasq'; A 'networkctl reconfigure enp0s9; sleep 12'; ind; }
senza() { dico "attesa: lease di due minuti, senza la regola"; D 'sudo cp /etc/dnsmasq.d/lan.conf /tmp/lan.conf; sudo sed -i "/^dhcp-range/s/,12h/,2m/; /^dhcp-host/s/,12h//" /etc/dnsmasq.d/lan.conf; sudo systemctl restart dnsmasq'
  A 'networkctl renew enp0s9'; sleep 5; echo "$(date +%T) $(ind)"; D 'h=$(sudo nft -a list chain inet filter input | sed -n "s/.*dport 67.*handle //p"); sudo nft delete rule inet filter input handle $h; sudo nft list chain inet filter input | grep -c "dport 67"'
  for i in 1 2 3 4 5; do sleep 35; echo "$(date +%T) $(ind)"; done; A 'curl -s -m 5 http://192.168.20.20/; echo "curl codice $?"'; D 'sudo journalctl -u dnsmasq --since -3min --no-pager | grep -c DHCPACK; sudo nft -f /etc/nftables.conf; sudo cp /tmp/lan.conf /etc/dnsmasq.d/lan.conf; sudo systemctl restart dnsmasq'; A 'networkctl reconfigure enp0s9; sleep 12'; ind; A 'ip route'; }
dhcpcd() { dico "dhcpcd su enp0s3"; D 'ip -4 -br addr show enp0s3; t=$(date "+%F %T"); sudo dhcpcd -n enp0s3; sleep 8; sudo journalctl --since "$t" --no-pager | grep -i "dhcpcd" | tail -8; ip -4 -br addr show enp0s3; ip route show default; sudo nft list chain inet filter input | grep -E "established|counter packets [0-9]+ bytes [0-9]+$"'; }
regole() { dico "un errore nel file"; D 'sudo cp /etc/nftables.nuovo /tmp/n; echo "table inet filter { chain input { boh } }" | sudo tee -a /etc/nftables.nuovo > /dev/null; sudo regole prova; echo "codice $?"; systemctl is-active ritorno.timer; sudo cp /tmp/n /etc/nftables.nuovo'
  dico "tieni dalla stessa sessione"; D 'sudo regole prova; sudo regole tieni; echo "codice $?"; systemctl is-active ritorno.timer; sudo regole prova; systemctl list-timers --no-pager ritorno.timer; sudo systemctl stop ritorno.timer; systemctl is-active ritorno.timer; sudo regole tieni; echo "codice $?"; sudo regole; echo "codice $?"'; }
stopreload() { dico "stop, start, reload"; D 'sudo systemctl stop nftables; sudo nft list ruleset | wc -l; sudo systemctl start nftables; sudo nft list tables; sudo systemctl reload nftables; echo "reload $?"; { cat /etc/nftables.conf; echo "table inet filter { chain input { boh"; } > /tmp/rotto; sudo nft -f /tmp/rotto 2>&1 | head -2; sudo nft list tables; echo "table inet x { chain i { type filter hook input priority 0; iif \"enp9s9\" accept; }
}" > /tmp/iif; sudo nft -c -f /tmp/iif 2>&1 | head -1; sed s/iif/iifname/ /tmp/iif > /tmp/iifn; sudo nft -c -f /tmp/iifn; echo "iifname: codice $?"'; }
ipv6() { dico "IPv6"; local r; r=$(D 'ip -6 -br addr show enp0s9 | grep -o "fe80[^/]*"'); echo "router: $r"; A "ping -6 -c 2 -W 2 $r%enp0s9 | tail -2"; D 'sudo nft flush ruleset'; A "ping -6 -c 2 -W 2 $r%enp0s9 | tail -2"; D 'sudo nft -f /etc/nftables.conf'; }
trace() { dico "traceroute"; A 'traceroute -n -q 1 192.168.20.20; traceroute -n -q 1 -I 192.168.20.20; traceroute -n -q 1 -I 1.1.1.1 | head -4'; }
tracce() { dico "traceroute come nella lezione 03, uno per volta"; A 'traceroute -n 192.168.20.20; echo "codice $?"; sleep 8; traceroute -n -I 192.168.20.20; echo "codice $?"; sleep 8; traceroute -n -m 5 1.1.1.1'; }
spia='maniglia=$(sudo nft -a list chain inet filter input | sed -n "s/^.*counter packets [0-9]* bytes [0-9]* # handle //p" | tail -1); sudo nft insert rule inet filter input position $maniglia log prefix \"fondo: \"'
nomi() { dico "nomi: chi arriva in fondo a input, mentre il router rinnova e i vicini ripartono"; D "$spia"' ; sudo nft list chain inet filter input | tail -5; sudo dhcpcd -n enp0s3; sleep 8'; echo "-- riavvio di Arch e Rocky"; $S root@192.168.56.10 reboot; R 'sudo systemctl reboot'; sleep 25; aspetta 10 20; sleep 5; D 'sudo journalctl -k --since -10min --no-pager -o cat | grep "fondo: " | sed -E "s/MAC=[^ ]* //; s/ (TC|HOPLIMIT|FLOWLBL|TOS|PREC|TTL|ID)=[^ ]*//g"; sudo nft -f /etc/nftables.conf'; }
ipv6b() { dico "IPv6: il ping dalla Arch e dalla Rocky al router, con e senza regole"; A 'ip -6 -br addr; cat /proc/sys/net/ipv6/conf/enp0s9/disable_ipv6'; D 'ip -6 -br addr'
  r9=$(D 'ip -6 -br addr show enp0s9 | grep -o "fe80[^/]*"'); r10=$(D 'ip -6 -br addr show enp0s10 | grep -o "fe80[^/]*"')
  for g in con senza; do echo "-- $g regole"; [ $g = senza ] && D 'sudo nft flush ruleset'; A "ping -6 -c 3 -W 2 $r9%enp0s9 | tail -3; ip -6 neigh show dev enp0s9"; R "ping -6 -c 3 -W 2 $r10%enp0s9 | tail -3; ip -6 neigh show dev enp0s9"; done; D 'sudo nft -f /etc/nftables.conf'; }
for p in "$@"; do "$p"; done
