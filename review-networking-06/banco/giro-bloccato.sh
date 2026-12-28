#!/usr/bin/env bash
# giro-bloccato.sh <giro>: a guasto riparato, i riquadri di «Tornare» due volte, poi la lezione senza spegnere,
# con le domande a 1.1.1.1 bloccate e il DNS del NAT al suo posto, come dice «Prima di cominciare»
cd "$(dirname "$0")"; . ./amb.sh; G=$1
internet_dns spento
for i in 1 2; do LOG=../log/$G ./lez06.sh rifare > ../log/$G/rifare$i.log 2>&1; echo "rifare $i: codice $?"; done
R 'cat /etc/resolv.conf; { echo "nameserver fd17:625c:f037:2::3"; cat /etc/resolv.conf; } | sudo tee /etc/resolv.conf.prova > /dev/null; sudo cp /etc/resolv.conf /etc/resolv.conf.mio; sudo cp /etc/resolv.conf.prova /etc/resolv.conf; echo "-- con un DNS IPv6 per primo, come può lasciarlo il NAT di VirtualBox"; dig sito.filiale.internal | grep -v "^$"; echo "codice $?"; sudo cp /etc/resolv.conf.mio /etc/resolv.conf; sudo rm /etc/resolv.conf.mio /etc/resolv.conf.prova' > ../log/$G/rocky-dns6.log 2>&1
ALTRO_DNS=10.0.2.3 ./giro-review.sh "$G" prova p1 p2 p3 p4 p5 nomi p6 p7 riavvio p8 stato
internet_dns acceso
