#!/usr/bin/env bash
# toglie il guasto 07 con la riparazione giusta più semplice
cd "$(dirname "$0")"; . ./amb.sh; R 'sudo systemctl disable --now sito-prova; sudo rm -f /etc/systemd/system/sito-prova.service; sudo systemctl daemon-reload; sudo systemctl start sito; sleep 5; curl -sS -m 5 http://192.168.20.20/; echo "codice $?"'
