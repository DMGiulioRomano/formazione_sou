#!/usr/bin/env bash
# giro-bloccato2.sh <giro>: riprende giro-bloccato.sh dopo «Di fretta»: prima «Con metodo», 1-6, poi i passi dal 6 in poi un'altra volta
cd "$(dirname "$0")"; . ./amb.sh; G=$1; L=$KIT/studio/lezioni/networking/06-dns.md
b() { ./blocchi.py "$L" "$(./blocchi.py "$L" | awk -F' [|] ' -v t="$1" 'index($2,"7.")==1 && index($3,t)==1 {print $1+0; exit}')"; }
internet_dns spento
{ R "$(b '1. ')"; D "$(b '2. ')"; sleep 5; D "$(b '4. ')"; sleep 6; R "$(b '5. ')"; D "$(b '6. ')"; } > ../log/$G/con-metodo.log 2>&1
ALTRO_DNS=10.0.2.3 ./giro-review.sh "$G" p6 p7 nomi riavvio p8 stato
internet_dns acceso
