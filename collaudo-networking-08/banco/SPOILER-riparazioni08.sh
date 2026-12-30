#!/usr/bin/env bash
# SPOILER: contiene le cause e le riparazioni del guasto 08.
# SPOILER-riparazioni08.sh <caso>...   per ogni caso: guasto, sintomo dal client, riparazione, flussi, riavvio delle tre VM, flussi di nuovo.
# giuste: g1..g4 (devono passare prima e dopo il riavvio); sbagliate: s1..s6 (almeno una delle due volte i flussi devono bocciarle).
# Il caso dopo parte da come l'ha lasciato quello prima: il rilancio dello script deve bastare.
cd "$(dirname "$0")"; . ./amb.sh; export KIT; esito=0
T=$(mktemp -d); trap "rm -rf $T" EXIT
L=${L:-$HOME/formazione_sou/studio/lezioni/networking/08-firewall.md}
dico() { printf '\n######## %s  [%s]\n' "$*" "$(date +%T)"; }
con_procedura='sudo regole prova && sleep 1'
tieni() { ssh remoto@192.168.56.30 'SUDO_ASKPASS=/tmp/ap sudo -A regole tieni'; }
g1() { D "sudo sed -i '/^include/d' /etc/nftables.nuovo; $con_procedura"; tieni; }                                     # via l'include, con la procedura
g2() { D "sudo sed -i '/dport 80 drop/d' /etc/nftables.d/quarantena.nft; sudo systemctl reload nftables"; }             # il pezzo incluso resta, senza la regola
g3() { ./lez08.sh p_finale_router; }                                                                                   # si riscrive lo Stato finale
g4() { D "sudo sed -i '/^include/d' /etc/nftables.conf; sudo cp /etc/nftables.conf /etc/nftables.nuovo; sudo rm -r /etc/nftables.d; sudo nft -c -f /etc/nftables.conf && sudo nft -f /etc/nftables.conf"; }
g5() { D "sudo sed -i 's/dport 80 drop/dport 8080 drop/' /etc/nftables.d/quarantena.nft; sudo nft -f /etc/nftables.conf"; }
s1() { D "sudo sed -i '/hook forward priority filter; policy drop/a\\\\t\\tip daddr 192.168.20.20 tcp dport 80 accept' /etc/nftables.nuovo; $con_procedura"; tieni; }   # un accept in più nella propria catena
s2() { D "sudo nft delete table inet quarantena"; }                                                                    # solo a caldo
s3() { D "sudo systemctl disable --now nftables"; }                                                                    # firewall spento
s4() { D "sudo nft flush ruleset; sudo nft add table ip nat; sudo nft add chain ip nat postrouting '{ type nat hook postrouting priority srcnat; }'; sudo nft add rule ip nat postrouting oifname enp0s3 masquerade; sudo nft list ruleset | sudo tee /etc/nftables.conf > /dev/null; sudo sed -i '1i flush ruleset' /etc/nftables.conf"; }  # tutto aperto, NAT rimesso, e salvato
s5() { D "sudo nft delete table inet quarantena; sudo rm /etc/nftables.d/quarantena.nft"; }                             # il pezzo cancellato, l'include no: all'avvio il file non si carica
s6() { D "sudo sed -i 's/policy drop/policy accept/' /etc/nftables.conf; sudo sed -i 's/counter reject.*/counter accept/' /etc/nftables.conf; sudo nft -f /etc/nftables.conf"; }
sintomo() { ./lez08.sh sintomo > $T/sint; grep -E 'codice|sito  |curl|No filiale|Sito' $T/sint; grep -q 'codice 28' $T/sint && grep -q 'Rocky, 80 sito *scaduta' $T/sint && [ "$(grep -c scaduta $T/sint)" = 1 ] && grep -q '^Sito della filiale' $T/sint && grep -q '^codice 0' $T/sint && echo "sintomo: quello della lezione" || { echo "SINTOMO DIVERSO"; cat $T/sint; esito=1; }; }
for c in "$@"; do dico "caso $c: guasto"; ./guasto.exp 08 remoto | tail -3; sintomo; ssh -o ConnectTimeout=8 remoto@192.168.56.30 true && echo "SSH da gestione: entra" || { echo "SSH DA GESTIONE CHIUSO"; esito=1; }
  dico "caso $c: riparazione"; "$c"; ./flussi.sh finale | grep -v '^ok ' > $T/f1; a=$?; tail -12 $T/f1; p1=$(grep -c '^NO' $T/f1)
  if [ -z "$SENZA_RIAVVIO" ]; then dico "caso $c: riavvio delle tre VM"; ./lez08.sh riavvia; ./flussi.sh finale | grep -v '^ok ' > $T/f2; tail -12 $T/f2; p2=$(grep -c '^NO' $T/f2); D 'systemctl is-active nftables; systemctl is-enabled nftables' | tr '\n' ' '; else p2=0; fi
  case $c in g*) [ "$p1$p2" = 00 ] && echo "ESITO $c: accettata" || { echo "ESITO $c: BOCCIATA UNA RIPARAZIONE GIUSTA ($p1, $p2)"; esito=1; };; s*) [ "$p1$p2" != 00 ] && echo "ESITO $c: bocciata, come deve (prima $p1, dopo il riavvio $p2)" || { echo "ESITO $c: PASSATA UNA RIPARAZIONE SBAGLIATA"; esito=1; };; esac
done; exit $esito
