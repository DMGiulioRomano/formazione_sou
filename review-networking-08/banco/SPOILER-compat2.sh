#!/usr/bin/env bash
# compat2.sh: due controlli che mancavano a compat.sh. HTTPS verso la Rocky dalla Debian (#19), IPv6 dalla lan alla Rocky attraverso il router (#15)
cd "$(dirname "$0")"; . ./amb.sh; d() { printf '\n== %s [%s]\n' "$*" "$(date +%T)"; }
d 'si parte dallo Stato finale, senza il guasto'; D 'sudo cp /root/finale.conf /etc/nftables.conf; sudo cp /root/finale.conf /etc/nftables.nuovo; sudo rm -rf /etc/nftables.d; sudo systemctl reload nftables; sudo nft list tables'
d '19. HTTPS dalla Debian e dalla Arch'
R 'mkdir -p /tmp/tls; cd /tmp/tls; openssl req -x509 -newkey rsa:2048 -nodes -keyout k.pem -out c.pem -days 30 -subj /CN=sito.filiale.internal 2>/dev/null; echo ciao > index.html; sudo systemd-run -q --unit=provatls --working-directory=/tmp/tls openssl s_server -accept 443 -cert /tmp/tls/c.pem -key /tmp/tls/k.pem -WWW; sudo firewall-cmd -q --zone=public --add-service=https; sleep 2; ss -tln | grep 443'
D 'sudo sed -i "s/tcp dport 80 counter accept/tcp dport { 80, 443 } counter accept/" /etc/nftables.nuovo; sudo regole prova'
for h in D A; do $h 'printf "GET /index.html HTTP/1.0\r\n\r\n" | timeout 20 openssl s_client -connect sito.filiale.internal:443 -quiet 2>/dev/null | tail -1; ncat -z -v -w 4 sito.filiale.internal 443 2>&1 | grep -c Connected'; done
R 'sudo systemctl stop provatls; sudo rm -rf /tmp/tls; sudo firewall-cmd -q --reload; sudo firewall-cmd --zone=public --list-services'
d '15. ULA a mano sulla Rocky, regole ICMPv6 e la 22 anche in IPv6'
D 'sudo cp /etc/nftables.conf /etc/nftables.nuovo; sudo sed -i "/icmp type echo-request counter accept/{s/.*/&/;h;s/icmp type echo-request/icmpv6 type { echo-request, nd-neighbor-solicit, nd-neighbor-advert, nd-router-solicit }/;H;x}; s/^\(\t\t\)iifname \"enp0s9\" ip daddr 192.168.20.20 tcp dport 22 counter accept/&\n\1iifname \"enp0s9\" ip6 daddr fd5a:1b2c:3d4e:20::20 tcp dport 22 counter accept/" /etc/nftables.nuovo; sudo regole prova
sudo sysctl -qw net.ipv6.conf.all.forwarding=1; sudo ip -6 addr add fd5a:1b2c:3d4e:10::1/64 dev enp0s9 nodad; sudo ip -6 addr add fd5a:1b2c:3d4e:20::1/64 dev enp0s10 nodad'
R 'sudo ip -6 addr add fd5a:1b2c:3d4e:20::20/64 dev enp0s9 nodad; sudo ip -6 route add fd5a:1b2c:3d4e:10::/64 via fd5a:1b2c:3d4e:20::1'
A 'ip -6 addr add fd5a:1b2c:3d4e:10::10/64 dev enp0s9 nodad; ip -6 route add fd5a:1b2c:3d4e:20::/64 via fd5a:1b2c:3d4e:10::1; ping -6 -c 2 -W 3 fd5a:1b2c:3d4e:10::1 | tail -2 | head -1; ping -6 -c 2 -W 3 fd5a:1b2c:3d4e:20::20 | tail -2 | head -1; for p in 22 80 443; do echo "$p: $(ncat -6 -z -v -w 4 fd5a:1b2c:3d4e:20::20 $p 2>&1 | tail -1)"; done'
d 'ritorno'; A 'ip -6 addr flush dev enp0s9 scope global'; R 'sudo ip -6 addr flush dev enp0s9 scope global'; D 'sudo ip -6 addr flush dev enp0s9 scope global; sudo ip -6 addr flush dev enp0s10 scope global; sudo sysctl -qw net.ipv6.conf.all.forwarding=0; sudo systemctl stop ritorno.timer; sudo cp /etc/nftables.conf /etc/nftables.nuovo; sudo systemctl reload nftables'; ./miei-flussi.sh 08 | grep -v '^ok '
