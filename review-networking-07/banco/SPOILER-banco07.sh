#!/usr/bin/env bash
# SPOILER. Il guasto 07 sul banco intero, passo per passo.  SPOILER-banco07.sh <prova>...   KIT sceglie lo script (PR o corretto)
cd "$(dirname "$0")"; . ./amb.sh; dico() { printf '\n######## %s  [%s]\n' "$*" "$(date +%T)"; }
G() { ./guasto.exp 07 remoto 2>&1 | tr -d '\r' | grep -vE '^spawn|^$|Password di'; }
arch() { $S remoto@192.168.56.10 'curl -sS -m 5 http://sito.filiale.internal/; echo "codice $?"; ncat -v -w 5 sito.filiale.internal 80 < /dev/null 2>&1 | grep -v Version'; }
stati() { local v; for v in paused saved poweroff starting aborted; do dico "net-arch in stato $v (finto)"; VBoxManage _sim state net-arch $v; G; VBoxManage _sim state net-arch running; done; }
pausa() { dico "net-rocky in pausa davvero"; VBoxManage controlvm net-rocky pause; G; dico "il consiglio del messaggio: make rete-avvia"; k rete-avvia; VBoxManage showvminfo net-rocky --machinereadable | grep VMState=; dico "rilancio"; G; }
buco() { dico "rotta di prova ancora sul router (passo 6 o 7 a metà)"; D 'sudo ip route add blackhole 192.168.20.20'; G; echo "dalla Arch:"; arch; D 'sudo ip route del blackhole 192.168.20.20'; dico "tolta la rotta"; arch; }
lancia() { dico "guasto"; G; dico "dalla Arch"; arch; }
# indagine: i comandi che lo studente ha già visto, nell'ordine degli indizi
indagine() { dico "indizio 2: la prova del collega con l'indirizzo vero"; R 'curl -sS -m 5 http://192.168.20.20/; echo "codice $?"'; dico "indizio 3: ss, e il PID"; R 'sudo ss -tlnp "sport = :80"; systemctl status --no-pager -n 0 $(sudo ss -Htlnp "sport = :80" | grep -o "pid=[0-9]*" | cut -d= -f2)'
  dico "indizio 4: il registro"; R 'systemctl status sito --no-pager; journalctl -u sito -n 12 --no-pager'; }
ripara() { dico "riparazione: $1"; R "$1" 2>&1; sleep 8; ./lez07.sh verifica; }
r1() { ripara 'sudo systemctl disable --now sito-prova; sudo systemctl start sito'; }
r2() { ripara 'sudo systemctl disable --now sito-prova; sudo rm /etc/systemd/system/sito-prova.service; sudo systemctl daemon-reload; sudo systemctl restart sito'; }
r3() { ripara 'sudo sed -i "s/server 80 /server 8081 /; s,127.0.0.1/\$,127.0.0.1:8081/," /etc/systemd/system/sito-prova.service; sudo systemctl daemon-reload; sudo systemctl restart sito-prova; sudo systemctl start sito'; }
riavvio() { dico "Mac: make rete-spegni, make rete-avvia"; k rete-spegni; spente net-debian net-arch net-rocky; k rete-avvia | tail -1; aspetta 20 10; date +%T; ./lez07.sh verifica; sleep 20; dico "venti secondi dopo"; ./lez07.sh verifica; }
for p in "$@"; do "$p"; done
