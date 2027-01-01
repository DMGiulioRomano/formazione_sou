#!/usr/bin/env bash
# udp-limite.sh: le prove UDP rifiutate dal router, da sole e insieme ad altre. Il kernel limita gli ICMP di errore verso uno stesso destinatario (net.ipv4.icmp_ratelimit)
cd "$(dirname "$0")"; . ./amb.sh
U='udp(){ o=$( (echo ciao; sleep 2) | ncat -v -u "$1" "$2" 2>&1); echo "$1 $2: ${o##*Ncat: }" | tail -1; }; '
D 'cat /proc/sys/net/ipv4/icmp_ratelimit /proc/sys/net/ipv4/icmp_ratemask'
echo "-- da sole"; A "$U udp 192.168.20.20 5000; sleep 2; udp 192.168.10.1 5000"; R "$U udp 192.168.20.1 67; sleep 2; udp 192.168.10.10 5000"
echo "-- dopo sei rifiuti insieme"; A "$U for p in 1 2 3 4 5 6 7 8; do ncat -z -w 1 192.168.20.20 \$p 2>/dev/null & done; udp 192.168.20.20 5000; wait"
