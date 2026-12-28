#!/usr/bin/env bash
# Dalla fine della lezione, a guasto riparato: spegni, istantanea dello stato finale, ritorno a inizio-06 (comando della lezione),
# controllo che sia la fine della 05; poi l'istantanea dello stato finale, ripresa e riaccesa, con i controlli del passo 7.
cd "$(dirname "$0")"; . ./amb.sh
dico() { printf '\n######## %s  [%s]\n' "$*" "$(date +%T)"; }
ferme() { spente net-debian net-arch net-rocky; [ -z "$(VBoxManage list runningvms)" ] || { VBoxManage list runningvms; echo "VM ancora accese"; exit 1; }; }
L=$KIT/studio/lezioni/networking/06-dns.md
blocco() { ./blocchi.py "$L" "$(./blocchi.py "$L" | awk -F' [|] ' -v s="$1" -v t="$2" 'index($2,s)==1 && index($3,t)==1 {print $1+0; exit}')"; }
./lez06.sh fine; ferme
[ -n "$GIA_FATTA" ] || { dico "istantanea dello stato finale"; NOME=inizio-07 k rete-istantanea | tail -1; }
T="$(blocco Tornare 'Sul Mac, a VM')"; dico "Tornare: $T"; (cd "$KIT" && bash -c "$T" < /dev/null) | grep -v "^0%"
k rete-avvia > /dev/null; aspetta 10 20 30; sleep 10
dico "inizio-06: è la fine della 05?"
D 'cat /etc/dnsmasq.d/lan.conf; ls /etc/dnsmasq.d; tail -2 /etc/dhcpcd.conf; cat /etc/resolv.conf'
R 'nmcli -g ipv4.dns connection show srv; systemctl is-enabled sito; cat /etc/resolv.conf'
A 'resolvectl dns; getent hosts sito.filiale.internal; echo "codice $?"'
k rete-spegni; ferme
dico "lo stato finale, da un'istantanea"; NOME=inizio-07 k rete-ripristina | grep -v '^0%'; k rete-avvia > /dev/null; aspetta 10 20 30; sleep 15
./lez06.sh nomi stato
