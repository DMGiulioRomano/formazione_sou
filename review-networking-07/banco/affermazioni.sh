#!/usr/bin/env bash
# affermazioni.sh <prova>...: le frasi della lezione e delle note che i riquadri non mettono alla prova. Banco dal passo 5 in poi.
cd "$(dirname "$0")"; . ./amb.sh; t() { printf '\n== %s  [%s]\n' "$*" "$(date +%T)"; }
nsswitch() { t "la riga hosts sulle tre"; A "grep '^hosts' /etc/nsswitch.conf"; D "grep '^hosts' /etc/nsswitch.conf"; R "grep '^hosts' /etc/nsswitch.conf"; }
# passo 4: «Current DNS Server» c'è anche se, cambiato il DNS, nessun altro programma della Arch ha chiesto un nome?
corrente() { local v; for v in 1.1.1.1 192.168.10.1; do D "sudo sed -i 's/dns-server,.*/dns-server,$v/' /etc/dnsmasq.d/lan.conf; sudo systemctl restart dnsmasq"; t "Arch senza timesyncd, il DHCP dà $v"
  A 'systemctl stop systemd-timesyncd; networkctl reconfigure enp0s9; sleep 8; resolvectl status enp0s9 --no-pager; getent hosts example.com; resolvectl status enp0s9 --no-pager | grep Server; systemctl start systemd-timesyncd'; done; }
hosts_arch() { t "Arch: una riga in /etc/hosts la vede anche dig, non con @"; A 'echo "192.0.2.7 prova.filiale.internal" >> /etc/hosts; sleep 1; getent hosts prova.filiale.internal; dig +short prova.filiale.internal; dig @192.168.10.1 prova.filiale.internal | grep status; sed -i "/prova.filiale/d" /etc/hosts; sleep 1; getent hosts prova.filiale.internal; echo "codice $?"'; }
ahosts() { t "getent ahosts con un indirizzo che non c'è, e il PTR"; R 'getent ahosts 192.168.20.77; echo "codice $?"; getent hosts 192.168.20.77; echo "codice $?"'; }
ptr() { t "i due PTR del router e l'ordine degli A"; D 'dnsmasq --version | head -1'; A 'for i in 1 2 3 4; do dig @192.168.10.1 +short net-debian.filiale.internal | tr "\n" " "; done; echo; dig @192.168.10.1 +short -x 192.168.10.1; dig @192.168.10.1 +short -x 192.168.20.1'; }
soa() { t "la risposta «non c'è» di dnsmasq: aa, SOA"; A 'dig @192.168.10.1 stio.filiale.internal; dig @192.168.10.1 net-rocky.filiale.internal AAAA' | grep -E 'status|flags|SOA|AUTH'; }
# VirtualBox 7.1 e dopo ha l'IPv6 nel NAT e, se il Mac ha un DNS IPv6, lo annuncia (RDNSS). QEMU fa lo stesso se nel resolv.conf
# dell'host c'è un nameserver IPv6: la Debian riceve allora due DNS
dns6() { t "la Debian con un DNS IPv6 annunciato dal NAT"; printf 'nameserver 1.0.0.1\nnameserver ::1\n' > "$VBOXSIM_DIR/resolv.conf"
  D 'sudo ifdown enp0s3; sudo ifup enp0s3' > /dev/null 2>&1; sleep 6; D 'cat /etc/resolv.conf; ls /run/dhcpcd/resolv.conf 2>/dev/null || sudo ls /var/run/dhcpcd/resolv.conf; getent hosts sito.filiale.internal; echo "codice $?"'; }
dns6via() { printf 'nameserver 1.0.0.1\n' > "$VBOXSIM_DIR/resolv.conf"; D 'sudo ifdown enp0s3; sudo ifup enp0s3; cat /etc/resolv.conf' 2>/dev/null; }
for c in "$@"; do "$c"; done
