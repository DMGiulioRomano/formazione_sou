#!/usr/bin/env bash
# SPOILER: stati del banco da cui si lancia il guasto della lezione 08. SPOILER-miei-stati.sh <stato>...  Dopo ognuno: il messaggio, le
# regole com'erano o il guasto pronto. Vuole /root/finale.conf sul router (lo fa «base», dallo «Stato finale» senza segno del kit).
cd "$(dirname "$0")"; . ./amb.sh
d() { printf '\n== %s [%s]\n' "$*" "$(date +%T)"; }
G() { ./guasto.exp 08 "${@:-remoto}" 2>&1 | tr -d '\r' | grep -vE '^spawn|^Password|^$|^make' | tail -3; }
base() { D 'sudo test -f /root/finale.conf || sudo cp /etc/nftables.conf /root/finale.conf; sudo cp /root/finale.conf /etc/nftables.conf; sudo cp /root/finale.conf /etc/nftables.nuovo; sudo rm -rf /etc/nftables.d /var/lib/misc/rete08; sudo systemctl stop ritorno.timer 2>/dev/null; sudo systemctl reload nftables'; }
# lancia: regole e file prima e dopo; dice se è pronto e il sintomo, o se è rimasto tutto com'era
foto() { D 'sudo sh -c "nft -s list ruleset; cat /etc/nftables.conf /etc/nftables.nuovo 2>/dev/null; ls -A /etc/nftables.d /run/guasto08* /etc/.guasto* /tmp/tmp.* 2>/dev/null; ls /var/lib/misc/rete08 2>/dev/null"' 2>/dev/null | sha256sum | cut -c1-12; }
lancia() { local a b m; a=$(foto); m=$(G "$@"); b=$(foto); echo "$m"; case "$m" in *'guasto pronto'*) A "ncat -z -v -w 4 192.168.20.20 80 2>&1 | tail -1; ncat -z -v -w 4 192.168.20.20 443 2>&1 | tail -1";; *) [ "$a" = "$b" ] && echo "  il router è com'era" || echo "  IL ROUTER È CAMBIATO";; esac; }
cambia() { base; D "sudo sed -i -E '$1' /etc/nftables.conf; sudo cp /etc/nftables.conf /etc/nftables.nuovo; sudo nft -c -f /etc/nftables.conf || echo SINTASSI; sudo systemctl reload nftables"; }
finale() { d 'stato finale pulito'; base; lancia; }
senza_filtro() { d 'passo 4 mai fatto: catene vuote'; cambia '/(accept|drop|counter|reject)/{/hook/!d};s/policy drop/policy accept/'; lancia; }
solo_input() { d 'fermo alla fine del passo 4'; cambia '/chain forward/,/^\t}/{/(ct state|iifname|counter)/d;s/policy drop/policy accept/};/reject/d'; lancia; }
col_drop() { d 'fermo alla fine del passo 5 (drop, niente reject)'; cambia '/reject/d'; lancia; }
senza_dhcp() { d 'manca la riga del DHCP'; cambia '/dport 67/d'; lancia; }
senza_ssh() { d 'manca SSH dalla lan (passo 6 a metà)'; cambia '/daddr.*dport 22/d'; lancia; }
una_zona() { d 'passo 9 non fatto: la Rocky ha una zona sola'; base; R 'sudo firewall-cmd --zone=public --change-interface=enp0s8' >/dev/null 2>&1; lancia; R 'sudo firewall-cmd --zone=gestione --change-interface=enp0s8' >/dev/null 2>&1; }
in_prova() { d 'una prova in corso'; base; D 'sudo regole prova' >/dev/null; lancia; D 'sudo systemctl stop ritorno.timer'; }
diverso() { d 'il file di lavoro non è quello salvato'; base; D 'echo "table inet altro { }" | sudo tee -a /etc/nftables.nuovo >/dev/null'; lancia; }
senza_nuovo() { d 'senza file di lavoro'; base; D 'sudo rm /etc/nftables.nuovo'; lancia; }
glob() { d 'le regole hanno già un include di tutta la cartella'; base; D 'sudo mkdir -p /etc/nftables.d; printf "\ninclude \"/etc/nftables.d/*.nft\"\n" | sudo tee -a /etc/nftables.conf >/dev/null; sudo cp /etc/nftables.conf /etc/nftables.nuovo; sudo systemctl reload nftables; echo "reload $?"'; lancia; D 'sudo nft list table inet quarantena'; }
altre_forme() { d 'forme equivalenti: define, insiemi, iif, reti al posto delle schede, policy accept e drop in fondo'; base; D 'sudo tee /etc/nftables.conf > /dev/null <<"F"
#!/usr/sbin/nft -f
flush ruleset
define lan = enp0s9
define interne = { enp0s9, enp0s10 }
table inet filter {
	set servizi { type inet_service; elements = { 22, 80 } }
	chain input {
		type filter hook input priority 0; policy accept;
		iif lo accept
		iifname enp0s8 tcp dport ssh accept
		ct state vmap { established : accept, related : accept, invalid : drop }
		icmp type echo-request accept
		iifname $interne meta l4proto { tcp, udp } th dport 53 accept
		iifname $lan udp dport 67 accept
		iifname $interne reject with icmpx admin-prohibited
		drop
	}
	chain forward {
		type filter hook forward priority 0; policy accept;
		ct state vmap { established : accept, related : accept, invalid : drop }
		iifname $interne jump interne
		drop
	}
	chain interne {
		icmp type echo-request accept
		oifname enp0s3 accept
		iifname $lan ip daddr 192.168.20.20 tcp dport @servizi accept
		reject with icmpx admin-prohibited
	}
}
table ip nat {
	chain postrouting {
		type nat hook postrouting priority srcnat;
		oifname "enp0s3" masquerade
	}
}
F
sudo cp /etc/nftables.conf /etc/nftables.nuovo; sudo systemctl reload nftables; echo "reload $?"'; lancia; }
commento() { d 'policy accept e in fondo «counter drop comment»'; cambia 's/policy drop/policy accept/;s/^\t\tcounter$/\t\tcounter drop comment "tutto il resto"/'; lancia; }
spento() { d 'nftables disabilitato, regole in funzione'; base; D 'sudo systemctl disable nftables 2>/dev/null'; lancia; D 'systemctl is-enabled nftables'; }
spie() { d 'le tabelle spia e traccia dimenticate'; base; D 'sudo nft add table inet spia; sudo nft add table inet traccia'; lancia; D 'sudo nft list tables'; }
internet_giu() { d 'internet spenta: il router non ci arriva'; base; k NODO=net-debian CAVO=off rete-nat >/dev/null 2>&1; NODO=net-debian CAVO=off k rete-nat >/dev/null; lancia; NODO=net-debian CAVO=on k rete-nat >/dev/null; sleep 8; }
# ── chiamate sbagliate
password() { d 'password di sudo sbagliata, poi giusta'; base; lancia sbagliata remoto; base; d 'password sbagliata tre volte'; lancia x y z; }
ctrlc() { local s; for s in 2 9 18 30 45; do base; a=$(foto); ./interrompi.exp 08 $s; sleep 4; [ "$a" = "$(foto)" ] && echo "  com'era" || echo "  CAMBIATO (o già pronto)"; done; d 'e poi si rilancia'; lancia; }
persa() { local s; for s in 12 32; do base; a=$(foto); ./interrompi.exp 08 $s kill; sleep 20; [ "$a" = "$(foto)" ] && echo "  com'era" || echo "  CAMBIATO (o già pronto)"; done; lancia; }
doppio() { d 'due lanci insieme'; base; (G > /tmp/g1 &); sleep 3; G; sleep 1; for i in $(seq 90); do [ -s /tmp/g1 ] && break; sleep 1; done; cat /tmp/g1; rm /tmp/g1; }
vm() { d "$1 $2"; VBoxManage controlvm "$1" "$2" >/dev/null 2>&1; G; VBoxManage controlvm "$1" resume >/dev/null 2>&1; }
pausa() { base; vm net-debian pause; vm net-arch pause; vm net-rocky pause; }
avvio() { local i m; d "$1 in avvio"; for i in $(seq 20); do m=$(G); echo "$m" | head -1; case "$m" in *'guasto pronto'*) break;; esac; sleep 5; done; }
spente_vm() { base; QUALI=net-rocky k rete-spegni >/dev/null; spente net-rocky; d 'net-rocky spenta'; G; QUALI=net-rocky k rete-avvia >/dev/null; avvio net-rocky
  aspetta 10 20 30; base; k rete-spegni >/dev/null; spente net-debian net-arch net-rocky; d 'tutte spente'; G; k rete-avvia >/dev/null; avvio 'tutte e tre'; A "ncat -z -v -w 4 192.168.20.20 80 2>&1 | tail -1"; }
bash32() { d 'lo script con bash 3.2.57'; base; P32=${B32:?cartella di bash 3.2}; mkdir -p /tmp/b32/bin; printf '#!/bin/sh\nexec %s/lib/ld-musl-x86_64.so.1 --library-path %s/lib:%s/usr/lib %s/usr/local/bin/bash "$@"\n' $P32 $P32 $P32 $P32 > /tmp/b32/bin/bash; chmod +x /tmp/b32/bin/bash; (export PATH=/tmp/b32/bin:$PATH; bash --version | head -1; lancia); }
for p in "$@"; do "$p"; done
