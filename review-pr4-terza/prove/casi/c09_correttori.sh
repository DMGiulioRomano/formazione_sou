# 4ca26b6 e 3855c5a: i messaggi e il conteggio delle copie, sul commit precedente e sulla PR.
titolo "09 1 con un less aperto sul programma"
zitto $K/prepara.sh 09 1; pkill -u labapp -f /opt/lab-app/lab-app; rm -f /srv/app/nohup.out
cat >/etc/systemd/system/lab-app.service <<S
[Unit]
RequiresMountsFor=/srv/app
[Service]
User=labapp
ExecStart=/opt/lab-app/lab-app
Restart=always
[Install]
WantedBy=multi-user.target
S
systemctl daemon-reload; systemctl enable -q --now lab-app; sleep 2; tail -f /opt/lab-app/lab-app >/dev/null & t=$!
for k in $V/prima-4ca26b6 $K; do echo "== $k"; $k/verifica.sh 09 1 --dettagli 2>&1 | grep -A1 '^  NO\|copia sola\|Passate'; done
echo "== seconda copia vera, lanciata in altri modi: deve essere contata"
setsid -f runuser -u labapp -- python3 -u /opt/lab-app/lab-app >/dev/null 2>&1; sleep 2; pgrep -af lab-app; $K/verifica.sh 09 1 --dettagli 2>&1 | grep -A1 '^  NO\|copia sola'; kill $t; pkill -f 'python3 -u /opt'
titolo "09 4: correttore prima del riavvio e a servizio mai finito"
zitto $K/prepara.sh 09 4; for k in $V/prima-3855c5a $K; do echo "== $k"; $k/verifica.sh 09 4 --dettagli 2>&1 | grep '15 secondi\|Passate'; done
