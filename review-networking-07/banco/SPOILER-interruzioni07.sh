#!/usr/bin/env bash
# SPOILER. Interruzioni di guasti/07.sh sul mini-banco: password sbagliata, ^C e connessione persa a vari secondi, doppio lancio.
# Prima di ogni prova la Rocky è riparata (buono); dopo, lo stato deve essere uguale a prima; poi un rilancio deve preparare il guasto.
cd "$(dirname "$0")"; . ./SPOILER-m.sh; U=/etc/systemd/system
foto() { T "sha256sum $U/sito* 2>/dev/null; ls -dZ $U/sito* | tr -s ' '; for u in sito sito-prova; do echo \$u \$(systemctl is-active \$u) \$(systemctl is-enabled \$u 2>&1); done; ls -A $U | grep guasto; ls -d /tmp/tmp.*/file 2>/dev/null; systemctl --failed --no-legend --plain | cut -d' ' -f1; curl -s -m 5 -o /dev/null http://192.168.20.20/; echo \$?"; }
confronta() { foto > $LAV/$N/dopo; if diff $LAV/$N/prima $LAV/$N/dopo > $LAV/$N/diff; then echo "   stato: come prima"; else echo "   stato: DIVERSO"; sed 's/^/   /' $LAV/$N/diff; fi; }
base() { ./SPOILER-casi07.sh buono > /dev/null 2>&1; foto > $LAV/$N/prima; }
i_password() { echo "== password sbagliata tre volte"; base; G a b c | tail -3; confronta; echo "== una sbagliata, poi giusta"; G a remoto | tail -2; }
i_ctrlc() { local s; for s in ${SEC:-0.5 2 4 6 9 13 18}; do base; echo "== ^C dopo $s s"; ./mini.sh entra ./interrompi.exp 07 $s 2>&1 | tail -1; sleep 6; confronta; done; }
i_rete() { local s; for s in ${SEC:-3 8 14}; do base; echo "== connessione persa dopo $s s"; ./mini.sh entra ./interrompi.exp 07 $s kill 2>&1 | tail -1; sleep 15; confronta; done; }
i_guasto() { echo "== ^C dopo 5 s, con il guasto già messo"; G > /dev/null; foto > $LAV/$N/prima; ./mini.sh entra ./interrompi.exp 07 5 2>&1 | tail -1; sleep 8; confronta; }
i_doppio() { local s; for s in 1 4 9; do base; echo "== doppio lancio a $s s"; (G > $LAV/$N/a) & sleep $s; G > $LAV/$N/b; wait; echo "   primo: $(tail -2 $LAV/$N/a | tr '\n' ' ')"; echo "   secondo: $(tail -2 $LAV/$N/b | tr '\n' ' ')"; stato7 | sed 's/^/   /'; done; }
for c in "$@"; do "i_$c"; done; echo "FINE [$(date +%T)]"
