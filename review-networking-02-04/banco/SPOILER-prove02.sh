#!/usr/bin/env bash
# SPOILER. SPOILER-ripara02.sh prima con gli script della PR, poi con quelli corretti, uno dopo l'altro
cd "$(dirname "$0")"; . ./amb.sh
pulisci(){ R 'for u in $(nmcli -t -f UUID,NAME connection show | grep -E ":(lan|server-lan)$" | cut -d: -f1); do sudo nmcli connection delete $u >/dev/null; done; sudo nmcli connection add type ethernet con-name lan ifname enp0s9 ipv4.method manual ipv4.addresses 192.168.10.20/24 >/dev/null; sudo nmcli connection up lan >/dev/null; nmcli -t -f NAME,DEVICE connection show | grep enp0s9' 2>&1; }
pulisci; KIT=/home/user/lez ./SPOILER-ripara02.sh > ../log/SPOILER-guasto02-riparazioni.log 2>&1
pulisci; KIT=/home/user/corr ./SPOILER-ripara02.sh > ../log/SPOILER-corretti-02.log 2>&1
pulisci; echo FINE
