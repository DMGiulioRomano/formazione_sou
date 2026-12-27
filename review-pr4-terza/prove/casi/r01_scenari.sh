# Regressione delle proposte: uno scenario per parte del kit si prepara, il correttore boccia lo stato di partenza, azzera riporta tutto com'era.
zitto $K/prepara.sh azzera; impronta a
for s in "03 4" "05 pulizia" "06 3" "08 4" "09 1" "10 2" "11 1" "11 pulizia"; do set -- $s; zitto $K/prepara.sh $1 $2; $K/verifica.sh $1 $2 </dev/null 2>&1 | grep 'Passate'; done
prepara azzera | tail -5; impronta b; confronta a b; systemctl --failed --plain --no-legend; ls -A /var/lib/lab-linux
