#!/usr/bin/env bash
# La lezione 05 rifatta da studente: i comandi sono i blocchi ```sh del testo, letti da blocchi.py.
# lez05.sh <parte>...   parti: prep inizio p1 p2 p2chi p3 p4 p5 p6 p7 riavvio guasto stato fine istantanee
cd "$(dirname "$0")"; . ./amb.sh
L=$KIT/studio/lezioni/networking/05-dhcp.md; PERC=$KIT/studio/lezioni/networking/00-percorso.md
# b <sezione> <titolo> [n]: il testo dell'n-esimo blocco di quella sezione con quel titolo (prefissi)
b() { ./blocchi.py "${F:-$L}" "$(./blocchi.py "${F:-$L}" | awk -F' [|] ' -v s="$1" -v t="$2" -v n="${3:-1}" 'index($2,s)==1 && index($3,t)==1 && ++c==n {print $1+0}')"; }
dico() { printf '\n######## %s  [%s]\n' "$*" "$(date +%T)"; }
# mac: le righe di un blocco del Mac, una alla volta. Le `ssh` interattive le fa il collaudo a parte;
# dopo rete-spegni si aspetta, come dice il testo, che siano tutte spente.
mac() { local r; while IFS= read -r r; do case "$r" in ssh\ *|'') continue ;; esac; echo "mac\$ $r"
  (cd "$KIT" && bash -c "$r" < /dev/null); case "$r" in *rete-spegni*) spente net-debian net-arch net-rocky; VBoxManage showvminfo net-arch2 >/dev/null 2>&1 && spente net-arch2;; esac; done <<< "$1"; }
