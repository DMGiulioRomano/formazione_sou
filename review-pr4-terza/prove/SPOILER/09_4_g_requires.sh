# giusta: drop-in con ExecStartPre vuoto e network-online
mkdir -p /etc/systemd/system/lab-sincro.service.d; printf '[Unit]\nRequires=network-online.target\nAfter=network-online.target\n[Service]\nExecStartPre=\n' >/etc/systemd/system/lab-sincro.service.d/rete.conf; systemctl daemon-reload
