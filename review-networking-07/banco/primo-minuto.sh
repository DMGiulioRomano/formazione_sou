#!/usr/bin/env bash
# primo-minuto.sh: dopo un riavvio della Rocky (mini-banco), chi risponde prima, SSH o il sito? E che cosa si legge da fuori prima che il sito sia pronto?
cd "$(dirname "$0")"; . ./SPOILER-m.sh; ./SPOILER-casi07.sh buono > /dev/null 2>&1
n() { ip netns exec $N ncat -w 2 192.168.20.20 $1 < /dev/null 2>&1 | grep -aoE 'refused|No route|TIMEOUT|SSH-2.0' | head -1; }
T 'systemctl reboot' 2>/dev/null; sleep 6; t0=$(date +%s); prima=
for i in $(seq 400); do s="22: $(n 22)  80: $(ip netns exec $N curl -s -m 2 http://192.168.20.20/ > /dev/null; echo "curl $?") $(n 80)"; [ "$s" = "$prima" ] || echo "$(($(date +%s)-t0)) s  $s"; prima=$s; case $s in *SSH*'curl 0'*) break;; esac; sleep 0.5; done
