#!/usr/bin/env bash
# La lezione 10 rifatta da studente: i comandi sono i riquadri ```sh del testo, letti da blocchi.py per sezione e titolo;
# le regole sono i riquadri ```nft, messi nel file da nft-blocco.py dove dice il testo. L'unica cosa che cambia è ciò che
# il testo dice di cambiare: l'indirizzo della Rocky (passo 3) e il prefisso generato al passo 5.
# lez10.sh <parte>...   parti: inizio p1 p2 p3 p4 p5 p6 p7 p8 guasto sintomo verifica fine spegni rifare
cd "$(dirname "$0")"; . ./amb.sh; LOG=${LOG:-../log}; mkdir -p "$LOG"
L=${L:-$HOME/formazione_sou/studio/lezioni/networking/10-ipv6.md}; ESEMPIO=fd24:7ae3:b111
b() { local n; n=$(./blocchi.py "$L" | awk -F' [|] ' -v s="$1" -v t="$2" -v n="${3:-1}" 'index($2,s)==1 && index($3,t)==1 && ++c==n {print $1+0}'); [ -n "$n" ] || { echo "MANCA il riquadro: $*" >&2; kill $$; }; ./blocchi.py "$L" "$n" | cambia; }
dico() { printf '\n######## %s  [%s]\n' "$*" "$(date +%T)"; }
mio() { [ -s "$LOG/P" ] || D 'sed s/^P=// ~/prefisso 2>/dev/null' > "$LOG/P" < /dev/null; if [ -s "$LOG/P" ]; then cat "$LOG/P"; else echo "$ESEMPIO"; fi; }
cambia() { local r p; if [ -n "$CONP" ]; then p=$(mio); else p=$ESEMPIO; fi; r=$(cat "$LOG/rocky8" 2>/dev/null); sed "s/$ESEMPIO/$p/g; s/^ROCKY=fe80.*/ROCKY=$r/"; }
_m() { local h=$1 t; t=$(cat); $S "$h" 'cat > /tmp/riq-$(id -u).sh' <<< "$P$t"; $S "$h" 'bash /tmp/riq-$(id -u).sh' 2>&1; }
# Il terminale dello studente ricorda le variabili fra un riquadro e l'altro: ROCKY al passo 3, P dal passo 6
prima_di() { case $1 in 3.*) echo "ROCKY=$(cat "$LOG/rocky8")";; 6.*|7.*) echo '[ ! -f ~/prefisso ] || . ~/prefisso';; esac; }
su() { local h=$1; shift; { prima_di "$1"; b "$@"; } | _m "$h"; }
RY() { dico "$1 Rocky: $2"; su remoto@192.168.56.20 "$@"; }
DB() { dico "$1 Debian: $2"; su remoto@192.168.56.30 "$@"; }
AR() { dico "$1 Arch: $2"; su remoto@192.168.56.10 "$@"; }
tre() { AR "$@" > "$LOG/t1" & DB "$@" > "$LOG/t2" & RY "$@" > "$LOG/t3" & wait; cat "$LOG/t1" "$LOG/t2" "$LOG/t3"; }
due() { AR "$@" > "$LOG/t1" & RY "$@" > "$LOG/t3" & wait; cat "$LOG/t1" "$LOG/t3"; }
MAC() { local r t; dico "$1 Mac: $2"; t=$(b "$@"); while IFS= read -r r; do [ -n "$r" ] || continue; echo "mac\$ $r"; (cd "$KIT" && no_proxy='*' bash -c "$(sed "s/'sudo /'SUDO_ASKPASS=\/tmp\/ap sudo -A /" <<< "$r")" < /dev/null 2>&1); case "$r" in *rete-spegni*) spente net-debian net-arch net-rocky;; *rete-avvia*) aspetta 10 20 30;; esac; done <<< "$t"; }
# ascolta <secondi> <R|D> <file> <sezione> <titolo> [n]: il tcpdump lasciato acceso, fermato come con Ctrl+C
ascolta() { local s=$1 m=$2 f=$3 c; shift 3; c=$(b "$@"); dico "$1 ($m) $c" > "$LOG/$f"; $m "${c/sudo tcpdump/sudo timeout -s INT $s tcpdump -l}" >> "$LOG/$f" 2>&1 & }
edita() { local f; f=$($S remoto@192.168.56.30 'cat /etc/nftables.nuovo' | ./nft-blocco.py "$L" "$@") || { echo "EDITOR: $*"; kill $$; }; f=$(CONP=1 cambia <<< "$f"); [ ${#f} -gt 1000 ] || { echo "EDITOR: file monco"; kill $$; }; D 'sudo tee /etc/nftables.nuovo > /dev/null' <<< "$f"; echo "(editor: riquadro nft $*)"; }
# Un riquadro con l'editor in mezzo: si esegue senza la riga di nano, dopo aver scritto le regole
senza_nano() { dico "$1 Debian: $2 (dopo l'editor)"; b "$@" | grep -v ' nano ' | grep -v '^sudo cp /etc/nftables.conf' | _m remoto@192.168.56.30; }
inizio() { MAC Prima "Sul Mac"; sleep 12; due Prima "Sulla Arch e sulla Rocky"; DB Prima "Sulla Debian"; rm -f "$LOG/P"; }
p1() { tre 1. "Sulla Arch, sulla Debian"; RY 1. "Sulla Rocky: una"; RY 1. "Sulla Rocky: controlla"; }
p2() { tre 2. "Sulla Arch, sulla Debian"; RY 2. "Sulla Rocky: chi"; AR 2. "Sulla Arch e sulla Debian"; DB 2. "Sulla Arch e sulla Debian"; }
p3() { : > "$LOG/rocky8"; RY 3. "Sulla Rocky: il suo" | tee "$LOG/r8"; grep -o 'fe80[^/]*' "$LOG/r8" > "$LOG/rocky8"; AR 3. "Sulla Arch: copiato"
  ascolta 9 R td3 3. "Sulla Rocky: lascialo"; sleep 4; AR 3. "Sulla Arch" 2; wait; cat "$LOG/td3"; AR 3. "Sulla Arch" 3; }
p4() { ascolta 12 D td4 4. "Sulla Debian: lascialo"; sleep 4; AR 4. "Sulla Arch"; wait; cat "$LOG/td4"; D 'sudo cp /etc/nftables.conf /etc/nftables.nuovo'; edita 1 sotto 'icmp type echo-request' input; senza_nano 4. "Sulla Debian" 2; AR 4. "Sulla Arch" 2; MAC 4. "Sul Mac"; }
p5() { [ -n "$TIENI" ] || DB 5. "Sulla Debian"; rm -f "$LOG/P"; mio; DB 5. "Sulla Debian" 2; DB 5. "Sulla Debian" 3; DB 5. "Sulla Debian" 4; ascolta 30 D td5 5. "Sulla Debian: in un"; sleep 3; DB 5. "Sulla Debian" 6; wait; cat "$LOG/td5"; due 5. "Sulla Arch e sulla Rocky, dopo"; CONP=1 due 5. "Sulla Arch e sulla Rocky" 2; }
p6() { RY 6. "Sulla Rocky"; sleep 3; AR 6. "Sulla Arch"; edita 2 sotto 'icmp type echo-request' forward; edita 3 sotto 'daddr.*dport 22' forward; senza_nano 6. "Sulla Debian"; AR 6. "Sulla Arch" 2; MAC 6. "Sul Mac"; DB 6. "Sulla Debian" 2; AR 6. "Sulla Arch" 3; }
p7() { AR 7. "Sulla Arch"; RY 7. "Sulla Rocky"; RY 7. "Sulla Rocky: il sito"; sleep 2; AR 7. "Sulla Arch" 2; AR 7. "Sulla Arch" 3; DB 7. "Sulla Debian"; AR 7. "Sulla Arch" 4; DB 7. "Sulla Debian: butta"; }
p8() { tre 8. "Sulla Arch, sulla Debian e sulla Rocky: prima"; MAC 8. "Sul Mac"; sleep 40; tre 8. "Sulla Arch, sulla Debian e sulla Rocky: dopo"; AR 8. "Sulla Arch" 3; }
guasto() { dico "Il guasto: Mac"; ./guasto.exp 10 remoto; }
sintomo() { AR "Il guasto" "Sulla Arch"; }
verifica() { dico "riavvio della Arch"; A reboot; sleep 8; aspetta 10; sleep 12; AR "Il guasto" "Verifica"; }
fine() { DB Tornare "Sulla Debian"; RY Tornare "Sulla Rocky"; AR Tornare "Sulla Arch"; MAC Tornare "Sul Mac"; sleep 15; tre Tornare "Sulla Arch, sulla Debian"; due Tornare "Sulla Arch e sulla Rocky"; }
spegni() { MAC Tornare "Sul Mac" 2; }
rifare() { MAC Tornare "Sul Mac, a VM"; }
for p in "$@"; do "$p"; done
