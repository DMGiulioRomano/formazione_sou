# Quale scenario spegne local-fs.target, e chi lo riaccende?
q() { echo "$1: local-fs.target $(systemctl is-active local-fs.target)"; }
q "all'inizio"
for s in "05 pulizia" "06 3"; do $K/prepara.sh $s >/dev/null 2>&1 </dev/null; q "$s, dopo prepara"; sleep 20; q "$s, 20 s dopo"; $K/verifica.sh $s >/dev/null 2>&1; q "$s, dopo verifica"; done
$K/prepara.sh azzera >/dev/null 2>&1; q "dopo azzera"
journalctl -b --no-pager -o short | grep -E "Stopped target Local File|srv-db.mount|/srv/db|Bound to unit" | tail -8
titolo effetti; systemctl is-system-running; systemctl --failed --plain --no-legend; $K/prepara.sh 03 1 >/dev/null 2>&1 </dev/null; echo "03 1 prepara: $?"; q "dopo 03 1"
for u in crond httpd; do systemctl restart $u && echo "$u riparte"; done; $K/prepara.sh azzera >/dev/null 2>&1; echo "azzera: $?"
