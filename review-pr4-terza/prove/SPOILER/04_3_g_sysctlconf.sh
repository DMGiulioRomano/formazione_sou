# giusta: in /etc/sysctl.conf, con il trattino
swapoff /srv/dati/swapfile; rm /srv/dati/swapfile; sed -i '\|^/srv/dati/swapfile|d' /etc/fstab; systemctl daemon-reload; echo '-vm.swappiness=10' >>/etc/sysctl.conf; systemctl restart systemd-sysctl; sysctl vm.swappiness
