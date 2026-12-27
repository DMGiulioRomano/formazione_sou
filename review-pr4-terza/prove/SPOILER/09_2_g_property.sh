# giusta: set-property per la memoria, drop-in per nice
systemctl set-property crond.service MemoryMax=1G; mkdir -p /etc/systemd/system/crond.service.d; printf '[Service]\nNice=10\n' >/etc/systemd/system/crond.service.d/nice.conf; systemctl daemon-reload; systemctl restart crond
