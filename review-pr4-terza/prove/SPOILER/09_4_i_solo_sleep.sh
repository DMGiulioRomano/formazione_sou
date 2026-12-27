# ingenua: toglie l'attesa e basta
mkdir -p /etc/systemd/system/lab-sincro.service.d; printf '[Service]\nExecStartPre=\n' >/etc/systemd/system/lab-sincro.service.d/rete.conf; systemctl daemon-reload
