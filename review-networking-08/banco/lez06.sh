#!/usr/bin/env bash
# La lezione 06 rifatta da studente: i comandi sono i blocchi ```sh del testo, letti da blocchi.py.
# lez06.sh <parte>...   parti: inizio p1 p2 p3 p4 p5 nomi p6 p7 riavvio p8 sintomo verifica stato rifare fine
# Durante ogni passo il router cattura la porta 53 (cattura/mostra): si vede chi ha chiesto e chi ha risposto.
cd "$(dirname "$0")"; . ./amb.sh; LOG=${LOG:-../log}; mkdir -p "$LOG"
L=${L:-$KIT/studio/lezioni/networking/06-dns.md}
b() { local n; n="$(./blocchi.py "$L" | awk -F' [|] ' -v s="$1" -v t="$2" -v n="${3:-1}" 'index($2,s)==1 && index($3,t)==1 && ++c==n {print $1+0}')"; [ -n "$n" ] || { echo "MANCA il blocco: $*" >&2; return 1; }; ./blocchi.py "$L" "$n"; }
dico() { printf '\n######## %s  [%s]\n' "$*" "$(date +%T)"; }
mac() { local r; while IFS= read -r r; do case "$r" in ssh\ *|'') continue ;; esac; echo "mac\$ $r"
  (cd "$KIT" && bash -c "$r" < /dev/null); case "$r" in *rete-spegni*) spente net-debian net-arch net-rocky;; esac; done <<< "$1"; }
cattura() { $S remoto@192.168.56.30 "$P"'sudo pkill -x tcpdump; sudo timeout 900 tcpdump -l -n -i any "port 53" 2>/dev/null' > "$LOG/cap" 2>/dev/null & sleep 2; }
# mostra: la cattura, senza il rumore di fondo (gli orologi delle VM che cercano i loro server NTP)
mostra() { sleep 1; $S remoto@192.168.56.30 "$P"'sudo pkill -INT -x tcpdump; true'; sleep 0.5; echo "---- porta 53, dal router"; grep -vE 'ntp\.org|ftp-master|10\.0\.2\.3\.53 > .*NXDomain|AAAA\? (.*debian.org|.*archlinux)' "$LOG/cap" | grep ' IP ' | cut -c1-210 | head -${1:-60}; }
inizio() {
  local v; for v in net-debian net-arch net-rocky net-arch2; do VBoxManage showvminfo $v --machinereadable | grep -q 'VMState="poweroff"' || { echo "$v non è spenta: la lezione parte a VM spente"; exit 1; }; done
  dico "Prima di cominciare: Mac"; mac "$(b Prima 'Sul Mac')"; aspetta 10 20 30
  dico "Prima di cominciare: Rocky, il sito"; R "$(b Prima 'Sulla Rocky')"
  dico "Prima di cominciare: Debian"; D "$(b Prima 'Sulla Debian')"
}
prova() { dico "Prima di cominciare: Debian, la prova"; D "$(b Prima 'Sulla Debian')"; }
p1() { dico "1: Debian, tcpdump"; D "$(b 1. 'Sulla Debian')" > "$LOG/cap1" 2>&1 & sleep 3; dico "1: Arch"; A "$(b 1. 'Sulla Arch')"; sleep 1; $S remoto@192.168.56.30 "$P"'sudo pkill -INT -x tcpdump; true'; sleep 1; grep -v ntp.org "$LOG/cap1" | cut -c1-200; }
p2() { cattura; dico "2: Rocky"; R "$(b 2. 'Sulla Rocky')"; dico "2: Arch"; A "$(b 2. 'Sulla Arch')"; dico "2: Rocky, tolta la riga"; R "$(b 2. 'Sulla Rocky: togli')"; mostra; }
p3() { local c; c="$(b 3. 'Sulla Debian')"; [ -z "$ALTRO_DNS" ] || c="${c/server=1.1.1.1/server=$ALTRO_DNS}"; dico "3: Debian ${ALTRO_DNS:+(server=$ALTRO_DNS, come dice il testo se la rete blocca 1.1.1.1)}"; D "$c"; cattura; dico "3: Arch"; A "$(b 3. 'Sulla Arch')"; mostra; }
p4() {
  cattura; dico "4: Debian"; D "$(b 4. 'Sulla Debian')"; dico "4: Arch"; A "$(b 4. 'Sulla Arch')"; mostra
  cattura; dico "4: Debian, stop"; D "$(b 4. 'Sulla Debian' 2)"; dico "4: Arch, server spento"; A "$(b 4. 'Sulla Arch' 2)"; mostra
  dico "4: Debian, start"; D "$(b 4. 'Sulla Debian: il')"; }
p5() {
  cattura; dico "5: Debian, a mano"; D "$(b 5. 'Sulla Debian: a')"; dico "5: Debian, davvero"; D "$(b 5. 'Sulla Debian: dove')"
  dico "5: Rocky"; R "$(b 5. 'Sulla Rocky')"; dico "5: Arch"; A "$(b 5. 'Sulla Arch')"; mostra; }
