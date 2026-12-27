#!/bin/bash
# boot_riavvio.sh VM: reperto 1 fino in fondo. Dopo che azzera ha tolto la riga di /boot, la macchina riparte: /boot è montata?
P=$(cd "$(dirname "$0")" && pwd); v=$1; B=/home/user/banco/vm.sh; L=/home/user/banco/vivi/c03_boot_riavvio.log
r() { cat "$P/aiuti.sh" - | timeout 900 $B ssh "$v" "cat >/tmp/caso.sh; sudo -i bash /tmp/caso.sh" 2>&1; }
{ $B mon "$v" "loadvm pulita" >/dev/null; $B wait "$v" 60; $B ssh "$v" "sudo date -s @$(date +%s) >/dev/null; cat /etc/redhat-release"
  r <<'R'
sed -i '\| /boot |s/defaults/defaults,nodev/' /etc/fstab; grep ' /boot ' /etc/fstab; findmnt -no SOURCE,TARGET /boot
dd if=$(findmnt -no SOURCE /boot) of=$(d1) bs=4M conv=fsync 2>&1 | tail -1
prepara azzera; echo "righe di /boot in fstab: $(grep -c ' /boot ' /etc/fstab)"; ls /boot | wc -l; sync
R
  $B ssh "$v" 'sudo systemctl reboot'; sleep 20; $B wait "$v" 500 && echo "[tornata in rete]" || echo "[non torna in rete]"
  r <<'R'
echo "/boot montata da: $(findmnt -no SOURCE,OPTIONS /boot || echo niente)"; systemctl list-units --all --plain --no-legend 'boot*'; mount | grep boot; echo "file in /boot: $(ls -A /boot | wc -l)"; ls -A /boot
systemctl is-system-running; systemctl --failed --plain --no-legend; lsblk -o NAME,PARTTYPENAME,UUID,MOUNTPOINTS
grubby --default-kernel; echo "grubby: $?"
R
} >"$L" 2>&1; echo "c03_boot_riavvio su $v: uscita $?"; mv -f "$L" "$P/../log/"
