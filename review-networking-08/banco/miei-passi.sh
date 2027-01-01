#!/usr/bin/env bash
# La lezione 08 rifatta da studente: i comandi sono i riquadri ```sh del testo, letti da blocchi.py per sezione e titolo;
# le righe da scrivere con l'editor sono i riquadri ```nft, messi nel file da nft-blocco.py dove dice il testo.
# (copia di lez08.sh dell'autore, con miei-flussi.sh al posto di flussi.sh)
# miei-passi.sh <parte>...   parti: inizio p1 p2 p3 p4 p5 p6 p7 p8 p9 p10 finale sintomo verifica fine rifare; flussi:<fase>
cd "$(dirname "$0")"; . ./amb.sh; LOG=${LOG:-../log}; mkdir -p "$LOG"
L=${L:-$HOME/formazione_sou/studio/lezioni/networking/08-firewall.md}
# b <sezione> <titolo> [n]: il riquadro n-esimo con quella sezione e quel titolo (inizio di riga); si ferma se non c'è
b() { local n; n=$(./blocchi.py "$L" | awk -F' [|] ' -v s="$1" -v t="$2" -v n="${3:-1}" 'index($2,s)==1 && index($3,t)==1 && ++c==n {print $1+0}'); [ -n "$n" ] || { echo "MANCA il riquadro: $*" >&2; kill $$; }; ./blocchi.py "$L" "$n"; }
dico() { printf '\n######## %s  [%s]\n' "$*" "$(date +%T)"; }
_m() { local h=$1 t; t=$(cat); $S "$h" 'cat > /tmp/riq-$(id -u).sh' <<< "$P$t"; $S "$h" 'bash /tmp/riq-$(id -u).sh' 2>&1; }
RY() { dico "$1 Rocky: $2"; b "$@" | _m remoto@192.168.56.20; }
DB() { dico "$1 Debian: $2"; b "$@" | _m remoto@192.168.56.30; }
AR() { dico "$1 Arch: $2"; b "$@" | _m remoto@192.168.56.10; }
AROOT() { dico "$1 Arch, root: $2"; b "$@" | _m root@192.168.56.10; }
MAC() { local r t; dico "$1 Mac: $2"; t=$(b "$@"); while IFS= read -r r; do [ -n "$r" ] || continue; echo "mac\$ $r"; (cd "$KIT" && no_proxy='*' SUDO_ASKPASS=x bash -c "$(sed "s/'sudo /'SUDO_ASKPASS=\/tmp\/ap sudo -A /" <<< "$r")" < /dev/null 2>&1); case "$r" in *rete-spegni*) spente net-debian net-arch net-rocky;; esac; done <<< "$t"; }
# L'editor: il file di lavoro passa da qui e torna
edita() { local f; f=$($S remoto@192.168.56.30 'cat /etc/nftables.nuovo' | ./nft-blocco.py "$L" "$@") || { echo "EDITOR: $*"; kill $$; }; D 'sudo tee /etc/nftables.nuovo > /dev/null' <<< "$f"; echo "(editor: riquadro nft $*)"; }
# Review: i flussi sono i miei, non quelli dell'autore
flussi() { dico "flussi della review, fase $1"; ./miei-flussi.sh "$([ "$1" = finale ] && echo 08 || echo "$1")" | { [ -n "$TUTTI" ] && cat || grep -v '^ok '; }; }
due() { AR "$@"; RY "$@"; }
due_prove() { due Prima "Sulla Arch e sulla Rocky"; }
inizio() { MAC Prima "Sul Mac"; aspetta 10 20 30; sleep 10; due Prima "Sulla Arch e sulla Rocky"; flussi 07; }
p1() { DB 1. "Sulla Debian: che cosa offre"; due 1. "Sulla Arch e sulla Rocky"; DB 1. "Sulla Debian: che cosa è"; MAC 1. "Sul Mac"; }
p2() { DB 2. "Sulla Debian"; local n; for n in 1 2 4; do AR 2. $n. | tail -4; DB 2. "Dopo ogni"; [ $n = 2 ] && { DB 2. 3. | tail -4; DB 2. "Dopo ogni"; }; done; DB 2. "Sulla Debian" 2; }
# Il terminale che si blocca, con tmux: lo stesso ssh interattivo dello studente
T() { tmux -L lez "$@"; }
schermo() { T capture-pane -p -t "$1" | grep -v '^$' | tail -"${2:-12}"; }
scrivi() { T send-keys -t "$1" "$2" Enter; }
p3() { DB 3. "Sulla Debian: una copia"; T kill-server 2>/dev/null; T new-session -d -s deb -x 180 -y 50 "ssh remoto@192.168.56.30"; sleep 6
  dico "3. il terminale della Debian"; local r; scrivi deb "sudo(){ command sudo -A \"\$@\"; }; export SUDO_ASKPASS=/tmp/ap"; sleep 1; while IFS= read -r r; do scrivi deb "$r"; sleep 3; done <<< "$(b 3. 'Sulla Debian: arma')"; schermo deb
  MAC 3. "Subito, sul Mac"; dico "3. Arch: i due ping"; A 'ping -c 3 192.168.20.20 | tail -2; ping -c 3 192.168.10.1 | tail -2'; T send-keys -t deb Enter "date +%T" Enter; sleep 2; dico "3. dopo Invio e date"; schermo deb 5
  local i; for i in $(seq 70); do sleep 1; schermo deb 4 | grep -qE '^[0-9]{2}:[0-9]{2}:[0-9]{2}$' && break; done; dico "3. il terminale si è sbloccato dopo altri $i secondi"; schermo deb 6; MAC 3. "Subito, sul Mac"
  DB 3. "Sulla Debian" 3; T send-keys -t deb "sudo regole prova" Enter; sleep 4; dico "3. regole prova dal terminale"; schermo deb 4; T send-keys -t deb "sudo regole tieni" Enter; sleep 3; MAC 3. "Sul Mac, subito"; }
