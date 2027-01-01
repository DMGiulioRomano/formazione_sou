#!/usr/bin/env bash
# mie-affermazioni.sh <nome>...: le frasi della lezione 08 che nessun riquadro prova. Parte dallo «Stato finale» e ci torna.
cd "$(dirname "$0")"; . ./amb.sh
d() { printf '\n== %s [%s]\n' "$*" "$(date +%T)"; }
Dx() { $S remoto@192.168.56.30 "${P}export PATH=\$PATH:/usr/sbin; $(cat)" 2>&1; }
Rx() { $S remoto@192.168.56.20 "$P$(cat)" 2>&1; }
servizio() { d 'nftables.service: ExecStop, ExecReload, Before'; D 'systemctl cat nftables | grep -E "^(Before|Wants|Exec|Default)"; grep -c . /etc/nftables.nuovo'; }
atomico() { d 'un file sbagliato con reload: restano le regole di prima'; Dx <<'F'
echo 'questa non è una regola' | sudo tee -a /etc/nftables.conf > /dev/null; sudo systemctl reload nftables; echo "reload: $?"; sudo nft list ruleset | grep -c accept
sudo sed -i '$d' /etc/nftables.conf; sudo cmp /etc/nftables.conf /etc/nftables.nuovo && sudo systemctl reload nftables; echo "reload: $?"
F
}
stop() { d 'systemctl stop nftables: il sito, internet, la 22 da internet (domanda 1 del «Dopo»)'; D 'sudo systemctl stop nftables; sudo nft list ruleset | wc -l'; A 'curl -sS -m 5 http://192.168.20.20/; echo "sito: $?"; ncat -z -v -w 3 1.1.1.1 80 2>&1 | tail -1'; ssh -p 2230 -o ConnectTimeout=8 remoto@127.0.0.1 true; echo "2230: $?"; D 'sudo systemctl start nftables; sudo nft list ruleset | grep -c accept'; }
dhcp3() { d 'il rinnovo su enp0s3, dove il router è il client (fine del passo 4)'; Dx <<'F'
ps -eo cmd | grep '[d]hcpcd' | head -3; sudo nft reset rules table inet filter > /dev/null
(sudo timeout 14 tcpdump -n -l -i enp0s3 'port 67 or port 68' 2>/dev/null &) ; sleep 2; echo "-- dhcpcd -n (rinnova)"; sudo dhcpcd -n enp0s3 2>&1 | tail -2; sleep 7
sudo conntrack -L -p udp 2>/dev/null | grep -E 'port=6[78]' ; sudo nft list chain inet filter input | grep counter; ip -4 -br addr show enp0s3
F
}
iif() { d 'iif con una scheda che non c è, iifname no'; Dx <<'F'
printf 'table inet t { chain c { type filter hook input priority 0; iif "enp0s77" accept; }; }\n' | sudo nft -c -f - ; echo "iif: $?"; printf 'table inet t { chain c { type filter hook input priority 0; iifname "enp0s77" accept; }; }\n' | sudo nft -c -f - ; echo "iifname: $?"
F
}
tr7() { d 'traceroute, passo 7'; A 'traceroute -n 192.168.20.20 2>&1 | tail -4; echo "--- -I"; traceroute -n -I 192.168.20.20 2>&1 | tail -3'; }
rocky2() { d 'passo 9: una tabella mia accanto a firewalld'; Rx <<'F'
sudo nft list table inet firewalld | head -3; sudo nft list chain inet firewalld filter_INPUT
printf 'table inet mia { chain i { type filter hook input priority 0; tcp dport 8443 accept; tcp dport 80 iifname "enp0s9" drop; }; }\n' | sudo nft -f -
(timeout 25 python3 -m http.server 8443 >/dev/null 2>&1 &) ; sleep 2; sudo firewall-cmd --zone=public --list-services
F
  A 'ncat -z -v -w 3 192.168.20.20 80 2>&1 | tail -1; ncat -z -v -w 3 192.168.20.20 8443 2>&1 | tail -1'; A 'ncat -z -v -w 3 192.168.56.20 8443 2>&1 | tail -1'
  Rx <<'F'
sudo nft delete table inet mia; echo "-- flush ruleset con flags owner"; sudo nft flush ruleset; sudo nft list tables; grep -n Owner /etc/firewalld/firewalld.conf
sudo sed -i 's/^NftablesTableOwner=.*/NftablesTableOwner=no/' /etc/firewalld/firewalld.conf; sudo systemctl restart firewalld; echo "-- flush ruleset con NftablesTableOwner=no"; sudo nft flush ruleset; echo "tabelle: [$(sudo nft list tables)]"; sudo firewall-cmd --state
sudo sed -i 's/^NftablesTableOwner=.*/NftablesTableOwner=yes/' /etc/firewalld/firewalld.conf; sudo systemctl restart firewalld; sudo nft list tables; sudo firewall-cmd --get-active-zones
F
}
maniglia() { d 'la maniglia resta finché la regola vive'; D 'sudo nft -a list chain inet filter forward | grep "dport 22"; sudo nft insert rule inet filter forward counter; sudo nft -a list chain inet filter forward | grep "dport 22"; sudo systemctl reload nftables; sudo nft -a list chain inet filter forward | grep "dport 22"'; }
lan2230() { d 'nmap dalla gestione e da internet: drop'; ssh -p 2230 -o ConnectTimeout=8 remoto@127.0.0.1 true; echo "2230: $?"; }
for p in "$@"; do "$p"; done
