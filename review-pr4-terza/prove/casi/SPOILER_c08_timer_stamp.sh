# 75463e4: la data dell'ultima partenza di lab-report.timer sopravvive ad azzera?
sol() { cat >/etc/systemd/system/lab-report.service <<S
[Service]
Type=oneshot
User=labapp
ExecStart=/opt/lab-report/report.sh
S
cat >/etc/systemd/system/lab-report.timer <<S
[Timer]
OnCalendar=Mon-Fri 07:00 America/New_York
Persistent=true
RandomizedDelaySec=15min
[Install]
WantedBy=timers.target
S
systemctl daemon-reload; systemctl enable -q --now lab-report.timer; }
for k in $V/prima-75463e4/prepara.sh $K/prepara.sh; do titolo "$k"; $k 09 3 >/dev/null 2>&1 </dev/null; rm -f /var/lib/systemd/timers/stamp-lab-report.timer; sol; ls -l /var/lib/systemd/timers/ | grep lab; touch -d '5 days ago' /var/lib/systemd/timers/stamp-lab-report.timer
 $k 09 3 >/tmp/x 2>&1 </dev/null; grep stamp /tmp/x; ls /var/lib/systemd/timers/ | grep lab || echo "nessuna data di lab-report"; sol; sleep 2; echo "report scritti appena abilitato il timer: $(ls /var/lib/lab-report | wc -l); prossima: $(systemctl show -p NextElapseUSecRealtime --value lab-report.timer)"; $k azzera >/dev/null 2>&1; done
