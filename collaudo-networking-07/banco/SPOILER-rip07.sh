#!/usr/bin/env bash
# SPOILER: riparazioni del guasto 07, giuste e sbagliate, su un mini-banco (mini.sh). N=<mini> ./SPOILER-rip07.sh <caso>...
# Ogni caso: guasto (rilanciato sullo stato lasciato dal caso prima, senza rimettere a posto niente), sintomo, riparazione,
# Verifica della lezione, riavvio, di nuovo la Verifica. RIAVVIO=no salta il riavvio.
cd "$(dirname "$0")"; export LAV=${LAV:-$HOME/banco-rete} N=${N:-mini7} KIT=${KIT:-/home/user/lez07}
MR() { ip netns exec $N ssh -o ConnectTimeout=15 remoto@192.168.56.20 "printf '#!/bin/sh\necho remoto\n' > /tmp/ap; chmod 700 /tmp/ap; SUDO_ASKPASS=/tmp/ap sudo -A bash -c $(printf '%q' "$*")" 2>&1 | grep -vE '^$|usual lecture|System Administrator|Administrator\. It|#[123]\)|For security reasons|^We trust'; }
fuori() { ip netns exec $N curl -sS -m 5 http://192.168.20.20/ 2>&1; echo "codice $?"; }
su() { local i; for i in $(seq 100); do ip netns exec $N ssh -o ConnectTimeout=3 -o BatchMode=yes remoto@192.168.56.20 true 2>/dev/null && break; sleep 1; done
  for i in $(seq 25); do MR 'systemctl is-active multi-user.target' | grep -qx active && break; sleep 2; done
  for i in $(seq 10); do fuori | grep -q 'codice 0' && break; sleep 2; done; }
verifica() { local f d esito=OK; f="$(fuori)"; d="$(MR 'ss -Htlnp "sport = :80"; echo ---; systemctl show -p MainPID sito; systemctl is-active sito firewalld; systemctl is-enabled sito firewalld')"
  echo "$f" | paste -sd' '; echo "$d" | tr -s ' ' | sed 's/^/   /'
  [ "$f" = $'Sito della filiale\ncodice 0' ] || esito=BOCCIATA; [ "$(echo "$d" | grep -c ^LISTEN)" = 1 ] || esito=BOCCIATA; echo "$d" | grep -q '^LISTEN.* 0\.0\.0\.0:80 ' || esito=BOCCIATA
  p="$(echo "$d" | sed -n 's/.*pid=\([0-9]*\).*/\1/p' | head -1)"; echo "$d" | grep -qx "MainPID=${p:-x}" || esito=BOCCIATA
  [ "$(echo "$d" | grep -cx active)$(echo "$d" | grep -cx enabled)" = 22 ] || esito=BOCCIATA; echo "   Verifica $1: $esito"; }
declare -A C=(
 [disabilita]='systemctl disable --now sito-prova; systemctl start sito'
 [cancella]='systemctl disable --now sito-prova; rm /etc/systemd/system/sito-prova.service; systemctl daemon-reload; systemctl restart sito'
 [porta]='sed -i "s/http.server 80 /http.server 8081 /; s#http://127.0.0.1/#http://127.0.0.1:8081/#" /etc/systemd/system/sito-prova.service; systemctl daemon-reload; systemctl restart sito-prova; systemctl restart sito'
 [maschera]='systemctl stop sito-prova; rm /etc/systemd/system/sito-prova.service; systemctl mask sito-prova; systemctl start sito'
 [nuovo]='systemctl disable --now sito-prova sito; rm /etc/systemd/system/sito-prova.service; cd /etc/systemd/system; sed -i "s/^Description=.*/Description=Il sito/" sito.service; systemctl daemon-reload; systemctl enable --now sito'
 [XX-uccidi]='pkill -f "[-]-bind 127.0.0.1 --directory /srv/sito"; sleep 1; systemctl start sito'
 [XX-ferma]='systemctl stop sito-prova; systemctl start sito'
 [XX-copia-ovunque]='sed -i "s/--bind 127.0.0.1/--bind 0.0.0.0/" /etc/systemd/system/sito-prova.service; systemctl daemon-reload; systemctl restart sito-prova'
 [XX-firewall]='systemctl disable --now firewalld'
 [XX-riavvia-sito]='systemctl restart sito'
 [XX-solo-srv]='sed -i "s/--bind 0.0.0.0/--bind 192.168.20.20/" /etc/systemd/system/sito.service; systemctl daemon-reload; systemctl restart sito'
 [XX-a-mano]='pkill -f "[-]-bind 127.0.0.1 --directory /srv/sito"; sleep 1; systemd-run --unit=sito-mano python3 -m http.server 80 --bind 0.0.0.0 --directory /srv/sito'
)
for c in "$@"; do
  s=$(date +%s); printf '\n######## %s  [%s]\n' "$c" "$(date +%T)"; ./mini.sh entra ./guasto.exp 07 remoto 2>&1 | tr -d '\r' | grep -E 'Lezione 07|pronto|rc=' ; echo "guasto: $(( $(date +%s)-s )) s; da fuori: $(fuori | paste -sd' ')"
  MR "${C[$c]}; sleep 6; true"; verifica "subito"
  [ "$RIAVVIO" = no ] || { MR 'systemctl reboot' ; sleep 8; su; sleep 3; verifica "dopo il riavvio"; }
  echo "$c: $(( $(date +%s)-s )) s"
done
