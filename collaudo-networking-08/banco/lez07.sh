#!/usr/bin/env bash
# La lezione 07 rifatta da studente: i comandi sono i riquadri ```sh del testo, letti da blocchi.py per numero.
# lez07.sh <parte>...   parti: inizio p1 p2 p3 p4 p5 riavvio p6 p7 p8 togli sintomo verifica resto fine rifare
# Ogni riquadro va nella sua macchina con un terminale (ssh -tt), come per lo studente; la cattura del router gira durante ogni passo.
cd "$(dirname "$0")"; . ./amb.sh; LOG=${LOG:-../log}; mkdir -p "$LOG"
L=${L:-$KIT/studio/lezioni/networking/07-porte-tcp-udp.md}
b() { ./blocchi.py "$L" "$1"; }
dico() { printf '\n######## %s  [%s]\n' "$*" "$(date +%T)"; }
# Il testo del riquadro arriva alla shell da un file: così pgrep -f non trova la riga di comando del collaudo
_m() { local h=$1 t; t=$(cat); $S "$h" 'cat > /tmp/riq-$(id -u).sh' <<< "$P$t"; $S "$h" 'bash /tmp/riq-$(id -u).sh' 2>&1; }
RY() { b "$1" | _m remoto@192.168.56.20; }
DB() { b "$1" | _m remoto@192.168.56.30; }
AR() { b "$1" | _m remoto@192.168.56.10; }
mac() { local r; while IFS= read -r r; do [ -n "$r" ] || continue; echo "mac\$ $r"; (cd "$KIT" && bash -c "$r" < /dev/null 2>&1); case "$r" in *rete-spegni*) spente net-debian net-arch net-rocky;; esac; done <<< "$1"; }
cattura() { $S remoto@192.168.56.30 "$P"'sudo pkill -x tcpdump; '"$(b "$1" | sed 's/^sudo tcpdump/sudo timeout 900 tcpdump -l/')" > "$LOG/cap" 2>/dev/null & sleep 3; }
mostra() { sleep 1; $S remoto@192.168.56.30 "$P"'sudo pkill -INT -x tcpdump; true'; sleep 1; echo "---- la cattura, dal router"; cut -c1-190 "$LOG/cap" | grep -vE '\.123: NTPv4|ntp\.org|\.68 >|\.67 >' | head -${1:-80}; }
inizio() { dico "Mac"; mac "$(b 1)"; aspetta 10 20 30; dico "Rocky: la bacheca"; RY 2; }
bacheca() { dico "Rocky: la bacheca"; RY 2; }
p1() { dico "1: Rocky"; RY 3; }
p2() { cattura 4; dico "2: Arch"; AR 5; mostra; }
p3() { cattura 4; dico "3: Arch"; AR 6; mostra; dico "3: Rocky, apri la porta"; RY 7; }
p4() { cattura 4; dico "4: Arch"; AR 8; dico "4: Rocky, ferma il sito"; RY 9; dico "4: Arch"; AR 10; dico "4: Rocky, riaccendi"; RY 11; mostra; }
tre() { dico "5: le tre prove"; RY 12; AR 13; b 14 | bash; }
p5() { tre; dico "5: Rocky, 192.168.20.20"; RY 15; dico "5: Rocky, davvero"; RY 16; tre; dico "5: Rocky, 0.0.0.0"; RY 17; tre; dico "5: una porta, un socket"; RY 18; }
riavvio() { dico "5: prima del riavvio"; RY 19; dico "Mac"; mac "$(b 20)"; aspetta 10 20 30; date +%T; dico "Arch, dopo il riavvio"; AR 21; dico "Rocky: enable e riavvio"; RY 22; sleep 6; aspetta 20; date +%T; dico "Rocky, dopo il secondo riavvio"; RY 23; tre; }
p6() { cattura 24; dico "6: Arch, prima"; AR 25; dico "6: Debian, buco nero"; DB 26; dico "6: Arch"; AR 27; dico "6: Mac"; b 28 | bash; dico "6: Debian, togli"; DB 29; dico "6: Arch"; AR 30
  dico "6: Rocky, congela"; RY 31; dico "6: Arch"; AR 32; dico "6: Rocky, scongela"; RY 33; mostra 120; }
p7() { cattura 34; dico "7: Arch"; AR 35; dico "7: Debian, buco nero"; DB 36; dico "7: Arch"; AR 37; dico "7: Debian, togli"; DB 38; dico "7: Arch, strada libera"; AR 39; mostra; }
p8() { dico "8.1"; RY 40; dico "8.2"; RY 41; dico "8.3"; RY 42; dico "8.4 e 8.5"; DB 43 > "$LOG/p84" & sleep 6; AR 44; wait %1 2>/dev/null; sleep 1; wait; cut -c1-190 "$LOG/p84"; }
togli() { dico "8: togli la bacheca, Rocky"; RY 45; }
guasto() { dico "Il guasto: Mac"; ./guasto.exp 07 remoto; }
sintomo() { dico "Il sintomo: Arch"; AR 47; dico "Il sintomo: Rocky"; RY 48; }
verifica() { dico "Verifica: Arch"; AR 49; dico "Verifica: Rocky"; RY 50; }
resto() { dico "È rimasto qualcosa? Debian"; DB 51; dico "Rocky"; RY 51; }
fine() { dico "Fine: Mac"; mac "$(b 52)"; }
rifare() { dico "Mac: torna a inizio-07"; mac "$(b 53)"; }
for p in "$@"; do "$p"; done
