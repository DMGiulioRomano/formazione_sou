#!/usr/bin/env bash
# passo3: il passo 3 a mano di chi carica le regole quando il timer da 60 secondi è già scattato. Parte dal router com'è, ci torna con un riavvio
# passo9: il passo 9 lasciato a metà (ritorno fermato, niente su disco), poi si lancia il guasto
cd "$(dirname "$0")"; . ./amb.sh; L=${L:-$KIT/studio/lezioni/networking/08-firewall.md}; export L
d() { printf '\n== %s [%s]\n' "$*" "$(date +%T)"; }
entra() { ssh -o ConnectTimeout=5 remoto@192.168.56.30 true 2>&1; echo "ssh dal Mac: codice $?"; }
passo3() { d 'passo 3: fra «arma» e «carica» passano 70 secondi'
  D "sudo cp /etc/nftables.conf /root/salva.conf; sudo sed -i 's/policy drop;//' /etc/nftables.conf; sudo sed 's/hook input priority filter;/& policy drop;/' /etc/nftables.conf | sed '/chain input/,/^\t}/{/accept/d}' | sudo tee /etc/nftables.nuovo > /dev/null; sudo nft -c -f /etc/nftables.nuovo; echo \"codice \$?\"
sudo systemd-run --unit=ritorno --on-active=60 --timer-property=AccuracySec=1s /usr/sbin/nft -f /etc/nftables.conf; sleep 70; systemctl list-timers --no-pager ritorno.timer"
  timeout 25 $S remoto@192.168.56.30 "${P}sudo nft -f /etc/nftables.nuovo"; entra; sleep 90; echo 'dopo altri 90 secondi'; entra
  d 'si rientra con un riavvio'; VBoxManage controlvm net-debian poweroff > /dev/null; sleep 3; QUALI=net-debian k rete-avvia > /dev/null; aspetta 30; entra; D 'sudo cp /root/salva.conf /etc/nftables.conf; sudo cp /root/salva.conf /etc/nftables.nuovo; sudo rm /root/salva.conf; sudo systemctl reload nftables'; }
passo9() { d 'passo 9 a metà: zone giuste in funzione, non su disco'
  R 'sudo firewall-cmd -q --permanent --zone=public --change-interface=enp0s8; sudo firewall-cmd -q --permanent --zone=public --add-service=cockpit --add-service=dhcpv6-client; sudo firewall-cmd -q --reload
sudo firewall-cmd -q --zone=gestione --change-interface=enp0s8; sudo firewall-cmd -q --zone=public --remove-service=cockpit; sudo firewall-cmd -q --zone=public --remove-service=dhcpv6-client; sudo firewall-cmd --get-active-zones'
  ./guasto.exp 08 remoto 2>&1 | tr -d '\r' | grep 08:; ./guasto.exp 08 remoto 2>&1 | tr -d '\r' | tail -2
  d 'che cosa resterebbe dopo un riavvio'; R 'sudo firewall-cmd -q --reload; sudo firewall-cmd --get-active-zones; sudo firewall-cmd --zone=public --list-services'
  R 'sudo firewall-cmd -q --permanent --zone=public --remove-service=cockpit --remove-service=dhcpv6-client; sudo firewall-cmd -q --permanent --zone=gestione --change-interface=enp0s8; sudo firewall-cmd -q --reload; sudo firewall-cmd --get-active-zones'; }
# regola_dopo: a guasto riparato lo studente aggiunge una regola sua (la 443 della lezione 13) e la salva. Poi rilancia il guasto
regola_dopo() { d 'rilancio dopo avere aggiunto una regola'; D 'sudo sed -i "/quarantena/d; s/tcp dport 80 counter accept/tcp dport { 80, 443 } counter accept/" /etc/nftables.conf; sudo cp /etc/nftables.conf /etc/nftables.nuovo; sudo systemctl reload nftables; grep -c 443 /etc/nftables.conf'
  ./guasto.exp 08 remoto 2>&1 | tr -d '\r' | tail -2; D 'grep -c 443 /etc/nftables.conf'; }
for p in "$@"; do "$p"; done