fuori() { D 'sudo pkill -INT -x tcpdump; true' 2>/dev/null; sleep 1; }
prep() {
  local F=$PERC s="Il banco di lavoro"
  dico "00-percorso, passo 5"
  mac "$(b "$s" 'Sul Mac: crearla')"; mac "$(b "$s" 'Sul Mac: crearla' 2)"
  for i in $(seq 40); do ssh -o ConnectTimeout=12 -p 2240 remoto@127.0.0.1 true 2>/dev/null && break; sleep 1; done
  ssh -p 2240 root@127.0.0.1 "$(b "$s" 'Sulla `net-arch2`')"
  spente net-arch2; mac "$(b "$s" 'Sul Mac, quando')"
}
inizio() { dico "Prima di cominciare: Mac"; mac "$(b Prima 'Sul Mac')"; aspetta 10 30; dico Arch; A "$(b Prima 'Sulla Arch')"; }
p1() { dico "1: Debian"; D "$(b 1. 'Sulla Debian')"; }
p2() {
  dico "2: Debian, tcpdump"; D "$(b 2. 'Sulla Debian')" & sleep 3
  dico "2: Arch"; A "$(b 2. 'Sulla Arch')"; fuori
  dico "2: Debian, rilettura"; D "$(b 2. 'Sulla Debian, fermato')"
}
p2chi() {
  dico "2, chi risponde: Debian, tcpdump su enp0s8"; D "$(b 2. 'Sulla Debian, all')" > ../log/lez05-passo2-gestione.cap 2>&1 & sleep 3
  dico "2, chi risponde: Arch"; A "$(b 2. 'Sulla Arch: chi')"; fuori; cat ../log/lez05-passo2-gestione.cap
}
p3() {
  dico "3: Debian, tcpdump (resta acceso anche per il passo 4)"; D "$(b 3. 'Sulla Debian')" > ../log/lez05-passo3-4.cap 2>&1 &
  sleep 8; dico "3: Arch"; for i in 1 2 3 4; do A "$(b 3. 'Sulla Arch')"; sleep 20; done; cat ../log/lez05-passo3-4.cap
}
p4() {
  dico "4: Debian, stop"; D "$(b 4. 'Sulla Debian, in')"
  dico "4: Arch, fino alla scadenza"; A "$(b 4. 'Sulla Arch' | sed 's/^ip -4 -t monitor/timeout 135 &/')"
  dico "4: Arch, scaduta"; A "$(b 4. 'Sulla Arch' 2)"
  dico "4: Debian, start"; D "$(b 4. 'Sulla Debian: il')"; sleep 60; A "ip -4 addr show enp0s9"
  fuori; cat ../log/lez05-passo3-4.cap
}
p5() {
  dico "5: Arch, il ping che resta acceso"; A "$(b 5. 'Sulla Arch: ' | sed 's/^ping -D/timeout 500 ping -D/')" > ../log/lez05-passo5.ping 2>&1 &
  dico "5: Mac"; mac "$(b 5. 'Sul Mac')"; aspetta 40; date +%s.%N
  dico "5: net-arch2"; B "$(b 5. 'Sulla `net-arch2`')"; date +%s.%N
  dico "5: Debian"; D "$(b 5. 'Sulla Debian')"
  dico "5: Arch, secondo terminale"; A "$(b 5. 'Sulla Arch, senza')"
  sleep 20; A 'pkill -INT -x ping; true'; sleep 1; cat ../log/lez05-passo5.ping
}
p6() {
  dico "6: net-arch2"; B "$(b 6. 'Sulla `net-arch2`')"; sleep 5; aspetta 40
  dico "6: net-arch2, riavviata"; B "$(b 6. 'Sulla `net-arch2`' 2)"
  dico "6: Debian"; D "$(b 6. 'Sulla Debian')"
}
p7() {
  dico "7: net-arch2"; B "$(b 7. 'Sulla `net-arch2`')"; spente net-arch2
  dico "7: Debian"; D "$(b 7. 'Sulla Debian')"
  dico "7: Arch"; A "$(b 7. 'Sulla Arch')"
}
# p2arch: il solo riquadro del passo 2 sulla Arch; accendi2: net-arch2, come al passo 5 (li usa prepara-banco.sh)
accendi2() { mac "$(b 5. 'Sul Mac')"; aspetta 40; }
p2arch() { A "$(b 2. 'Sulla Arch')"; }
# p7mini: i riquadri del passo 7 sulla Debian e sulla Arch, senza net-arch2
p7mini() { D "$(b 7. 'Sulla Debian')"; A "$(b 7. 'Sulla Arch')"; }
riavvio() {
  dico "7, il riavvio: Mac"; mac "$(b 7. 'Sul Mac')"; aspetta 10 30
  dico "7, il riavvio: Debian"; D "$(b 7. 'Sulla Debian' 2)"
  dico "7, il riavvio: Arch"; A "$(b 7. 'Sulla Arch' 2)"
}
guasto() {
  dico "Guasto: Mac"; ./guasto.exp 05 remoto
  dico "Guasto, il sintomo: Arch"; A "$(b 'Il guasto' 'Sulla Arch')"
  dico "Guasto, il sintomo: Debian"; D "$(b 'Il guasto' 'Sulla Debian')"
}
# stato: ciò che deve valere alla fine della lezione e all'inizio della 06
stato() {
  dico "Stato: Arch"; A 'cat /etc/systemd/network/10-lan.network; ip -4 -br addr show enp0s9; ip route show default; curl -sS -m 5 -o /dev/null -w "%{http_code}\n" http://1.1.1.1; echo "codice $?"'
  dico "Stato: Debian"; D 'cat /etc/dnsmasq.d/lan.conf; systemctl is-active dnsmasq nftables; /usr/sbin/sysctl net.ipv4.ip_forward'
}
fine() { dico "Fine: Mac"; mac "$(b 'Tornare' 'Sul Mac')"; }
# istantanee: la fine della lezione passa anche da un'istantanea; poi inizio-05 riporta all'inizio
istantanee() {
  dico "Mac"; mac 'NOME=fine-05 make rete-istantanea'; mac "$(b 'Tornare' 'Sul Mac, a')"
  mac 'QUALI="net-debian net-arch" make rete-avvia'; aspetta 10 30; stato
  mac 'make rete-spegni'; mac 'NOME=fine-05 make rete-ripristina'
  mac 'make rete-avvia'; aspetta 10 30; stato; aspetta 20
  dico "le tre di sempre"; mac 'make rete-stato'; D 'ping -c 1 192.168.20.20 | tail -2'
  A 'ping -c 1 192.168.20.20 | tail -2'; mac 'make rete-spegni'
}
for p in "$@"; do "$p"; done
