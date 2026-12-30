#!/usr/bin/env bash
# flussi.sh <fase>: ogni flusso dell'inventario della lezione 08, permesso e vietato, da ogni macchina, contro l'esito atteso.
#   07       il banco alla fine della lezione 07: aperto
#   4        passo 4: input chiusa in silenzio, forward aperta
#   5        passo 5: anche forward chiusa in silenzio
#   7        passo 7: dentro si rifiuta
#   finale   passo 9 e «Stato finale»: anche la Rocky ha la zona gestione
# Esce 0 se ogni riga è quella attesa. Le prove vanno in parallelo dentro ogni macchina: circa 20 secondi.
cd "$(dirname "$0")"; . ./amb.sh; fase=${1:?fase}; t=$(mktemp -d); trap 'rm -rf $t; ip route del 192.168.10.0/24 via 192.168.56.30 2>/dev/null' EXIT
# Le stesse funzioni in ogni macchina: ogni prova è un processo, l'uscita è «nome esito»
F='porta(){ o=$(ncat -z -v -w 4 "$2" "$3" 2>&1 </dev/null); case "$o" in *Connected*) e=riuscita;; *refused*) e=rifiutata;; *"No route"*) e=irraggiungibile;; *TIMEOUT*) e=scaduta;; *) e="?${o##*Ncat: }";; esac; echo "$1 $e"; }
si(){ n=$1; shift; if "$@" >/dev/null 2>&1; then e=riuscita; else e=muta; fi; echo "$n $e"; }
udp(){ for i in 1 2; do o=$( (echo ciao; sleep 3) | ncat -v -u "$2" "$3" 2>&1); case "$o" in *refused*) e=rifiutata;; *"No route"*) e=irraggiungibile;; *) e=muta;; esac; [ $e = muta ] || break; done; echo "$1 $e"; }
nome(){ dig "$@" +short +tries=1 +time=3 sito.filiale.internal | grep -qx 192.168.20.20; }
sito(){ [ "$(curl -s -m 5 "$1")" = "Sito della filiale" ]; }
esterno(){ dig @1.1.1.1 +short +tries=2 +time=3 example.com | grep -q .; }
'
# Le prove UDP per prime: il kernel limita gli ICMP di errore verso uno stesso indirizzo, e UDP non rispedisce come TCP. «muta» solo dopo due tentativi
$S root@192.168.56.10 "$F"'
udp rocky-udp-5000 192.168.20.20 5000 & udp router-udp-5000 192.168.10.1 5000 & wait
si dns-udp nome @192.168.10.1 & si dns-tcp nome +tcp @192.168.10.1 & si dns-altro-indirizzo nome @192.168.20.1 &
si ping-router ping -c 1 -W 3 192.168.10.1 & si ping-router-srv ping -c 1 -W 3 192.168.20.1 & si ping-rocky ping -c 1 -W 3 192.168.20.20 & si ping-internet ping -c 1 -W 3 1.1.1.1 &
porta internet-80 1.1.1.1 80 & si dns-internet esterno & si sito-per-nome sito http://sito.filiale.internal/ & porta rocky-22 192.168.20.20 22 & porta rocky-80 192.168.20.20 80 &
porta rocky-8080 192.168.20.20 8080 & porta rocky-9090 192.168.20.20 9090 &
porta router-22 192.168.10.1 22 & porta router-22-srv 192.168.20.1 22 & porta router-8080 192.168.10.1 8080 &
porta rocky-gestione-80 192.168.56.20 80 & wait' > $t/arch 2>&1 &
R "$F"'
udp router-dhcp 192.168.20.1 67 & wait
si dns-udp nome @192.168.20.1 & si dns-tcp nome +tcp @192.168.20.1 & si ping-router ping -c 1 -W 3 192.168.20.1 & si ping-arch ping -c 1 -W 3 192.168.10.10 & si ping-internet ping -c 1 -W 3 1.1.1.1 &
porta internet-80 1.1.1.1 80 & porta arch-22 192.168.10.10 22 & porta router-22 192.168.20.1 22 & porta router-22-lan 192.168.10.1 22 & porta arch-8080 192.168.10.10 8080 & wait' > $t/rocky 2>&1 &
D "$F"'
si dns-internet esterno & si lo-dns nome @127.0.0.1 & si lo-getent getent hosts sito.filiale.internal & si ping-internet ping -c 1 -W 3 1.1.1.1 & porta internet-80 1.1.1.1 80 &
porta rocky-80 192.168.20.20 80 & porta rocky-22 192.168.20.20 22 & porta arch-22 192.168.10.10 22 & si ping-arch ping -c 1 -W 3 192.168.10.10 & wait' > $t/router 2>&1 &
{ si() { local n=$1; shift; if "$@" > /dev/null 2>&1; then echo "$n riuscita"; else echo "$n chiusa"; fi; }
  ip route replace 192.168.10.0/24 via 192.168.56.30
  si ssh-router ssh -o ConnectTimeout=8 remoto@192.168.56.30 true & si ssh-arch ssh -o ConnectTimeout=8 remoto@192.168.56.10 true & si ssh-rocky ssh -o ConnectTimeout=8 remoto@192.168.56.20 true &
  si internet-ssh-router ssh -o ConnectTimeout=8 -p 2230 remoto@127.0.0.1 true & si sito-da-gestione curl -s --noproxy '*' -m 5 http://192.168.56.20/ & si ping-router ping -c 1 -W 3 192.168.56.30 &
  si rocky-9090-gestione ncat -z -w 4 192.168.56.20 9090 & si gestione-verso-lan ncat -z -w 4 192.168.10.10 22 & wait; } > $t/mac 2>/dev/null &
