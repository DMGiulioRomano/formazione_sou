# ingenua: copia dell'unità in /etc
sed 's/^\[Service\]/&\nNice=10\nMemoryMax=1G/' /usr/lib/systemd/system/crond.service >/etc/systemd/system/crond.service; systemctl daemon-reload; systemctl restart crond
