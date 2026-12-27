# giusta: set-property per la memoria, drop-in per nice che si legge per ultimo
systemctl set-property crond.service MemoryMax=1G; printf '[Service]\nNice=10\n' >/etc/systemd/system/crond.service.d/zz-notte.conf; systemctl daemon-reload; systemctl restart crond; systemctl cat crond | grep '^#\|Nice\|Memory'
