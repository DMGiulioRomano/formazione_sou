# La sequenza di r01 in cui local-fs.target si è spento, tre giri: quando succede, e per mano di chi?
for g in 1 2 3; do for s in "03 4" "05 pulizia" "06 3" "08 4"; do $K/prepara.sh $s >/dev/null 2>&1 </dev/null; a=$?; p=$(systemctl is-active local-fs.target); $K/verifica.sh $s >/dev/null 2>&1; v=$(systemctl is-active local-fs.target)
 echo "$(date +%T) giro $g, $s: prepara $a, local-fs dopo prepara $p, dopo verifica $v"
 if [ $v != active ]; then t=$(systemctl show -p InactiveEnterTimestamp --value local-fs.target); echo "  spento alle $t"; journalctl -b --no-pager -o short-precise --since "$(date -d "$t - 6 seconds" '+%F %T')" --until "$(date -d "$t + 2 seconds" '+%F %T')" | cut -c1-170 | tail -25; systemctl start local-fs.target; fi; done; done
$K/prepara.sh azzera >/dev/null 2>&1; echo "azzera $?: $(systemctl is-active local-fs.target)"
