# ingenua: persistente, ma il limite è solo un vacuum fatto adesso
rm /etc/systemd/journald.conf.d/10-spazio.conf; mkdir -p /var/log/journal; systemctl restart systemd-journald; journalctl --flush; journalctl --vacuum-size=200M
