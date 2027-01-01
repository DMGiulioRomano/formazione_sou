#!/usr/bin/env bash
# v6.sh: perché la Arch non prende l'indirizzo dagli annunci? Lo stesso allestimento di «compat.sh 15», con la cattura degli annunci
cd "$(dirname "$0")"; . ./amb.sh
R 'sudo firewall-cmd --zone=public --list-services; sudo firewall-cmd --permanent --zone=public --list-services; ls -d /tmp/tls /tmp/db 2>/dev/null'
D 'cat /etc/dnsmasq.conf | grep -vE "^#|^$"; ls /etc/dnsmasq.d; sudo cp /etc/nftables.conf /tmp/prima.conf
sudo sed -i "/icmp type echo-request counter accept/{s/.*/&/;h;s/icmp type echo-request/icmpv6 type { echo-request, nd-neighbor-solicit, nd-neighbor-advert, nd-router-solicit }/;H;x}" /etc/nftables.nuovo
sudo regole prova
sudo sysctl -w net.ipv6.conf.all.forwarding=1
sudo ip -6 addr add fd5a:1b2c:3d4e:10::1/64 dev enp0s9 nodad; sudo ip -6 addr add fd5a:1b2c:3d4e:20::1/64 dev enp0s10 nodad
printf "enable-ra\ndhcp-range=fd5a:1b2c:3d4e:10::,ra-only\ndhcp-range=fd5a:1b2c:3d4e:20::,ra-only\n" | sudo tee /etc/dnsmasq.d/ipv6.conf
sudo systemctl restart dnsmasq; (sudo timeout 25 tcpdump -lni any icmp6 2>/dev/null) & sleep 26; sudo journalctl -u dnsmasq -n 14 --no-pager -o cat'
A 'ip -6 -br addr; ip -6 route; cat /proc/sys/net/ipv6/conf/enp0s9/accept_ra; cat /etc/systemd/network/*; networkctl status enp0s9 --no-pager | tail -12'
R 'ip -6 -br addr; ip -6 route; nmcli -g ipv6.method,ipv6.addr-gen-mode connection show srv'
