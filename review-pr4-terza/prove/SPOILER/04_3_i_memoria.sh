# ingenua: solo in memoria, con sysctl -w
swapoff /srv/dati/swapfile; rm /srv/dati/swapfile; sed -i '\|^/srv/dati/swapfile|d' /etc/fstab; systemctl daemon-reload; sysctl -w vm.swappiness=10
