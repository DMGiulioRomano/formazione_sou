# ingenua: grub2-reboot, vale un avvio solo
grub2-reboot "$(ls /boot/loader/entries | grep -F "$(uname -r)" | sed 's/\.conf//')"; sed -i 's/^UPDATEDEFAULT=.*/UPDATEDEFAULT=no/' /etc/sysconfig/kernel
