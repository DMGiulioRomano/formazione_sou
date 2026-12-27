# ingenua: 10 in un file che un altro, dopo in ordine alfabetico, sovrascrive
swapoff /srv/dati/swapfile; rm /srv/dati/swapfile; sed -i '\|^/srv/dati/swapfile|d' /etc/fstab; systemctl daemon-reload; echo 'vm.swappiness=10' >/etc/sysctl.d/10-a.conf; echo 'vm/swappiness=60' >/etc/sysctl.d/20-b.conf; sysctl -w vm.swappiness=10
