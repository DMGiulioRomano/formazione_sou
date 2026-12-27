#!/bin/bash
# impronta.sh CARTELLA: tutto ciò che il kit potrebbe cambiare, in file da confrontare con diff -r.
# I dischi dedicati si guardano con i settori scritti (/sys/block/*/stat) e con le firme.
export LC_ALL=C; o=$1; rm -rf "$o"; mkdir -p "$o"; sync; udevadm settle
{ find / -xdev \( -path /proc -o -path /sys -o -path /tmp -o -path /var/tmp -o -path /var/log -o -path /var/cache -o -path /root/imp -o -path /home/pino -o -path /var/lib/systemd/catalog -o -path /var/lib/rsyslog -o -path /var/lib/sss -o -path /var/lib/NetworkManager -o -path /var/lib/chrony -o -path /var/lib/setroubleshoot \) -prune -o -printf '%p %y %m %u %g %s %T@ %l\n' | sort >"$o/file-sistema"; } &
{ find /run \( -path /run/user -o -path /run/udev -o -path '/run/systemd/*' -o -path /run/log \) -prune -o -printf '%p %y %m %u %g\n' 2>/dev/null | sort >"$o/file-run"; }
{ find /home/pino -name .ssh -prune -o -path '*/kit/prima-*' -prune -o -printf '%p %y %m %u %g %s\n' | sort >"$o/file-home"; }
find /etc /boot/loader /boot/grub2 /var/lib/lab-linux -type f ! -name '*.img' -print0 2>/dev/null | sort -z | xargs -0 sha256sum >"$o/sha" 2>/dev/null
for d in sda sdb sdc sdd; do echo "$d $(awk '{print "scritti="$7, "scarti="$14}' /sys/block/$d/stat)"; done >"$o/settori"
lsblk -bnro NAME,SIZE,TYPE,FSTYPE,UUID,PARTUUID,MOUNTPOINTS >"$o/lsblk"; losetup -l >"$o/losetup"; dmsetup table >"$o/dm" 2>&1
findmnt -rno TARGET,SOURCE,FSTYPE,OPTIONS | grep -v '^/run/user\|^/proc\|^/sys' | sort >"$o/mount"; cat /proc/swaps >"$o/swap"
systemctl list-units --all --plain --no-legend --type=service,mount,swap,timer,automount,target,socket | awk '{print $1,$2,$3,$4}' | grep -v 'user@\|user-runtime\|session' | sort >"$o/unita"
systemctl list-unit-files --no-legend | awk '{print $1,$2}' | sort >"$o/unita-file"; systemctl get-default >"$o/target"
getent passwd >"$o/passwd"; getent group >"$o/gruppi"; sysctl vm.swappiness >"$o/sysctl"; getenforce >"$o/selinux"
semanage export >"$o/semanage" 2>&1; { firewall-cmd --list-all-zones; firewall-cmd --permanent --list-all-zones; } >"$o/firewall" 2>&1
grub2-editenv list >"$o/grubenv"; grubby --info=ALL >"$o/grubby" 2>&1; pvs -a --devicesfile '' -o pv_name,vg_name,pv_uuid >"$o/pvs" 2>/dev/null; cat /etc/lvm/devices/system.devices >"$o/devices" 2>&1
wait
