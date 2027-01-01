#!/usr/bin/env bash
# SPOILER: dice qual è il guasto della lezione 08 e come si ripara. Casi della review, scritti prima di leggere quelli dell'autore.
# SPOILER-miei-casi.sh <caso>...   Ogni caso parte dallo «Stato finale» o dal guasto pronto e stampa esiti confrontabili.
cd "$(dirname "$0")"; . ./amb.sh; L=${L:-$KIT/studio/lezioni/networking/08-firewall.md}; export L
d() { printf '\n== %s [%s]\n' "$*" "$(date +%T)"; }
G() { ./guasto.exp 08 "${@:-remoto}" 2>&1 | tr -d '\r' | grep -vE '^spawn|^Password|^$|^make' | tail -3; }
# gli esiti di prove.sh come parole in fila, e quali righe non sono quelle del passo 10
atteso_A='riuscita riuscita riuscita riuscita riuscita riuscita riuscita riuscita irraggiungibile irraggiungibile'
atteso_R='riuscita riuscita riuscita riuscita irraggiungibile irraggiungibile'
esiti() { local a r; $S remoto@192.168.56.10 'bash ~/prove.sh' > /tmp/es.A.$$ & $S remoto@192.168.56.20 'bash ~/prove.sh' > /tmp/es.R.$$; wait
  paste -d'|' <(tr ' ' '\n' <<< "$atteso_A") /tmp/es.A.$$ | awk -F'|' '{n=split($2,w,"  +"); e=w[n]; if (e!=$1) print "  Arch: " $2 "  (atteso " $1 ")"}'
  paste -d'|' <(tr ' ' '\n' <<< "$atteso_R") /tmp/es.R.$$ | awk -F'|' '{n=split($2,w,"  +"); e=w[n]; if (e!=$1) print "  Rocky: " $2 "  (atteso " $1 ")"}'
  A 'curl -sS -m 5 http://sito.filiale.internal/; echo "  sito dalla Arch: codice $?"' 2>&1; rm -f /tmp/es.?.$$; }
