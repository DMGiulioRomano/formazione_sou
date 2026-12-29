#!/usr/bin/env bash
# La lezione 07 rifatta da studente: i comandi sono i blocchi ```sh del testo, letti da blocchi.py.
# lez07.sh <parte>...   parti: inizio p1 p2 p3 p4 p5 riavvio p6 p7 p8 toglibacheca sintomo verifica stato fine
# Le catture sono quelle che la lezione fa accendere sulla Debian: cattura <blocco>, poi mostra.
# Sulla Arch lancia remoto, non root: la lezione dice che non serve.
cd "$(dirname "$0")"; . ./amb.sh; LOG=${LOG:-../log}; mkdir -p "$LOG"
L=${L:-$KIT/studio/lezioni/networking/07-porte-tcp-udp.md}
b() { local n; n="$(./blocchi.py "$L" | awk -F' [|] ' -v s="$1" -v t="$2" -v n="${3:-1}" 'index($2,s)==1 && index($3,t)==1 && ++c==n {print $1+0}')"; [ -n "$n" ] || { echo "MANCA il blocco: $*" >&2; return 1; }; ./blocchi.py "$L" "$n"; }
dico() { printf '\n######## %s  [%s]\n' "$*" "$(date +%T)"; }
U() { $S remoto@192.168.56.10 "export LC_ALL=C.UTF-8
$*"; }
mac() { local r; while IFS= read -r r; do case "$r" in ssh\ *|'') continue ;; esac; echo "mac\$ $r"
  (cd "$KIT" && bash -c "$r" < /dev/null); case "$r" in *rete-spegni*) spente net-debian net-arch net-rocky;; esac; done <<< "$1"; }
cattura() { ferma; $S remoto@192.168.56.30 "$P${1/sudo tcpdump/sudo tcpdump -l}" > "$LOG/cap" 2>/dev/null & sleep 3; }
ferma() { $S remoto@192.168.56.30 "$P"'sudo pkill -INT -x tcpdump; true' 2> /dev/null; }
mostra() { sleep 1.5; ferma; sleep 0.5; echo "---- tcpdump sulla Debian"; grep -vE 'ntp|\.123[ :]|\.123:' "$LOG/cap" | grep ' IP ' | cut -c1-230 | head -${1:-60}; }
prove() { dico "5, prova: Rocky"; R "$(b 5. 'Prova, sulla Rocky')"; dico "5, prova: Arch"; U "$(b 5. 'Prova, sulla Arch')"; dico "5, prova: Mac"; mac "$(b 5. 'Prova, sul Mac')"; }
inizio() {
  local v; for v in net-debian net-arch net-rocky net-arch2; do VBoxManage showvminfo $v --machinereadable | grep -q 'VMState="poweroff"' || { echo "$v non è spenta: la lezione parte a VM spente"; exit 1; }; done
  dico "Prima di cominciare: Mac"; mac "$(b Prima 'Sul Mac')"; aspetta 10 20 30; sleep 5
  bacheca; }
bacheca() { dico "Prima di cominciare: Rocky, la bacheca"; R "$(b Prima 'Sulla Rocky')"; }
p1() { dico "1: Rocky"; R "$(b 1. 'Sulla Rocky')"; }
p2() { cattura "$(b 2. 'Sulla Debian')"; dico "2: Arch"; U "$(b 2. 'Sulla Arch')"; mostra; }
p3() { cattura "$(b 2. 'Sulla Debian')"; dico "3: Arch"; U "$(b 3. 'Sulla Arch')"; mostra; dico "3: Rocky, apri la porta"; R "$(b 3. 'Sulla Rocky')"; }
p4() { cattura "$(b 2. 'Sulla Debian')"; dico "4: Arch"; U "$(b 4. 'Sulla Arch')"; mostra
  dico "4: Rocky, ferma il sito"; R "$(b 4. 'Sulla Rocky: ferma')"; cattura "$(b 2. 'Sulla Debian')"; dico "4: Arch"; U "$(b 4. 'Sulla Arch' 2)"; mostra; dico "4: Rocky, riaccendi"; R "$(b 4. 'Sulla Rocky: ria')"; }
p5() { prove; dico "5: Rocky, restart e basta"; R "$(b 5. 'Sulla Rocky: `192')"; dico "5: Rocky, daemon-reload"; R "$(b 5. 'Sulla Rocky: ora')"; prove
  dico "5: Rocky, 0.0.0.0"; R "$(b 5. 'Sulla Rocky: `0.0')"; prove; dico "5: Rocky, una porta un socket"; R "$(b 5. 'Sulla Rocky' 4)"; }
