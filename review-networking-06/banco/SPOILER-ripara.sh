#!/usr/bin/env bash
# toglie il guasto con la riparazione giusta 1
cd "$(dirname "$0")"; . ./amb.sh; R 'sudo rm -f /etc/NetworkManager/conf.d/90-dns.conf; sudo systemctl reload NetworkManager; sudo nmcli connection up srv >/dev/null; cat /etc/resolv.conf; curl -sS -m 5 http://sito.filiale.internal/; echo "codice $?"'
