#!/usr/bin/env bash
# Dal nulla alla fine della lezione 05, con i comandi di 00-percorso.md e delle lezioni 01-05.
# Differenze dal testo: i passi delle lezioni 01-03 si fanno in un solo avvio, quindi le istantanee
# sono `pronto`, `inizio-04` e `inizio-05`; della 05 si saltano i passi che non cambiano niente
# (3, 4 e le osservazioni del 5) e il guasto, che si ripara tornando allo stesso punto.
cd "$(dirname "$0")"; . ./amb.sh; set -e
VBoxManage _sim reset; VBoxManage _sim seed
k rete-crea; k rete-avvia
porta() { local i; for i in $(seq 90); do ssh -o ConnectTimeout=12 -o BatchMode=yes -p $1 remoto@127.0.0.1 true 2>/dev/null && return; sleep 1; done; echo "porta $1 muta"; return 1; }
porta 2210 & porta 2220 & porta 2230 & wait
N="ssh -p"
$N 2210 root@127.0.0.1 'hostnamectl hostname net-arch
pacman -Syu --needed --noconfirm tcpdump traceroute bind nmap nftables 2>&1 | tail -3
printf "[Match]\nName=enp0s8\n\n[Network]\nAddress=192.168.56.10/24\n" > /etc/systemd/network/10-gestione.network
networkctl reload; ip -br addr show enp0s8; uname -r; systemctl --version | head -1
printf "[Match]\nName=enp0s9\n\n[Network]\nAddress=192.168.10.10/24\nGateway=192.168.10.1\n" > /etc/systemd/network/10-lan.network' > ../log/prep-arch.log 2>&1 &
$N 2220 remoto@127.0.0.1 "$P"'sudo hostnamectl hostname net-rocky
sudo dnf install -y tcpdump traceroute bind-utils nmap-ncat nftables 2>&1 | tail -2
sudo nmcli connection delete labnet
sudo nmcli connection add type ethernet ifname enp0s8 con-name gestione ipv4.method manual ipv4.addresses 192.168.56.20/24 connection.autoconnect-priority 10
sudo nmcli connection up gestione; ip -br addr show enp0s8
sudo nmcli connection add type ethernet ifname enp0s9 con-name lan ipv4.method manual ipv4.addresses 192.168.10.20/24 connection.autoconnect-priority 10
sudo nmcli connection modify lan connection.id srv ipv4.addresses 192.168.20.20/24
sudo nmcli connection modify srv ipv4.gateway 192.168.20.1' > ../log/prep-rocky.log 2>&1 &
$N 2230 remoto@127.0.0.1 "$P"'sudo sh -c "hostnamectl hostname net-debian; sed -i \"s/deb-base/net-debian/g\" /etc/hosts"
sudo apt-get update 2>&1 | tail -2; sudo apt-get install -y tcpdump traceroute bind9-dnsutils ncat nftables conntrack 2>&1 | tail -3
printf "\nauto enp0s8\niface enp0s8 inet static\n    address 192.168.56.30/24\n" | sudo tee -a /etc/network/interfaces
sudo ifup enp0s8; ip -br addr show enp0s8
printf "\nauto enp0s9\niface enp0s9 inet static\n    address 192.168.10.1/24\n\nauto enp0s10\niface enp0s10 inet static\n    address 192.168.20.1/24\n" | sudo tee -a /etc/network/interfaces
echo "net.ipv4.ip_forward = 1" | sudo tee /etc/sysctl.d/90-router.conf' > ../log/prep-debian.log 2>&1 &
wait; tail -n 4 ../log/prep-{arch,rocky,debian}.log
k rete-spegni; spente net-debian net-arch net-rocky; k rete-pronto
VBoxManage modifyvm net-rocky --intnet3 srv; NOME=inizio-04 k rete-istantanea
k rete-avvia; aspetta 10 20 30
D 'sudo nft add table ip nat
sudo nft add chain ip nat postrouting "{ type nat hook postrouting priority srcnat; }"
sudo nft add rule ip nat postrouting oifname "enp0s3" masquerade
sudo nft list table ip nat | sudo tee -a /etc/nftables.conf
sudo nft -c -f /etc/nftables.conf; echo "codice $?"; sudo systemctl enable --now nftables' 2>&1
A 'ping -c 2 1.1.1.1; ip -br addr; ip route'; R 'ping -c 2 1.1.1.1; ip -br addr; ip route'
k rete-spegni; spente net-debian net-arch net-rocky; k rete-stato | grep -E 'net-|scheda'
# Lezione 05: la quarta VM, il server DHCP, l'identità nuova del clone, la prenotazione, il riavvio
set +e; ./lez05.sh prep inizio p1 p2arch accendi2 p6 p7 riavvio stato fine
