# ingenua: nessun legame con il disco
pkill -u labapp; sleep 1; printf '[Service]\nUser=labapp\nExecStart=/opt/lab-app/lab-app\nRestart=always\n[Install]\nWantedBy=multi-user.target\n' >/etc/systemd/system/lab-app.service; systemctl daemon-reload; systemctl enable --now lab-app; sleep 3