wait
# Il rinnovo del DHCP, per ultimo: la conferma deve comparire nel registro del server
da=$($S remoto@192.168.56.30 'date "+%F %T"'); $S root@192.168.56.10 'networkctl renew enp0s9'; sleep 4
n=$(D "sudo journalctl -u dnsmasq --since '$da' --no-pager | grep -c 'DHCPACK(enp0s9) 192.168.10.10'"); [ "$n" -ge 1 ] && echo "dhcp-rinnovo riuscita" >> $t/arch || echo "dhcp-rinnovo muta" >> $t/arch
python3 - "$fase" $t <<'P'
import sys
fase,t=sys.argv[1:]; i={"07":0,"4":1,"5":2,"7":3,"finale":4}[fase]
ok="riuscita"; s="scaduta"; x="irraggiungibile"; m="muta"; r="rifiutata"
sempre=lambda *n:{k:[ok]*5 for k in n}
att={
"arch":{**sempre("dns-udp","dns-tcp","dns-altro-indirizzo","ping-router","ping-router-srv","ping-rocky","ping-internet","internet-80","dns-internet","sito-per-nome","rocky-22","rocky-80","dhcp-rinnovo"),
  "rocky-8080":[x,x,s,x,x],"rocky-9090":[r,r,s,x,x],"rocky-udp-5000":[x,x,m,x,x],"router-22":[ok,s,s,x,x],"router-22-srv":[ok,s,s,x,x],"router-8080":[r,s,s,x,x],"router-udp-5000":[r,m,m,x,x],
  "rocky-gestione-80":[ok,ok,ok,ok,x]},
"rocky":{**sempre("dns-udp","dns-tcp","ping-router","ping-arch","ping-internet","internet-80"),"arch-22":[ok,ok,s,x,x],"router-22":[ok,s,s,x,x],"router-22-lan":[ok,s,s,x,x],"arch-8080":[r,r,s,x,x],"router-dhcp":[r,m,m,x,x]},
"router":sempre("dns-internet","lo-dns","lo-getent","ping-internet","internet-80","rocky-80","rocky-22","arch-22","ping-arch"),
"mac":{**sempre("ssh-router","ssh-arch","ssh-rocky","ping-router"),"internet-ssh-router":[ok]+["chiusa"]*4,"sito-da-gestione":[ok]*4+["chiusa"],"rocky-9090-gestione":["chiusa"]*5,"gestione-verso-lan":[ok,ok,"chiusa","chiusa","chiusa"]}}
male=tot=0
for q,a in att.items():
    v=dict(l.split(None,1) for l in open(f"{t}/{q}").read().splitlines() if " " in l)
    for n,e in a.items():
        tot+=1; c=v.get(n,"nessun esito").strip(); g=c==e[i]; male+=not g
        print(f"{'ok ' if g else 'NO '} {q:7} {n:22} {c}"+("" if g else f"   (atteso {e[i]})"))
print(f"flussi, fase {fase}: {tot-male} su {tot}"); sys.exit(male>0)
P
