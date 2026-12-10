#!/usr/bin/env bash
# C03 — il simulatore comanda la rete in namespace (livello 3)
# SPOILER: alcune prove cambiano la rete di una scheda come il guasto della
# lezione 01. Non leggerle prima di aver fatto la lezione.
set -uo pipefail
B="$(cd "$(dirname "$0")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-c03 VBOXSIM_NETNS=1 VBOXSIM_LINKUP_DELAY=1
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }
V=VBoxManage
$V _sim reset; $V _sim seed
$V hostonlynet add --name=g3 --netmask=255.255.255.0 --lower-ip=192.168.56.1 --upper-ip=192.168.56.9 --enable
$V snapshot lab-arch take b >/dev/null; $V snapshot lab-rocky take b >/dev/null
$V clonevm lab-arch --snapshot=b --options=link --name=ta --register >/dev/null
$V clonevm lab-rocky --snapshot=b --options=link --name=tr --register >/dev/null
for p in "ta 0A" "tr 14"; do set -- $p
  $V modifyvm $1 --nic2 hostonlynet --host-only-net2 g3 --mac-address2 08002700${2}02 --nic3 intnet --intnet3 lanx --mac-address3 08002700${2}03 --cable-connected1 off
done
$V _sim guest ta enp0s9 192.168.10.10/24; $V _sim guest tr enp0s9 192.168.10.20/24
$V _sim guest ta enp0s8 192.168.56.10/24
$V startvm ta --type headless >/dev/null; $V startvm tr --type headless >/dev/null
t "accensione: namespace ta e tr"            'ip netns list | grep -q "^ta" && ip netns list | grep -q "^tr"'
t "nomi enp0s3/8/9, niente enp0s10"          '[[ $(ip -n ta -br link | awk "{print \$1}" | sed "s/@.*//" | sort | tr "\n" " ") == "enp0s3 enp0s8 enp0s9 lo " ]]'
t "MAC di enp0s9 = 08:00:27:00:0a:03"        'ip -n ta -br link show enp0s9 | grep -q "08:00:27:00:0a:03"'
t "cavo NAT staccato: NO-CARRIER"            'ip -n ta link show enp0s3 | grep -q NO-CARRIER'
t "bridge i-lanx e h-g3 con 192.168.56.1"    'ip -br link show i-lanx && ip -br addr show h-g3 | grep -q 192.168.56.1/24'
t "ping lan da ta a tr"                       'ip netns exec ta ping -c1 -W1 192.168.10.20'
t "ping gestione dal container a ta"          'ping -c1 -W1 192.168.56.10'
t "setlinkstate3 off: tr NO-CARRIER, ta no"   '$V controlvm tr setlinkstate3 off && ip -n tr link show enp0s9 | grep -q NO-CARRIER && ! ip -n ta link show enp0s9 | grep -q NO-CARRIER'
$V controlvm tr setlinkstate3 on
t "setlinkstate3 on: torna LOWER_UP"          'ip -n tr link show enp0s9 | grep -q LOWER_UP'
t "nic3 intnet altra: ping fallisce"          '$V controlvm tr nic3 intnet altra && sleep 1.5 && ip -br link show i-altra && ! ip netns exec ta ping -c1 -W1 192.168.10.20'
t "nic3 intnet lanx: ping torna"              '$V controlvm tr nic3 intnet lanx && sleep 1.5 && ip netns exec ta ping -c2 -W1 192.168.10.20'
t "poweroff: namespace e veth tolti"          '$V controlvm tr poweroff 2>/dev/null; ! ip netns list | grep -q "^tr" && ! ip link show s$(( $(VBoxManage _sim dump | python3 -c "import json,sys;print([v[\"idx\"] for v in json.load(sys.stdin)[\"vms\"].values() if v[\"name\"]==\"tr\"][0])") ))n3'
$V snapshot tr take prima >/dev/null; $V modifyvm tr --intnet3 altra; $V snapshot tr restore prima >/dev/null
t "restore: la scheda torna su lanx"          '$V startvm tr --type headless && ip netns exec ta ping -c1 -W2 192.168.10.20'
$V controlvm ta poweroff 2>/dev/null; $V controlvm tr poweroff 2>/dev/null
echo "ok=$ok fail=$ko"; [[ $ko == 0 ]]
