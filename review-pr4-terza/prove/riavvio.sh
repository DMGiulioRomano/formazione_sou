#!/bin/bash
# riavvio.sh VM NN P SOLUZIONE [ISTANTANEA]: prepara, soluzione, riavvio, verifica. La parte della soluzione dopo
# la riga «#DOPO» gira dopo il primo riavvio; se c'è, segue un secondo riavvio.
P=$(cd "$(dirname "$0")" && pwd); v=$1 n=$2 p=$3 sol=$P/SPOILER/$4.sh; B=/home/user/banco/vm.sh; L=/home/user/banco/vivi/r_$4_$v.log
r() { cat "$P/aiuti.sh" - | timeout 900 $B ssh "$v" "cat >/tmp/caso.sh; sudo -i bash /tmp/caso.sh" 2>&1; }
giu() { $B ssh "$v" 'sudo systemctl reboot' ; sleep 15; $B wait "$v" 400 && echo "[tornata in rete]" || echo "[non torna in rete]"; }
{ $B mon "$v" "loadvm ${5:-pulita}" >/dev/null; $B wait "$v" 60; $B ssh "$v" "sudo date -s @$(date +%s) >/dev/null; cat /etc/redhat-release"
  echo "zitto \$K/prepara.sh $n $p; verifica $n $p | tail -2" | r; echo "#### $(head -1 "$sol")"
  sed '/^#DOPO/,$d' "$sol" | r; giu
  if grep -q '^#DOPO' "$sol"; then sed '1,/^#DOPO/d' "$sol" | r; giu; fi
  echo "verifica $n $p --dettagli | grep -v '^  ok'; uname -r; systemctl is-system-running; systemctl --failed --plain --no-legend; echo '-- azzera'; prepara azzera | tail -4; systemctl get-default; ls /boot/loader/entries | wc -l" | r
} >"$L" 2>&1; echo "$4 su $v: $(grep -o 'Passate: .*' "$L" | tail -1)"; mv -f "$L" /home/user/rev/review-pr4-terza/log/SPOILER/