verifica() { esiti; D 'printf "  nftables: %s %s\n" $(systemctl is-active nftables) $(systemctl is-enabled nftables 2>/dev/null); sudo cmp -s /etc/nftables.nuovo /etc/nftables.conf && echo "  nuovo = conf" || echo "  nuovo DIVERSO da conf"; sudo nft list tables | tr "\n" " "; echo' 2>&1; }
riavvia() { k rete-spegni > /dev/null; spente net-debian net-arch net-rocky; k rete-avvia > /dev/null; aspetta 10 20 30; sleep 15; }
tieni() { $S remoto@192.168.56.30 "${P}sudo regole tieni"; }
giro() { d "$1: subito"; verifica; d "$1: dopo il riavvio"; riavvia; verifica; d "$1: il guasto si rifà"; G; verifica; }
# ── riparazioni giuste
via_include() { D 'sudo sed -i "/quarantena/d" /etc/nftables.nuovo; sudo regole prova'; tieni; giro 'via la riga include dal file di lavoro, prova e tieni'; }
pezzo_vuoto() { D 'sudo sed -i "/dport 80/d" /etc/nftables.d/quarantena.nft; sudo systemctl reload nftables'; giro 'tolta solo la regola dal pezzo incluso'; }
pezzo_accept() { D 'sudo sed -i "s/dport 80 drop/dport 80 accept/" /etc/nftables.d/quarantena.nft; sudo systemctl restart nftables'; giro 'il drop diventa accept nel pezzo'; }
stato_finale() { ./miei-passi.sh p_finale_router | tail -4; giro 'riscritto lo «Stato finale» del router'; }
# ── riparazioni sbagliate o a metà
solo_kernel() { D 'sudo nft delete table inet quarantena'; giro 'SBAGLIATA: nft delete table'; }
solo_conf() { D 'sudo sed -i "/quarantena/d" /etc/nftables.conf; sudo systemctl reload nftables'; d 'A METÀ: include tolto solo da nftables.conf'; verifica; d 'poi il lavoro normale: una prova senza modifiche'; D 'sudo regole prova'; verifica; D 'sudo systemctl stop ritorno.timer; sudo systemctl reload nftables'; }
solo_conf_riavvio() { D 'sudo sed -i "/quarantena/d" /etc/nftables.conf; sudo systemctl reload nftables'; d 'A METÀ: include tolto solo da nftables.conf, e riavvio delle tre VM'; riavvia; verifica; D 'sudo cmp /etc/nftables.nuovo /etc/nftables.conf; echo "  la riga proposta: codice $?"'; d 'poi una prova senza modifiche'; D 'sudo regole prova'; verifica; }
solo_rm() { D 'sudo rm /etc/nftables.d/quarantena.nft; sudo systemctl reload nftables; echo "reload: codice $?"'; giro 'SBAGLIATA: cancellato il pezzo, include rimasto'; }
accept_in_cima() { D 'sudo sed -i "/hook forward/a\\\\t\\tip daddr 192.168.20.20 tcp dport 80 accept" /etc/nftables.nuovo; sudo regole prova'; d 'SBAGLIATA: un accept in cima a forward'; verifica; tieni; d 'guasto si rifà'; G; verifica; }
fermato() { D 'sudo systemctl disable --now nftables 2>/dev/null'; d 'SBAGLIATA: nftables fermato e disabilitato'; verifica; d 'guasto si rifà'; G; verifica; }
mascherato() { D 'sudo systemctl disable --now nftables 2>/dev/null; sudo systemctl mask nftables 2>/dev/null; sudo mv /etc/nftables.conf /etc/nftables.conf.bak; sudo rm -f /etc/nftables.nuovo; sudo rm -rf /etc/nftables.d'; d 'SBAGLIATA: servizio mascherato, file spariti'; d 'guasto si rifà'; G; verifica; }
immutabile() { D 'sudo sed -i "/quarantena/d" /etc/nftables.conf /etc/nftables.nuovo; sudo chattr +i /etc/nftables.conf /etc/nftables.nuovo; sudo systemctl reload nftables'; d 'riparato e reso immutabile (chattr +i)'; verifica; G; verifica; }
collegamento() { D 'sudo sed "/quarantena/d" /etc/nftables.conf | sudo tee /root/mio.nft > /dev/null; sudo ln -sf /root/mio.nft /etc/nftables.conf; sudo ln -sf /root/mio.nft /etc/nftables.nuovo; sudo systemctl reload nftables'; d 'riparato, i due file sono collegamenti a uno solo'; verifica; G; verifica; D 'ls -l /etc/nftables.*'; }
prova_aperta() { D 'sudo sed -i "/quarantena/d" /etc/nftables.nuovo; sudo regole prova'; d 'rilancio con una prova in corso (segno già presente)'; G; verifica; D 'systemctl list-timers --no-pager ritorno.timer | tail -1'; }
# ── il guasto e i suoi requisiti
guasto() { d 'guasto'; time G; verifica; A 'curl -sS -m 5 http://sito.filiale.internal/; echo "codice $?"'; R 'curl -sS -m 5 http://192.168.20.20/; echo "codice $?"'; }
tracce() { d 'che cosa resta e che cosa si legge sul router'; D 'sudo ls -la /run/ /etc /tmp | grep -iE "guasto|08"; sudo ls -la /etc/nftables.d /var/lib/misc; sudo journalctl --since -10min --no-pager | grep -iE "COMMAND|quarantena|guasto" | cut -c1-260 | tail -6; ps aux | grep -i guasto | grep -v grep; tail -5 ~/.bash_history 2>/dev/null'; }
catena() { d 'gli indizi: messaggio, tcpdump sulle due schede, contatori, traccia'; A 'ncat -z -v -w 3 192.168.20.20 443 2>&1 | tail -1; ncat -z -v -w 3 192.168.20.20 80 2>&1 | tail -1'
  Dt() { $S remoto@192.168.56.30 "$P$*"; }; (Dt 'sudo timeout 12 tcpdump -n -l -i enp0s9 "tcp port 80 and host 192.168.20.20" 2>/dev/null | sed "s/^/enp0s9  /" & sudo timeout 12 tcpdump -n -l -i enp0s10 "tcp port 80 and host 192.168.20.20" 2>/dev/null | sed "s/^/enp0s10 /"; wait' & sleep 5; A 'ncat -z -v -w 3 192.168.20.20 80 2>&1 | tail -1'; wait)
  D 'sudo nft reset rules > /dev/null'; A 'ncat -z -v -w 3 192.168.20.20 80 2>&1 | tail -1'; D 'sudo nft -a list chain inet filter forward | grep "dport 80"'
  T=$(mktemp); ./blocchi.py "$L" "$(./blocchi.py "$L" | awk -F' [|] ' 'index($2,"8.")==1 && $4 ~ /nft -f -/ {print $1+0}')" > $T; ($S remoto@192.168.56.30 "$P$(cat $T)" & sleep 9; A 'ncat -z -v -w 3 192.168.20.20 80 2>&1 | tail -1'; wait) | grep -v 'packet:'; D 'sudo nft delete table inet traccia'; rm $T; }
for p in "$@"; do "$p"; done
