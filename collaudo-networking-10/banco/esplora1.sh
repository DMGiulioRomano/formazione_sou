#!/usr/bin/env bash
# esplora1.sh: che cosa c'è di IPv6 sulle tre VM alla fine della lezione 08, prima di toccare qualcosa
cd "$(dirname "$0")"; . ./amb.sh
t=$(mktemp -d)
C='ip -6 addr; echo "-- br"; ip -6 -br addr; echo "-- route"; ip -6 route; echo "-- neigh"; ip -6 neigh; echo "-- gen"; ip -d link show | grep -o "^[0-9]*: [^:]*\|addrgenmode [a-z_0-9]*"; echo "-- sysctl"; for i in all default enp0s3 enp0s8 enp0s9 enp0s10; do [ -d /proc/sys/net/ipv6/conf/$i ] && echo "$i accept_ra=$(cat /proc/sys/net/ipv6/conf/$i/accept_ra) fwd=$(cat /proc/sys/net/ipv6/conf/$i/forwarding) tempaddr=$(cat /proc/sys/net/ipv6/conf/$i/use_tempaddr) gen=$(cat /proc/sys/net/ipv6/conf/$i/addr_gen_mode) autoconf=$(cat /proc/sys/net/ipv6/conf/$i/autoconf)"; done; echo "-- ss"; ss -6 -tuln; command -v python3 rdisc6 ndisc6 tcpdump; ping -V; tcpdump --version 2>&1 | head -3'
A "$C" > $t/a 2>&1 & D "$C; cat /etc/network/interfaces; ls /etc/network/interfaces.d; ps ax | grep [d]hcpcd; sudo nft list chain inet filter input | tail -4; cat /etc/dhcpcd.conf | grep -v '^#' | grep ." > $t/d 2>&1 & R "$C; nmcli -f ipv6 connection show srv | head -20; nmcli -f ipv6.method,ipv6.addr-gen-mode connection show gestione; rpm -qa | grep -i ndisc" > $t/r 2>&1 & wait
for m in a d r; do echo "################ $m"; cat $t/$m; done; rm -r $t
