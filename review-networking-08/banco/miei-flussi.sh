#!/usr/bin/env bash
# miei-flussi.sh [07|4|5|7|08]: i flussi della review, scritti dall'inventario della lezione e dalla issue #13 PRIMA di leggere
# flussi.sh dell'autore. Una riga per flusso: origine | descrizione | atteso | trovato. Predefinito 08 (stato finale).
# 07: router senza filtro; 4, 5 e 7: alla fine di quei passi; 08: stato finale. Le quattro origini girano insieme: circa un minuto.
cd "$(dirname "$0")"; . ./amb.sh; fase=${1:-08}; T=$(mktemp -d)
# dentro ogni macchina: t = TCP, u = UDP (errore ICMP o silenzio), p = ping, n = nome
comune='export LC_ALL=C; r(){ printf "%s|%s|%s\n" "$1" "$2" "$3"; }
t(){ case "$(ncat -z -v -w 5 "$3" "$4" 2>&1 </dev/null)" in *Connected*) e=riuscita;; *refused*) e=rifiutata;; *"No route"*) e=irraggiungibile;; *TIMEOUT*) e=scaduta;; *) e="?";; esac; r "$1" "$2" $e; }
u(){ e=silenzio; for i in 1 2 3; do case "$( (echo; sleep 1.5) | ncat -v -u "$3" "$4" 2>&1)" in *refused*) e=rifiutata;; *"No route"*) e=irraggiungibile;; esac; [ $e = silenzio ] || break; done; r "$1" "$2" $e; }
p(){ if ping -c 2 -W 3 "$3" >/dev/null 2>&1; then e=riuscita; else e=persa; fi; r "$1" "$2" $e; }
n(){ d="$1"; a="$2"; shift 2; if dig "$@" +short +tries=2 +time=3 sito.filiale.internal 2>/dev/null | grep -qx 192.168.20.20; then e=riuscita; else e=persa; fi; r "$d" "$a" $e; }
'
# x <esito alla 07> <dove si chiude> [u]: l'esito atteso nella fase scelta. Dove: in = input del router (passo 4, in silenzio,
# dal 7 con un errore), fo = forward (passo 5, poi 7), ge = input del router da gestione o da internet (passo 4, sempre in
# silenzio), gf = forward da gestione (passo 5, sempre in silenzio), ro = la Rocky (passo 9). u = UDP, dove il silenzio si chiama così
x() { local z=scaduta; [ "$3" = u ] && z=silenzio; case "$2/$fase" in */07|fo/4|gf/4|ro/[457]) echo "$1";; in/[45]|fo/5|ge/*|gf/*) echo $z;; *) echo irraggiungibile;; esac; }
I=irraggiungibile
mac() { eval "$comune"; 
  for h in 30 10 20; do t "ssh verso .$h" riuscita 192.168.56.$h 22; p "ping .$h" riuscita 192.168.56.$h; done
  t 'router, 53 TCP' "$(x rifiutata ge)" 192.168.56.30 53; t 'router, 80' "$(x rifiutata ge)" 192.168.56.30 80
  t 'Rocky, 80 dalla gestione' "$(x riuscita ro)" 192.168.56.20 80; t 'Rocky, 9090 cockpit' "$(x rifiutata ro)" 192.168.56.20 9090; t 'Rocky, 8080' $I 192.168.56.20 8080
  e=chiusa; timeout 12 ssh -p 2230 -o ConnectTimeout=8 remoto@127.0.0.1 true 2>/dev/null && e=riuscita; r 'porta 2230, internet verso la 22' "$([ $fase = 07 ] && echo riuscita || echo chiusa)" $e
  ip route add 192.168.20.0/24 via 192.168.56.30 2>/dev/null   # la gestione che prova ad attraversare il router: scade anche senza filtro, la Rocky la scarta (rp_filter: arriva da enp0s9, risponderebbe da enp0s8)
  t 'gestione attraverso il router, Rocky 80' scaduta 192.168.20.20 80; t 'gestione attraverso il router, Rocky 22' scaduta 192.168.20.20 22
  ip route del 192.168.20.0/24 via 192.168.56.30; }
arch="$comune"'
n "DNS UDP" riuscita @192.168.10.1; n "DNS TCP" riuscita +tcp @192.168.10.1; n "DNS UDP, altro indirizzo del router" riuscita @192.168.20.1
p "ping router" riuscita 192.168.10.1; p "ping router, altro indirizzo" riuscita 192.168.20.1; p "ping Rocky" riuscita 192.168.20.20; p "ping internet" riuscita 1.1.1.1
t "router 22" '"$(x riuscita in)"' 192.168.10.1 22; t "router 22, altro indirizzo" '"$(x riuscita in)"' 192.168.20.1 22; t "router 22, indirizzo NAT" '"$(x riuscita in)"' 10.0.2.15 22
t "router 80" '"$(x rifiutata in)"' 192.168.10.1 80; u "router UDP 5000" '"$(x rifiutata in u)"' 192.168.10.1 5000; u "router UDP 67" silenzio 192.168.10.1 67
t "Rocky 80" riuscita 192.168.20.20 80; t "Rocky 22" riuscita 192.168.20.20 22; t "Rocky 443" '"$(x irraggiungibile fo)"' 192.168.20.20 443; t "Rocky 8080" '"$(x irraggiungibile fo)"' 192.168.20.20 8080; t "Rocky 9090" '"$(x rifiutata fo)"' 192.168.20.20 9090; u "Rocky UDP 5000" '"$(x irraggiungibile fo u)"' 192.168.20.20 5000
t "internet 80" riuscita 1.1.1.1 80; t "internet 443 (il banco non ascolta)" rifiutata 1.1.1.1 443; u "internet UDP 53" silenzio 1.1.1.1 53
t "Rocky 80 dalla gestione" '"$(x riuscita ro)"' 192.168.56.20 80
e=no; [ "$(curl -s -m 8 http://sito.filiale.internal/)" = "Sito della filiale" ] && e=riuscita; r "il sito per nome" riuscita $e
e=no; ip -4 -br addr show enp0s9 | grep -qw 192.168.10.10/24 && e=riuscita; r "indirizzo dal DHCP" riuscita $e'
rocky="$comune"'
n "DNS UDP" riuscita @192.168.20.1; n "DNS TCP" riuscita +tcp @192.168.20.1
p "ping router" riuscita 192.168.20.1; p "ping Arch" riuscita 192.168.10.10; p "ping internet" riuscita 1.1.1.1
t "Arch 22" '"$(x riuscita fo)"' 192.168.10.10 22; t "Arch 80" '"$(x rifiutata fo)"' 192.168.10.10 80; u "Arch UDP 5000" '"$(x rifiutata fo u)"' 192.168.10.10 5000
t "router 22" '"$(x riuscita in)"' 192.168.20.1 22; t "router 22, altro indirizzo" '"$(x riuscita in)"' 192.168.10.1 22; u "router UDP 67, da srv" '"$(x rifiutata in u)"' 192.168.20.1 67; u "router UDP 5000" '"$(x rifiutata in u)"' 192.168.20.1 5000
t "internet 80" riuscita 1.1.1.1 80; u "internet UDP 53" silenzio 1.1.1.1 53'
deb="$comune"'
p "ping internet" riuscita 1.1.1.1; p "ping Arch" riuscita 192.168.10.10; p "ping Rocky" riuscita 192.168.20.20
t "internet 80" riuscita 1.1.1.1 80; t "Rocky 80" riuscita 192.168.20.20 80; t "Rocky 22" riuscita 192.168.20.20 22; t "Arch 22" riuscita 192.168.10.10 22
e=no; dig +short +time=5 @1.1.1.1 example.com | grep -q . && e=riuscita; r "DNS verso 1.1.1.1" riuscita $e
e=no; getent hosts sito.filiale.internal | grep -q 192.168.20.20 && e=riuscita; r "i propri nomi, da lo" riuscita $e
e=no; /usr/sbin/ip -4 -br addr show enp0s3 | grep -q "10.0.2.15/24" && e=riuscita; r "indirizzo di enp0s3" riuscita $e'
mac > $T/Mac 2>&1 & $S remoto@192.168.56.10 "$arch" > $T/Arch 2>&1 & $S remoto@192.168.56.20 "$rocky" > $T/Rocky 2>&1 & $S remoto@192.168.56.30 "$deb" > $T/Debian 2>&1 & wait
if [ -z "$SENZA_DHCP" ]; then   # il rinnovo: il registro di dnsmasq deve avere un ACK nuovo
  da=$($S remoto@192.168.56.30 'date "+%F %T"'); $S root@192.168.56.10 'networkctl renew enp0s9' 2>/dev/null; sleep 8
  e=no; D "sudo journalctl -u dnsmasq --since '$da' --no-pager" 2>/dev/null | grep -q DHCPACK && e=riuscita; echo "rinnovo del DHCP|riuscita|$e" >> $T/Arch
fi
tot=0; no=0; for o in Mac Arch Rocky Debian; do while IFS='|' read -r d a e; do [ -n "$a" ] || { echo "?? $o: $d"; continue; }; tot=$((tot+1)); if [ "$a" = "$e" ]; then s=ok; else s=DIVERSO; no=$((no+1)); fi; printf '%-7s %-7s %-42s atteso %-16s trovato %s\n' $s $o "$d" "$a" "$e"; done < $T/$o; done
echo "flussi della review, fase $fase: $((tot-no)) su $tot"; rm -r "$T"; [ $no = 0 ]
