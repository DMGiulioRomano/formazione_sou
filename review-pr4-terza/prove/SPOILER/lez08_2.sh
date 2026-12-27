#!/bin/bash
# lez08_2.sh VM: 08 2 come uno studente: menu di GRUB con Esc, «e», systemd.unit=rescue.target sulla riga linux, Ctrl-X,
# controllo del disco dalla console, avvio normale. Lascia le schermate in log/.
P=$(cd "$(dirname "$0")/.." && pwd); v=$1; B=/home/user/banco/vm.sh; R=/home/user/banco/run; L=/home/user/banco/vivi/lez08_2_$v.log
exec 8>$R/$v.lock; flock 8
r() { cat "$P/aiuti.sh" - | timeout 900 $B ssh "$v" "cat >/tmp/caso.sh; sudo -i bash /tmp/caso.sh" 2>&1; }
k() { local x; for x; do T=0.2 $B mon "$v" "sendkey $x" >/dev/null; sleep 0.25; done; }
scrivi() { local i c; for ((i = 0; i < ${#1}; i++)); do c=${1:i:1}; case $c in ' ') c=spc ;; =) c=equal ;; .) c=dot ;; esac; k $c; done; }
foto() { $B mon "$v" "screendump $R/$1_$v.ppm" >/dev/null; sleep 1; }
con() { python3 "$P/console.py" "$v" "$@"; }
{ $B mon "$v" "loadvm pulita" >/dev/null; $B wait "$v" 60; $B ssh "$v" "sudo date -s @$(date +%s) >/dev/null; cat /etc/redhat-release"
  echo 'zitto $K/prepara.sh 08 2; verifica 08 2 | tail -2; sync' | r
  $B ssh "$v" 'sudo systemctl reboot'; con 'aspetta:Restarting system|reboot:.*machine restart:300'
  for i in $(seq 70); do k esc; done; foto grub1; k e; sleep 2; foto grub2; k down down down ctrl-e; scrivi ' systemd.unit=rescue.target'; sleep 1; foto grub3; k ctrl-x
  con 'aspetta:Give root password|Press Enter for maintenance|login\::500' 'dormi:2' 'invia:radice\r' 'dormi:8' \
    'invia:cat /proc/cmdline; systemctl is-active rescue.target; umount /srv/dati; e2fsck -f -y $(blkid -L DATI); echo finito-$?\r' 'aspetta:finito-[0-9]:200' 'invia:systemctl reboot\r'
  tail -c 5000 $R/$v.log | tr -d '\r' | sed 's/\x1b\[[0-9;?]*[A-Za-z]//g' | grep -a -A25 'Give root'
  sleep 20; $B wait "$v" 500 && echo "[tornata in rete]"
  echo 'verifica 08 2 --dettagli; prepara azzera | tail -4; cat /etc/fstab; ls /etc/systemd/journald.conf.d 2>&1' | r
} >"$L" 2>&1; echo "08_2 su $v: $(grep -a -o 'Passate: .*' "$L" | tail -1)"; mv -f "$L" "$P/../log/SPOILER/"
