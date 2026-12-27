#!/bin/bash
# lez11.sh VM PORTA_LOG: la lezione 11 come uno studente: prepara, riavvio, kernel rotto, menu di GRUB, emergency, riparazione, riavvio finale.
P=$(cd "$(dirname "$0")/.." && pwd); v=$1; B=/home/user/banco/vm.sh; L=/home/user/banco/vivi/lez11${PROP:+_prop}_$v.log
r() { cat "$P/aiuti.sh" - | timeout 1500 $B ssh "$v" "cat >/tmp/caso.sh; sudo -i bash /tmp/caso.sh" 2>&1; }
# Il menu di GRUB sta sullo schermo (gfxterm), non sulla seriale: Esc più volte, come dice la lezione, poi giù e Invio.
menu() { local i; for i in $(seq 40); do T=0.3 $B mon "$v" "sendkey esc" >/dev/null; sleep 0.5; done; $B mon "$v" "screendump /home/user/banco/run/menu_$v.ppm" >/dev/null
  $B mon "$v" "sendkey down" >/dev/null; sleep 1; $B mon "$v" "screendump /home/user/banco/run/menu2_$v.ppm" >/dev/null; $B mon "$v" "sendkey ret" >/dev/null; }
con() { python3 "$P/console.py" "$v" "$@"; }
{ $B mon "$v" "loadvm pulita" >/dev/null; $B wait "$v" 60; $B ssh "$v" "sudo date -s @$(date +%s) >/dev/null; cat /etc/redhat-release; sudo passwd -S root"
  [ -z "${PROP:-}" ] || tar -C "$PROP/lab/linux" -cf - prepara.sh verifica.sh lib | $B ssh "$v" 'tar -C formazione_sou/lab/linux -xf -'
  echo 'zitto $K/prepara.sh 11 1; uname -r; cat /etc/fstab; verifica 11 1 | tail -25; sync' | r
  echo "#### riavvio di stanotte"; $B ssh "$v" 'sudo systemctl reboot'
  con 'aspetta:Kernel panic|not syncing|VFS: Unable|end Kernel panic:400' || true
  echo "#### Macchina -> Reset, e scelta dal menu"; $B mon "$v" system_reset >/dev/null
  menu
  con 'aspetta:Give root password|Press Enter for maintenance|login\::500' 'dormi:2' 'invia:radice\r' 'dormi:6' 'invia:uname -r; systemctl --failed --no-pager; journalctl -xb --no-pager | grep -E "Timed out|Dependency failed" | head\r' 'dormi:25' \
    'invia:sed -i "/^LABEL=LOGS/s/LOGS/LOG/; /none  swap/d" /etc/fstab; systemctl daemon-reload; findmnt --verify; systemctl default\r' 'aspetta:login\::500'
  tail -c 6000 /home/user/banco/run/$v.log | tr -d '\r' | sed 's/\x1b\[[0-9;?]*[A-Za-z]//g' | tail -60
  $B wait "$v" 300; sed '/^#DOPO/,$d' "$P/SPOILER/11_1_g_studente.sh" | r
  echo "#### riavvio finale"; $B ssh "$v" 'sudo systemctl reboot'; sleep 20; $B wait "$v" 500 && echo "[tornata in rete da sola]"
  echo 'verifica 11 1 --dettagli; for v in prima-711a424 prima-9b0cc8c; do echo "== correttore $v"; /home/pino/kit/$v/verifica.sh 11 1 --dettagli </dev/null 2>&1 | grep -A2 "^  NO\|Passate"; done; systemctl is-system-running; journalctl --list-boots; systemd-analyze | head -3; prepara azzera | tail -5; ls /boot/loader/entries /boot/vmlinuz*; systemctl --failed --plain --no-legend; cat /etc/fstab' | r
} >"$L" 2>&1; echo "lez11 su $v: $(grep -o 'Passate: .*' "$L" | tail -1)"; mv -f "$L" /home/user/rev/review-pr4-terza/log/SPOILER/
