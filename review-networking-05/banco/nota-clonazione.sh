#!/usr/bin/env bash
# nota-clonazione.sh: le affermazioni di clonazione-vm-cloud-init.md su Debian 13 e Rocky, provate sulle VM.
# Lavora su una copia di /etc/machine-id e di /var/lib/dbus in uno spazio dei nomi di mount: la VM resta com'era.
cd "$(dirname "$0")"; . ./amb.sh
D 'ls -l /etc/machine-id /var/lib/dbus/machine-id; cat /etc/machine-id /var/lib/dbus/machine-id; dpkg -S /usr/bin/dbus-uuidgen; systemctl list-unit-files "sshd-keygen*" --no-pager --no-legend
sudo unshare -m sh -c "mkdir -p /tmp/e /tmp/b; cp -a /etc /tmp/e/; cp -a /var/lib/dbus /tmp/b/; mount --bind /tmp/e/etc /etc; mount --bind /tmp/b/dbus /var/lib/dbus
echo \"-- tolto solo /etc/machine-id\"; rm /etc/machine-id; systemd-machine-id-setup; cat /etc/machine-id
echo \"-- tolti tutti e due\"; rm /etc/machine-id /var/lib/dbus/machine-id; systemd-machine-id-setup; cat /etc/machine-id
echo \"-- dbus-uuidgen --ensure\"; dbus-uuidgen --ensure; ls -l /var/lib/dbus/machine-id; cat /var/lib/dbus/machine-id"
sudo rm -rf /tmp/e /tmp/b; echo "-- la VM"; cat /etc/machine-id'
R 'systemctl list-unit-files "sshd-keygen*" --no-pager --no-legend; ls -l /var/lib/dbus/machine-id' 2>&1
