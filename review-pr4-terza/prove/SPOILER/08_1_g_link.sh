# giusta: il collegamento a mano e isolate
ln -sfn /usr/lib/systemd/system/multi-user.target /etc/systemd/system/default.target; systemctl daemon-reload; systemctl isolate multi-user.target
