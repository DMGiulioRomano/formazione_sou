#!/usr/bin/env bash
# esplora3.sh <parte>: passi 4-7 in prova. Ogni parte si lancia da sola.
cd "$(dirname "$0")"; . ./amb.sh; t=$(mktemp -d); trap 'rm -rf $t' EXIT
dico() { printf '\n######## %s  [%s]\n' "$*" "$(date +%T)"; }
AR() { A "su remoto -c '$1'" 2>&1; }
P=fd24:7ae3:b111; DL=fe80::a00:27ff:fe00:1e03
fw() { D 'sudo cp -n /etc/nftables.conf /root/nftables.conf.08
sudo cp /etc/nftables.conf /etc/nftables.nuovo
sudo sed -i "0,/^\t\ticmp type echo-request counter accept/s//&\n\t\ticmpv6 type { nd-neighbor-solicit, nd-neighbor-advert, nd-router-solicit } counter accept\n\t\ticmpv6 type echo-request counter accept/" /etc/nftables.nuovo
sudo nft -c -f /etc/nftables.nuovo && sudo nft -f /etc/nftables.nuovo && sudo cp /etc/nftables.nuovo /etc/nftables.conf; sudo nft list chain inet filter input'; }
ping4() { dico "ping verso il router"; D "sudo timeout 8 tcpdump -n -e -l -i enp0s9 icmp6" > $t/td 2>&1 & sleep 3.5; A "ip -6 neigh flush dev enp0s9"; AR "ping -c 2 $DL%enp0s9"; wait; cat $t/td; A "ip -6 neigh"; }
indirizzi() { D "cat /etc/network/interfaces; printf 'P=$P\n' > ~/prefisso; . ~/prefisso; sudo tee /etc/network/interfaces.d/ipv6 > /dev/null << FINE
iface enp0s9 inet6 static
    address \$P:10::1/64

iface enp0s10 inet6 static
    address \$P:20::1/64
FINE
cat /etc/network/interfaces.d/ipv6; sudo ifdown enp0s9 enp0s10; sudo ifup enp0s9 enp0s10; ip -6 addr show; ip -6 route; systemctl is-active dnsmasq"; }
inoltro() { D "echo 'net.ipv6.conf.all.forwarding = 1' | sudo tee /etc/sysctl.d/91-ipv6.conf; sudo sysctl -p /etc/sysctl.d/91-ipv6.conf; ls /etc/sysctl.d; ip -6 addr show enp0s3; ip -6 route"; }
annunci() { dico "dnsmasq"; D "cat /etc/dnsmasq.d/lan.conf; printf 'enable-ra\ndhcp-range=$P:10::,ra-only\ndhcp-range=$P:20::,ra-only\n' | sudo tee /etc/dnsmasq.d/ipv6.conf; sudo sed -i 's/^no-dhcp-interface=enp0s10/no-dhcpv4-interface=enp0s10/' /etc/dnsmasq.d/lan.conf; dnsmasq --test"
  D "sudo timeout 20 tcpdump -n -e -vv -l -i enp0s9 icmp6" > $t/a 2>&1 & D "sudo timeout 20 tcpdump -n -e -vv -l -i enp0s10 icmp6" > $t/b 2>&1 & sleep 4; D "sudo systemctl restart dnsmasq; systemctl is-active dnsmasq"; wait; cat $t/a; dico enp0s10; cat $t/b; D "sudo journalctl -u dnsmasq -n 25 --no-pager"; }
esito() { A "ip -6 addr; ip -6 route; resolvectl dns; cat /etc/resolv.conf | tail -3"; dico rocky; R "ip -6 addr; ip -6 route; cat /etc/resolv.conf"; }
for p in "$@"; do dico "== $p"; "$p"; done
