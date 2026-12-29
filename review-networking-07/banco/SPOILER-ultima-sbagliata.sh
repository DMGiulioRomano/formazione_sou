#!/usr/bin/env bash
# SPOILER. Dopo l'ultima riparazione sbagliata (Restart=always su sito) lo script della PR si rilancia senza rimettere a posto niente; poi la riparazione giusta.
cd "$(dirname "$0")"; . ./amb.sh; ./SPOILER-banco07.sh lancia
R "sudo sed -i '/^DynamicUser/a Restart=always\nRestartSec=5' /etc/systemd/system/sito.service; sudo systemctl daemon-reload; sudo systemctl stop sito-prova; sudo systemctl start sito; sleep 6; systemctl is-active sito"
./SPOILER-banco07.sh lancia r1; R 'cat /etc/systemd/system/sito.service'