riavvio() { dico "5, riavvio: Rocky, prima"; R "$(b 5. 'Sulla Rocky' 5)"; dico "5, riavvio: Mac"; mac "$(b 5. 'Sul Mac')"; aspetta 10 20 30; sleep 15
  dico "5: Arch, dopo il riavvio"; U "$(b 5. 'Sulla Arch, dopo')"; dico "5: Rocky, enable e riavvio"; R "$(b 5. 'Sulla Rocky: perch')"; sleep 10; aspetta 20; sleep 15
  dico "5: dopo il secondo riavvio, Rocky"; R "$(b 5. 'Sulla Rocky, dopo')"; prove; }
p6() { dico "6: com'è quando funziona"; cattura "$(b 6. 'Sulla Debian, nel primo')"; U "$(b 6. 'Sulla Arch: com')"; mostra; buco; muto; }
buco() { cattura "$(b 6. 'Sulla Debian, nel primo')"; dico "6: Debian, buco nero"; D "$(b 6. 'Sulla Debian, nel secondo terminale: il')"; dico "6: Arch"; U "$(b 6. 'Sulla Arch' 2)"; dico "6: Mac"; mac "$(b 6. 'Sul Mac')"; mostra
  dico "6: Debian, via il buco nero"; D "$(b 6. 'Sulla Debian, nel secondo' 2)"; dico "6: Arch"; U "$(b 6. 'Sulla Arch' 3)"; }
muto() { cattura "$(b 6. 'Sulla Debian, nel primo')"; dico "6: Rocky, congela"; R "$(b 6. 'Sulla Rocky: congela')"; dico "6: Arch"; U "$(b 6. 'Sulla Arch' 4)"; dico "6: Rocky, scongela"; R "$(b 6. 'Sulla Rocky: guarda')"; mostra; }
p7() { cattura "$(b 7. 'Sulla Debian, nel primo')"; dico "7: Arch"; U "$(b 7. 'Sulla Arch')"; mostra; }
perso() { dico "7: Debian, buco nero"; D "$(b 7. 'Sulla Debian, nel secondo')"; cattura "$(b 7. 'Sulla Debian, nel primo')"; dico "7: Arch"; U "$(b 7. 'Sulla Arch' 2)"; mostra; dico "7: Debian, via"; D "$(b 7. 'Sulla Debian, nel secondo' 2)"
  cattura "$(b 7. 'Sulla Debian, nel primo')"; dico "7: Arch, di nuovo"; U "$(b 7. 'Sulla Arch' 3)"; mostra; }
p8() { dico "8.1"; R "$(b 8. '1. ')"; dico "8.2"; R "$(b 8. '2. ')"; dico "8.3"; R "$(b 8. '3. ')"; dico "8.4 (e intanto 8.5)"; D "$(b 8. '4. ')" > "$LOG/cap8" 2>&1 & sleep 5; dico "8.5"; U "$(b 8. '5. ')"; wait $!; echo "---- 8.4"; grep -v 'verbose\|listening' "$LOG/cap8" | cut -c1-200; }
toglibacheca() { dico "8: la bacheca se ne va"; R "$(b 8. 'Sulla Rocky')"; }
sintomo() { cattura "$(b 6. 'Sulla Debian, nel primo')"; dico "Guasto, il sintomo: Arch"; U "$(b 'Il guasto' 'Sulla Arch')"; mostra; dico "Guasto, il sintomo: Rocky"; R "$(b 'Il guasto' 'Sulla Rocky')"; }
verifica() { dico "Guasto, Verifica: Arch"; U "$(b 'Il guasto' 'Sulla Arch' 2)"; dico "Guasto, Verifica: Rocky"; R "$(b 'Il guasto' 'Sulla Rocky' 2)"; }
rimasto() { local c; c="$(b Tornare 'Sulla Debian')"; dico "È rimasto qualcosa? Debian"; D "$c"; dico Rocky; R "$c"; }
# stato: la fine della 07 deve essere la fine della 06, parola per parola
stato() { dico "Stato"; R 'cat /etc/systemd/system/sito.service; ls /etc/systemd/system/*.service; ls /srv; sudo ss -Htlnp "sport = :80 or sport = :8080" | tr -s " "; systemctl is-enabled sito firewalld; sudo firewall-cmd --list-services; sudo firewall-cmd --permanent --list-services; echo "porte: [$(sudo firewall-cmd --list-ports)] [$(sudo firewall-cmd --permanent --list-ports)]"; systemctl --failed --no-legend'
  D 'cat /etc/dnsmasq.d/*.conf | md5sum; ip route'; U 'cat /etc/systemd/network/*.network | md5sum; for n in net-arch net-debian net-rocky sito; do getent hosts $n.filiale.internal; done; curl -sS -m 5 http://sito.filiale.internal/'; }
fine() { dico "Fine: Mac"; mac "$(b 'Tornare' 'Sul Mac')"; }
for p in "$@"; do "$p"; done
