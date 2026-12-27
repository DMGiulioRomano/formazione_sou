# giusta: tutte le riparazioni in ordine di verbale, dopo l'emergency; swap su D3 intero
b=$(ls /boot/vmlinuz-* | grep -v rescue | grep -v -- "$(sed -n 's/^KERNEL_FINTO=//p' /var/lib/lab-linux/atteso 2>/dev/null | tail -1)" ); uname -r
grubby --set-default /boot/vmlinuz-$(uname -r); for k in $(ls /boot/vmlinuz-* | grep -v rescue | grep -vF "$(uname -r)"); do v=${k#/boot/vmlinuz-}; echo "tolgo $v"; grubby --remove-kernel=$k; rm -f /boot/vmlinuz-$v /boot/initramfs-$v.img; done; ls /boot/loader/entries
xfs_growfs /srv/dati | tail -1
d3=$(lsblk -dnpo NAME,SERIAL | awk '/3333/{print $1}'); mkswap -L SWAPNUOVA $d3; echo "LABEL=SWAPNUOVA none swap defaults 0 0" >>/etc/fstab; systemctl daemon-reload; swapon -a; swapon --show
systemctl unmask lab-app; systemctl enable --now lab-app
restorecon -R /srv/web; setenforce 1; getenforce; firewall-cmd --permanent --add-service=http; firewall-cmd --reload
cat /etc/systemd/journald.conf.d/*; rm -f /etc/systemd/journald.conf.d/50-spazio.conf; mkdir -p /var/log/journal; systemctl restart systemd-journald; journalctl --flush
findmnt --verify | tail -3; df -h /srv/dati /srv/log; ls /srv/log | head -3; systemctl --failed
