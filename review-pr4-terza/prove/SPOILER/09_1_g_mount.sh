# giusta: Requires e After sul montaggio, copia a mano fermata
pkill -u labapp; sleep 1; cat >/etc/systemd/system/lab-app.service <<'U'
[Unit]
Description=lab-app
Requires=srv-app.mount
After=srv-app.mount
[Service]
User=labapp
ExecStart=/opt/lab-app/lab-app
Restart=always
RestartSec=2
[Install]
WantedBy=multi-user.target
U
systemctl daemon-reload; systemctl enable --now lab-app; sleep 3; systemctl status lab-app | head -5
