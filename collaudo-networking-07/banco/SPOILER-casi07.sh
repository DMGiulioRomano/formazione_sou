#!/usr/bin/env bash
# SPOILER: i casi storti dello script del guasto 07. SPOILER-casi07.sh <caso>...
# Con N=<mini> gira su un mini-banco (mini.sh); senza N sul banco intero. I casi delle VM spente, salvate, in pausa o in avvio
# vogliono il banco intero, perché nel mini VBoxManage è finto.
# impronta: unità, abilitazioni, ascolto sulla 80, file temporanei. Prima e dopo un lancio fallito deve essere la stessa.
cd "$(dirname "$0")"; export LAV=${LAV:-$HOME/banco-rete} KIT=${KIT:-/home/user/lez07}
[ -n "$N" ] || . ./amb.sh
pulito() { grep -vE '^$|usual lecture|System Administrator|Administrator\. It|#[123]\)|For security reasons|^We trust|^spawn'; }
R0="printf '#!/bin/sh\necho remoto\n' > /tmp/ap; chmod 700 /tmp/ap; SUDO_ASKPASS=/tmp/ap sudo -A bash -c "
if [ -n "$N" ]; then
  export N; MR() { ip netns exec "$N" ssh -o ConnectTimeout=15 remoto@192.168.56.20 "$R0$(printf '%q' "$*")" 2>&1 | pulito; }
  fuori() { { ip netns exec "$N" curl -sS -m 5 http://192.168.20.20/ 2>&1; echo "codice $?"; } | paste -sd' '; }
  dentro() { ./mini.sh entra "$@"; }
else
  MR() { ssh -o ConnectTimeout=15 remoto@192.168.56.20 "$R0$(printf '%q' "$*")" 2>&1 | pulito; }
  fuori() { $S remoto@192.168.56.10 'export LC_ALL=C.UTF-8; curl -sS -m 5 http://192.168.20.20/ 2>&1; echo "codice $?"' | paste -sd' '; }
  dentro() { "$@"; }
fi
g() { local s; s=$(date +%s); dentro ./guasto.exp 07 "$@" 2>&1 | tr -d '\r' | pulito; echo "   ($(( $(date +%s)-s )) s)"; }
impronta() { MR 'cd /etc/systemd/system; echo "unità $(cat sito.service sito-prova.service 2>/dev/null | md5sum | cut -c1-8) $(ls -Zd sito*.service | cut -d: -f3 | sort -u | paste -sd,) | attive $(systemctl is-active sito sito-prova | paste -sd,) | avvio $(systemctl is-enabled sito sito-prova 2>/dev/null | paste -sd,) | ss $(ss -Htln "sport = :80" | tr -s " " | cut -d" " -f4 | paste -sd,) | resti $(ls -A /etc/systemd/system /tmp | grep -c -e guasto07 -e "^tmp\.")"'; }
ripara() { MR 'systemctl disable --now sito-prova 2>/dev/null; rm -f /etc/systemd/system/sito-prova.service; systemctl daemon-reload; systemctl restart sito; sleep 6'; echo "riparato: $(fuori)"; }
password() { echo; echo "== password sbagliata tre volte  [$(date +%T)]"; impronta; g a b c; impronta; }
ctrlc() { echo; echo "== Ctrl+C alla password  [$(date +%T)]"; impronta; g ^C; impronta; }
interrotto() { local t; for t in ${T:-0.3 1 2 4 8 12 16 20 26 32}; do echo; echo "== Ctrl+C dopo $t s  [$(date +%T)]"; impronta; dentro ./interrompi.exp 07 $t | cut -c1-220; sleep 8; impronta; done; }
# chiuso: la connessione muore di colpo (terminale chiuso, Mac sospeso), senza Ctrl+C
chiuso() { local t; for t in ${T:-3 12 25}; do echo; echo "== ssh ucciso dopo $t s  [$(date +%T)]"; impronta; dentro ./interrompi.exp 07 $t kill | cut -c1-220; sleep 60; impronta; fuori; ripara; done; }
rilancio() { echo; echo "== rilancio  [$(date +%T)]"; g remoto; impronta; fuori; }
doppio() { echo; echo "== due lanci insieme  [$(date +%T)]"; local a b; a=$(mktemp); b=$(mktemp); g remoto > "$a" & sleep 2; g remoto > "$b"; wait; cat "$a"; echo --; cat "$b"; rm -f "$a" "$b"; impronta; fuori; }
bash32() { echo; echo "== con bash 3.2  [$(date +%T)]"; (PATH=$LAV/vm/bin32:$PATH; bash --version | head -1; g remoto); impronta; fuori; }
stati() { local c; echo; echo "== sito mancante  [$(date +%T)]"; MR 'mv /etc/systemd/system/sito.service /root/s; systemctl daemon-reload'; g remoto; MR 'mv /root/s /etc/systemd/system/sito.service; systemctl daemon-reload'
  echo; echo "== pagina mancante"; MR 'mv /srv/sito/index.html /root/i'; g remoto; MR 'mv /root/i /srv/sito/index.html'
  echo; echo "== firewall spento"; MR 'systemctl stop firewalld'; g remoto; MR 'systemctl start firewalld'
  echo; echo "== web chiuso nel firewall"; MR 'firewall-cmd --remove-service=http'; g remoto; MR 'firewall-cmd --reload'
  echo; echo "== web aperto per numero, non per nome"; MR 'firewall-cmd --remove-service=http; firewall-cmd --add-port=80/tcp'; g remoto; MR 'firewall-cmd --reload'; impronta
  echo; echo "== senza gateway"; MR 'ip route del default via 192.168.20.1'; g remoto; MR 'nmcli connection up srv > /dev/null'; sleep 4
  echo; echo "== bacheca rimasta accesa, porta 8080 aperta"; MR 'systemd-run -q --unit=bacheca python3 -m http.server 8080 --bind 0.0.0.0; firewall-cmd --add-port=8080/tcp'; g remoto; impronta; fuori; MR 'systemctl stop bacheca; firewall-cmd --reload'
  echo; echo "== sito fermo e non abilitato"; MR 'systemctl disable --now sito sito-prova'; g remoto; impronta; fuori; }
pausa() { echo; echo "== net-rocky in pausa"; VBoxManage controlvm net-rocky pause > /dev/null; g remoto; VBoxManage controlvm net-rocky resume > /dev/null; }
salvata() { echo; echo "== net-rocky salvata"; VBoxManage controlvm net-rocky savestate > /dev/null 2>&1; g remoto; VBoxManage startvm net-rocky --type headless > /dev/null; aspetta 20; }
avvio() { echo; echo "== net-rocky spenta"; k rete-spegni > /dev/null; spente net-debian net-arch net-rocky; g remoto; echo; echo "== in avvio, ogni 5 s"; k rete-avvia > /dev/null; local i; for i in 1 2 3 4 5 6; do g remoto; sleep 5; done; aspetta 10 20 30; sleep 10; rilancio; }
for c in "$@"; do "$c"; done
