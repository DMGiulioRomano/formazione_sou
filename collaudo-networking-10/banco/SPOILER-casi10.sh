#!/usr/bin/env bash
# SPOILER: contiene la causa e le riparazioni del guasto 10.
# SPOILER-casi10.sh <caso>...   per ogni caso: guasto, sintomo, riparazione, «Verifica» della lezione (che riavvia la Arch).
# giuste g1..g4: la Verifica deve accettarle; sbagliate s1..s5: deve bocciarle. Il caso dopo parte da come l'ha lasciato quello prima:
# il rilancio dello script deve bastare, o dire quale passo rifare (allora qui si rifà quello, e si rilancia).
cd "$(dirname "$0")"; . ./amb.sh; export KIT L; esito=0; T=$(mktemp -d); trap 'rm -rf $T' EXIT
dico() { printf '\n######## %s  [%s]\n' "$*" "$(date +%T)"; }
G() { ./guasto.exp 10 "${@:-remoto}" 2>&1 | tr -d '\r' | grep -vE '^spawn|^Password|^$|^make' | tail -3; }
F=/etc/dnsmasq.d/linea.conf; DL=fe80::a00:27ff:fe00:1e03
g1() { D "sudo rm $F; sudo systemctl restart dnsmasq"; }
g2() { D "sudo sed -i 's/^ra-param=.*/ra-param=enp0s9,0,1800/' $F; sudo systemctl restart dnsmasq"; }
g3() { D "sudo sed -i 's/^ra-param/#&/' $F; sudo systemctl restart dnsmasq"; }
g4() { D "sudo sed -i '/^ra-param/d' $F; echo ra-param=enp0s9,high,60,600 | sudo tee -a /etc/dnsmasq.d/ipv6.conf; sudo systemctl restart dnsmasq"; }
s1() { A "ip -6 route add default via $DL dev enp0s9"; }                                                  # rotta a mano, solo in funzione
s2() { A "printf '\n[Route]\nGateway=$DL\n' >> /etc/systemd/network/10-lan.network; networkctl reload; networkctl reconfigure enp0s9"; }   # scritta nel file della Arch
s3() { D "sudo rm $F"; }                                                                                  # file giusto, servizio non riavviato
s4() { D "sudo sed -i '/net-rocky.*:/d' /etc/dnsmasq.d/ipv6.conf; sudo systemctl restart dnsmasq"; }       # via il record AAAA
s5() { D "sudo sed -i 's/policy drop/policy accept/; /reject/d' /etc/nftables.conf; sudo nft -f /etc/nftables.conf"; }   # firewall aperto
# ciò che il messaggio dello script chiede di rifare, dopo una riparazione sbagliata
rifai() { case $1 in
  *'passo 6'*) D ". ~/prefisso; echo \"host-record=net-rocky.filiale.internal,\$P:20::20\" | sudo tee -a /etc/dnsmasq.d/ipv6.conf; sudo systemctl restart dnsmasq";;
  *'file di enp0s9'*) A "sed -i '/^\[Route\]/,\$d' /etc/systemd/network/10-lan.network; cat /etc/systemd/network/10-lan.network; reboot"; sleep 8; aspetta 10; sleep 10;;
  *) echo "niente da rifare per: $1"; return 1;; esac; }
sintomo() { ./lez10.sh sintomo > $T/s; cat $T/s | tail -5; grep -q '^Sito della filiale' $T/s && grep -qE 'curl: \(7\) .*after [0-9]{1,3} ms' $T/s && grep -q '^codice 7' $T/s && A 'ip -6 -o addr show dev enp0s9 scope global | grep -q " fd"; ' && R 'ip -6 route show default | grep -q "proto ra"' && echo "sintomo: quello della lezione" || { echo "SINTOMO DIVERSO"; esito=1; }; }
# la «Verifica» della lezione, letta come la leggerebbe lo studente
giudica() { ./lez10.sh verifica > $T/v; grep -v '^$' $T/v; local male=0
  grep -qE '^default (nhid [0-9]+ )?via fe80.*proto ra' $T/v || { echo "  niente default con proto ra"; male=1; }; grep -qE '^default.*proto (static|boot)|^default (nhid [0-9]+ )?via [^ ]* dev enp0s9 metric 1024' $T/v && { echo "  una default non da annuncio"; male=1; }
  awk '/^ping|^Rocky|^router/ {n++} END {exit n!=6}' $T/v || male=1; for r in 'ping router *riuscita *riuscita' 'ping Rocky *riuscita *riuscita' 'Rocky, 80 sito *riuscita *riuscita' 'Rocky, 22 SSH *riuscita *riuscita' 'Rocky, 8080 *irraggiungibile *irraggiungibile' 'router, 22 SSH *irraggiungibile *irraggiungibile'; do grep -q "^$r" $T/v || { echo "  manca: $r"; male=1; }; done; return $male; }
for c in "$@"; do dico "caso $c: guasto"; m=$(G); echo "$m"; case "$m" in *'guasto pronto.'*) ;; *) dico "caso $c: si rifà ciò che chiede"; rifai "$m" && m=$(G) && echo "$m"; case "$m" in *'guasto pronto.'*) ;; *) echo "ESITO $c: IL GUASTO NON RIPARTE"; esito=1; continue;; esac;; esac
  sintomo; dico "caso $c: riparazione"; "$c"; sleep 6; p=; if [ $c = s3 ]; then A 'curl -6 -s -m 5 http://sito.filiale.internal/' | grep -q Sito || p=bocciata; fi
  dico "caso $c: verifica"; if giudica; then e=accettata; else e=bocciata; fi; [ -z "$p" ] || { echo "(subito dopo: curl -6 fallisce; dopo il riavvio della sola Arch: $e)"; }
  case $c:$e in g*:accettata | s*:bocciata) echo "ESITO $c: $e, come deve";; *) echo "ESITO $c: $e, E NON DEVE"; esito=1;; esac
done; exit $esito