p3bis() { dico "3. dopo i tre minuti"; local i; for i in $(seq 200); do ssh -o ConnectTimeout=3 remoto@192.168.56.30 true 2>/dev/null && break; sleep 1; done; echo "rientrato dopo $i giri"; schermo deb 5; MAC 3. "Sul Mac, subito"; T kill-server; }
p4() { DB 4. "Sulla Debian"; MAC 4. "Sul Mac"; AR 4. "Sulla Arch"; DB 4. "Sulla Debian" 2; }
p4b() { edita 1 sotto 'tcp dport 22' input; DB 4. "Sulla Debian" 3; AR 4. "Sulla Arch: e da"; edita 2 sotto 'ct state invalid' input; DB 4. "Sulla Debian" 4; AR 4. "Sulla Arch: e da" 2
  local r; for r in "3 sotto iifname.\"lo\"" "4 sotto icmp.type" "5 sotto udp.dport.53"; do set -- $r; edita $1 $2 "$3" input; DB 4. "Dopo ogni"; AR 4. "Dopo ogni riga, sulla Arch"; done; RY 4. "Dopo la terza"; }
# Review: lo studente che si ferma a pensare più di tre minuti prima del rinnovo. In funzione c'è il file salvato
p4tardi() { dico "4. più di tre minuti dopo l'ultima prova"; local i; for i in $(seq 50); do D 'systemctl is-active --quiet ritorno.timer' || break; sleep 4; done; AROOT 4. "Sulla Arch, da root (\`su -\`)"; DB 4. "Sulla Debian: che cosa ha visto"; dico "4. rilancio la prova"; D 'sudo regole prova'; }
p4b2() { AROOT 4. "Sulla Arch, da root (\`su -\`)"; DB 4. "Sulla Debian: che cosa ha visto"; }
p4c() { edita 6 sotto 'tcp dport 53' input; DB 4. "Sulla Debian" 6; AROOT 4. "Sulla Arch, da root" 2; DB 4. "Sulla Debian: e adesso"; flussi 4; MAC 4. "Sul Mac" 2; }
# rinnovo: solo il pezzo del DHCP del passo 4, a partire dallo «Stato finale» senza la regola della porta 67
rinnovo() { D 'sudo sed -i "/dport 67/d" /etc/nftables.nuovo; sudo regole prova'; AROOT 4. "Sulla Arch, da root (\`su -\`)"; DB 4. "Sulla Debian: che cosa ha visto"; edita 6 sotto 'tcp dport 53' input; DB 4. "Sulla Debian" 6; AROOT 4. "Sulla Arch, da root" 2; DB 4. "Sulla Debian: e adesso"; MAC 4. "Sul Mac" 2; flussi finale; }
p5() { edita 7 catena forward; DB 5. "Dopo ogni modifica"; AR 5. "Sulla Arch: le quattro"; DB 5. "Dopo ogni prova"
  local r i; for i in 1 2 3 4; do edita $((i+7)) sopra '^\t\tcounter$' forward; DB 5. "Dopo ogni modifica" | tail -1; r=$(b 5. "Sulla Arch: le quattro" | sed -n ${i}p); dico "Arch: $r"; A "$r" 2>&1 | tail -2; DB 5. "Dopo ogni prova"; done
  due 5. "Sulla Arch e sulla Rocky"; DB 5. "Sulla Debian"; }
