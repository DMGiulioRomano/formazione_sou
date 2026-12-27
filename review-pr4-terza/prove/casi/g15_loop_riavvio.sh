# dischi finti (loop) e macchina riavviata: i loop non ci sono più. Il kit li ricollega?
$K/prepara.sh dischi --rifai --loop </dev/null 2>&1 | tail -4; zitto $K/prepara.sh 01 1
for c in "stato" "01 1" "verifica" "azzera"; do titolo "loop staccati come dopo un riavvio, poi: $c"; prepara azzera >/dev/null 2>&1; losetup -D; udevadm settle; echo "loop: $(losetup -a | wc -l)"
 case $c in verifica) $K/verifica.sh 01 1 </dev/null 2>&1 | tail -4;; *) $K/prepara.sh $c </dev/null 2>&1 | tail -5; echo "[uscita ${PIPESTATUS[0]}]";; esac; echo "loop: $(losetup -a | wc -l)"; done
