# ingenua: il drop-in nuovo viene prima di quello del ticket 4410 e perde
systemctl set-property crond.service MemoryMax=1G; mkdir -p /etc/systemd/system/crond.service.d; printf '[Service]\nNice=10\n' >/etc/systemd/system/crond.service.d/nice.conf; systemctl daemon-reload; systemctl restart crond
