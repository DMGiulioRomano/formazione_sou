#!/usr/bin/env bash
# primo-minuto.sh: dopo un riavvio della Rocky (banco intero), chi risponde prima al Mac, SSH o il sito? E che cosa si legge finché il sito non è pronto?
cd "$(dirname "$0")"; . ./amb.sh; H=192.168.56.20
R 'sudo systemctl reboot' 2>/dev/null; sleep 8; t0=$(date +%s%N); prima=
for i in $(seq 600); do s="SSH: $(ncat -w 1 $H 22 < /dev/null 2>&1 | grep -aoE 'refused|No route|TIMEOUT|SSH-2.0' | head -1)  sito: curl $(curl -s -m 1 http://$H/ > /dev/null; echo $?)"
  [ "$s" = "$prima" ] || echo "$(( ($(date +%s%N)-t0)/100000000 )) decimi  $s"; prima=$s; case $s in *SSH-2.0*'curl 0') break;; esac; sleep 0.2; done
sleep 5; R 'systemctl show -p ActiveEnterTimestampMonotonic sshd sito firewalld NetworkManager-wait-online | grep .'