p5b() { dico "editor: policy drop in forward"; D "sudo sed -i '/hook forward/s/policy accept/policy drop/' /etc/nftables.nuovo"; DB 5. "Sulla Debian" 2; due 5. "Sulla Arch e sulla Rocky" 2; MAC 5. "Sul Mac"; flussi 5; }
p6() { T kill-server 2>/dev/null; T new-session -d -s arch -x 160 -y 50 "ssh -t remoto@192.168.56.10"; sleep 4; scrivi arch "$(b 6. 'Sulla Arch, in un secondo')"; sleep 6; schermo arch 3; T send-keys -t arch "yes" Enter; sleep 5; T send-keys -t arch "remoto" Enter; sleep 5; schermo arch 6
  dico "editor: via la 22 da forward"; D "sudo sed -i '/daddr.*dport 22/d' /etc/nftables.nuovo"; DB 6. "Sulla Debian"; AR 6. "Sulla Arch: una"; scrivi arch uptime; sleep 3; dico "6. la sessione aperta: uptime"; schermo arch 4
  DB 6. "Sulla Debian" 2; scrivi arch uptime; sleep 5; dico "6. uptime dopo conntrack -D"; schermo arch 4; DB 6. "Sulla Debian: dove"
  DB 6. "Sulla Debian" 4; MAC 6. "Sul Mac"; sleep 3; T send-keys -t arch Enter; for i in $(seq 40); do sleep 1; [ "$(schermo arch 30 | grep -c 'load average')" -ge 2 ] && break; done; dico "6. la sessione si riprende dopo $i s"; schermo arch 6; scrivi arch exit; sleep 2; schermo arch 3; T kill-server; flussi 5; }
p7() { AROOT 7. "Sulla Arch, da root"; edita 12 sopra '^\t\tcounter$' forward; DB 7. "Sulla Debian"; AROOT 7. "Sulla Arch, da root" 2; edita 12 sopra '^\t\tcounter$' input; DB 7. "Sulla Debian: anche"; due 7. "Sulla Arch e sulla Rocky"; MAC 7. "Sul Mac"; flussi 7
  edita 13 sopra 'icmpx admin-prohibited' forward; DB 7. "Sulla Debian" 3; AROOT 7. "Sulla Arch, da root" 3; DB 7. "Sulla Debian: butta"; flussi 7; }
p8() { DB 8. "Sulla Debian: azzera"; AR 8. "Sulla Arch"; DB 8. "Sulla Debian" 2; { DB 8. "Sulla Debian" 3 > "$LOG/traccia" & }; sleep 7; AR 8. "Sulla Arch" 2; for i in $(seq 25); do sleep 1; pgrep -f 'bash /tmp/riq-' > /dev/null || break; done; cat "$LOG/traccia"; DB 8. "Sulla Debian: togli"; }
p9() { RY 9. "Sulla Rocky: guarda"; RY 9. "Sulla Rocky: una zona"; RY 9. "Sulla Rocky: arma"; MAC 9. "Sul Mac"; AR 9. "Sulla Arch"; RY 9. "Sulla Rocky" 4; flussi finale; }
p10() { MAC 10. "Sul Mac"; aspetta 10 20 30; sleep 8; DB 10. "Sulla Debian"; AR 10. "Sulla Arch"; RY 10. "Sulla Rocky"; MAC 10. "Sul Mac" 2; flussi finale; }
finale() { DB Stato 'Sulla Debian: `/etc'; DB Stato 'Sulla Debian: `/usr'; DB Stato "Sulla Debian: in prova"; MAC Stato "Sul Mac"; RY Stato "Sulla Rocky"; flussi finale; }
p_finale_router() { DB Stato 'Sulla Debian: `/etc'; DB Stato "Sulla Debian: in prova"; MAC Stato "Sul Mac"; }
guasto() { dico "Il guasto: Mac"; ./guasto.exp 08 remoto; }
sintomo() { AR "Il guasto" "Sulla Arch"; RY "Il guasto" "Sulla Rocky"; }
verifica() { AR "Il guasto" "Sulla Arch" 2; RY "Il guasto" "Sulla Rocky" 2; DB "Il guasto" "Sulla Debian"; }
resto() { DB Tornare "Sulla Debian e sulla"; RY Tornare "Sulla Debian e sulla"; }
fine() { MAC Tornare "Sul Mac"; }
rifare() { MAC Tornare "Sul Mac, a VM"; }
# riparti: il giro da capo dopo «rifare», senza rifare l'istantanea
riparti() { k rete-avvia > /dev/null; aspetta 10 20 30; sleep 10; due_prove; flussi 07; }
riavvia() { k rete-spegni > /dev/null; spente net-debian net-arch net-rocky; k rete-avvia > /dev/null; aspetta 10 20 30; sleep 8; }
for p in "$@"; do case $p in flussi:*) flussi "${p#*:}";; *) "$p";; esac; done
