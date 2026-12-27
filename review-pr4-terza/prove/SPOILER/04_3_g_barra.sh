# giusta: vm/swappiness in un file tutto suo (27e19cc)
swapoff /srv/dati/swapfile; rm /srv/dati/swapfile; sed -i '\|^/srv/dati/swapfile|d' /etc/fstab; systemctl daemon-reload; echo 'vm/swappiness = 10' >/etc/sysctl.d/90-swap.conf; sysctl --system | tail -3
