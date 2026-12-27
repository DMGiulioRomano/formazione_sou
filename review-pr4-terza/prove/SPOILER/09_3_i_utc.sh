# ingenua: l'ora di New York tradotta a mano in quella della macchina, senza fuso
printf '[Service]\nType=oneshot\nUser=labapp\nExecStart=/opt/lab-report/report.sh\n' >/etc/systemd/system/lab-report.service
printf '[Timer]\nOnCalendar=Mon-Fri %s\nRandomizedDelaySec=15min\nPersistent=true\n[Install]\nWantedBy=timers.target\n' "$(date -d 'TZ="America/New_York" 07:00' +%H:%M)" >/etc/systemd/system/lab-report.timer
systemctl daemon-reload; systemctl enable --now lab-report.timer; t=$(grep -o 'STRAORDINARIO.*' /var/lib/lab-linux/atteso | grep -oE '[0-9]{9,}'); systemd-run --on-calendar="$(date -d @$t '+%F %T')" --unit=ricalcolo --uid=labapp /opt/lab-report/report.sh; systemctl list-timers --all | grep -i 'report\|ricalcolo'