nomi() { local c; c="$(b 5. 'Sulla Arch, sulla')"; dico "5: nei due versi, Arch"; A "$c"; dico Debian; D "$c"; dico Rocky; R "$c"; }
p6() {
  cattura; dico "6: Arch, senza TTL"; A "$(b 6. 'Sulla Arch')"; mostra; dico "6: Debian, local-ttl"; D "$(b 6. 'Sulla Debian, in')"
  cattura; dico "6: Arch"; A "$(b 6. 'Sulla Arch' 2)"; dico "6: Rocky"; R "$(b 6. 'Sulla Rocky')"; mostra
  dico "6: Arch, i due TTL"; A "$(b 6. 'Sulla Arch' 3)"; }
ciclo() { local n=0 vecchio="$1"; while [ $n -lt 200 ]; do sleep 1; n=$((n+1)); tail -1 "$LOG/utente" | grep -q "$vecchio" && return; done; echo "MAI: $vecchio"; }
p7() {
  : > "$LOG/utente"; A "$(b 7. 'Sulla Arch, in')" >> "$LOG/utente" 2>&1 & local u=$!; sleep 6
  dico "7, di fretta: Debian"; D "$(b 7. 'Sulla Debian')"; dico "7, di fretta: Rocky"; R "$(b 7. 'Sulla Rocky')"; dico "7, di fretta: Arch"; A "$(b 7. 'Sulla Arch, nel')"
  ciclo '192.168.20.21 200'; echo "di fretta, l'utente:"; cut -d' ' -f3- "$LOG/utente" | uniq -c; grep -c ' 000' "$LOG/utente"; sed -n '1p;$p' "$LOG/utente"
  : > "$LOG/utente"; sleep 3
  dico "7, con metodo, 1: Rocky"; R "$(b 7. '1. ')"; dico "7, 2: Debian"; D "$(b 7. '2. ')"
  dico "7, 3: Arch"; A "$(b 7. '3. ')" > "$LOG/attesa" 2>&1 & local w=$! n=0; while [ $n -lt 160 ]; do n=$((n+1)); sleep 1; grep -qE '^sito[^ ]*[[:space:]][0-5][[:space:]]' "$LOG/attesa" && break; done; kill $w; cat "$LOG/attesa"
  dico "7, 4: Debian"; D "$(b 7. '4. ')"; ciclo '192.168.20.20 200'; date +%T; sleep 10
  dico "7, 5: Rocky"; R "$(b 7. '5. ')"; dico "7, 6: Debian"; D "$(b 7. '6. ')"; sleep 8
  echo "con metodo, l'utente:"; cut -d' ' -f3- "$LOG/utente" | uniq -c; kill $u; A 'pkill -f "[w]hile sleep 1"; true'
}
riavvio() { local c; dico "7, il riavvio: Mac"; mac "$(b 7. 'Sul Mac')"; aspetta 10 20 30; sleep 15; c="$(b 7. 'Sulla Arch, sulla')"; dico Arch; A "$c"; dico Debian; D "$c"; dico Rocky; R "$c"; c="$(b 7. 'Poi, sulla Arch')"; dico "Il sito, Arch"; A "$c"; dico "Il sito, Rocky"; R "$c"; }
p8() { cattura; dico "8: Arch"; A "$(b 8. 'Sulla Arch')"; mostra; }
sintomo() { dico "Guasto, il sintomo: Rocky"; R "$(b 'Il guasto' 'Sulla Rocky')"; dico "Guasto, il sintomo: Arch"; A "$(b 'Il guasto' 'Sulla Arch')"; }
verifica() { dico "Guasto, Verifica: Rocky"; R "$(b 'Il guasto' 'Sulla Rocky' 2)"; }
rifare() { dico "Rifare senza spegnere: Debian"; D "$(b Tornare 'Sulla Debian')"; dico Rocky; R "$(b Tornare 'Sulla Rocky')"; dico Arch; A "$(b Tornare 'Sulla Arch')"; }
# stato: ciò che deve valere alla fine della lezione e all'inizio della 07
stato() {
  dico "Stato: Debian"; D 'cat /etc/dnsmasq.d/lan.conf /etc/dnsmasq.d/nomi.conf; systemctl is-active dnsmasq nftables; tail -3 /etc/dhcpcd.conf; cat /etc/resolv.conf'
  dico "Stato: Rocky"; R 'nmcli -g ipv4.addresses,ipv4.gateway,ipv4.dns connection show srv; ip -4 -br addr show enp0s9; cat /etc/hosts /etc/resolv.conf; systemctl is-active sito firewalld; sudo firewall-cmd --list-services'
  dico "Stato: Arch"; A 'cat /etc/systemd/network/10-lan.network; ip -4 -br addr show enp0s9; resolvectl dns; cat /etc/hosts; curl -sS -m 5 http://sito.filiale.internal/'
}
fine() { dico "Fine: Mac"; mac "$(b 'Tornare' 'Sul Mac')"; }
for p in "$@"; do "$p"; done
