#!/usr/bin/env bash
#
# ./ip-calc.sh INDIRIZZO/PREFISSO 

INDIRIZZO=${1%/*}
PREFISSO=${1#*/}

#divisione=$(( PREFISSO / 8 ))
#resto=$(( PREFISSO % 8 ))
#echo divisione $divisione
#echo resto $resto

mask=""
for (( i=0; i < 32; i++ )); do
    if (( i > PREFISSO )); then
        bit=0
    else
        bit=1
    fi 
    if [[ $i -eq 0 ]]; then
        continue
    elif ! (( i % 8 )); then 
        bit+=.
    fi
    mask+="$bit"
done

IFS="." read -r st nd rd th <<< "$INDIRIZZO"
IFS="." read -r stm ndm rdm thm <<< "$mask"

rete=$(( st & 2#$stm )).$(( nd & 2#$ndm )).$(( rd & 2#$rdm )).$(( th & 2#$thm ))
wildcard=$(( 255 - 2#$stm )).$(( 255 - 2#$ndm )).$(( 255 - 2#$rdm )).$(( 255 - 2#$thm ))
mask=$(( 2#$stm )).$(( 2#$ndm )).$(( 2#$rdm )).$(( 2#$thm ))

IFS="." read -r stm ndm rdm thm <<< "$wildcard"
IFS="." read -r st nd rd th <<< "$rete"

brod=$(( st + stm )).$(( nd + ndm )).$(( rd + rdm )).$(( th + thm ))
host=$(( 2**(32-PREFISSO)-2 ))

echo indirizzo: "$INDIRIZZO"
echo rete: "$rete"
echo broadcast: "$brod"
echo maschera: "$mask"
echo host: "$host"

