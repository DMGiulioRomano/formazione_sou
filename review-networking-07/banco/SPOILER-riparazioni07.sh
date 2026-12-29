#!/usr/bin/env bash
# SPOILER. Riparazioni giuste e sbagliate del guasto 07 sul mini-banco: per ognuna guasto, riparazione, «Verifica», riavvio, «Verifica».
cd "$(dirname "$0")"; . ./SPOILER-m.sh; C=sito-prova; U=/etc/systemd/system; L=$KIT/studio/lezioni/networking/07-porte-tcp-udp.md
verifica() { echo "-- Verifica $1 [$(date +%T)]"; echo "da fuori: $(ip netns exec $N curl -sS -m 5 http://192.168.20.20/ 2>&1)"; ./blocchi.py $L 50 | T 'cat > /tmp/v.sh; bash /tmp/v.sh' 2>&1 | sed 's/   */ /g'; echo "failed: $(T 'systemctl --failed --no-legend --plain' | cut -d' ' -f1 | tr '\n' ' ')"; }
riavvia() { T 'systemctl reboot' 2>/dev/null; sleep 8; for i in $(seq 40); do T true 2>/dev/null && break; sleep 2; done; T 'systemctl is-system-running --wait' 2>/dev/null; sleep 3; }
prova() { printf '\n=== %s\n' "$1"; G; T "$2"; sleep 8; verifica prima; riavvia; verifica "dopo il riavvio"; }
g1() { prova "GIUSTA disable --now, start" "systemctl disable --now $C; systemctl start sito"; }
g2() { prova "GIUSTA file tolto" "systemctl disable --now $C; rm $U/$C.service; systemctl daemon-reload; systemctl restart sito"; }
g3() { prova "GIUSTA copia su 8081, cambiata solo la riga ExecStart (e non il controllo di ExecStartPost)" "sed -i 's/server 80 /server 8081 /' $U/$C.service; systemctl daemon-reload; systemctl restart $C & sleep 3; systemctl start sito"; }
g4() { prova "GIUSTA Conflicts in sito, copia disabilitata senza fermarla" "systemctl disable $C; systemctl stop $C; systemctl start sito"; }
s1() { prova "SBAGLIATA copia uccisa, sito avviato" "systemctl kill $C; sleep 1; systemctl start sito"; }
s2() { prova "SBAGLIATA copia su 0.0.0.0" "sed -i 's/bind 127.0.0.1/bind 0.0.0.0/' $U/$C.service; systemctl daemon-reload; systemctl restart $C"; }
s3() { prova "SBAGLIATA sito su 192.168.20.20" "sed -i 's/bind 0.0.0.0/bind 192.168.20.20/' $U/sito.service; systemctl daemon-reload; systemctl restart sito"; }
s4() { prova "SBAGLIATA riavviato solo sito" "systemctl restart sito"; }
s5() { prova "SBAGLIATA ordine rovesciato: sito prima della copia" "sed -i 's/^Before=.*/After=sito.service/' $U/$C.service; systemctl daemon-reload; systemctl stop $C; systemctl start sito"; }
s6() { prova "SBAGLIATA Restart=always su sito" "sed -i '/^DynamicUser/a Restart=always\nRestartSec=5' $U/sito.service; systemctl daemon-reload; systemctl stop $C; systemctl start sito"; }
for c in "$@"; do "$c"; done; echo "FINE [$(date +%T)]"
