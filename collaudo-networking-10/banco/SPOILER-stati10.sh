#!/usr/bin/env bash
# SPOILER: stati del banco da cui si lancia il guasto della lezione 10. SPOILER-stati10.sh <stato>...
# Dopo ogni lancio non riuscito la configurazione di dnsmasq dev'essere quella di prima, e non devono restare file dello script.
cd "$(dirname "$0")"; . ./amb.sh; export KIT L
d() { printf '\n== %s [%s]\n' "$*" "$(date +%T)"; }
G() { ./guasto.exp 10 "${@:-remoto}" 2>&1 | tr -d '\r' | grep -vE '^spawn|^Password|^$|^make' | tail -3; }
F=/etc/dnsmasq.d/linea.conf
base() { D "sudo rm -f $F; sudo systemctl restart dnsmasq"; sleep 3; }
foto() { D 'sudo sh -c "cat /etc/dnsmasq.conf /etc/dnsmasq.d/*; ls -A /etc/dnsmasq.d; ls -Ad /run/guasto10.*[0-9] /etc/.guasto* /tmp/tmp.* 2>/dev/null; systemctl is-active dnsmasq"' 2>/dev/null | sha256sum | cut -c1-12; }
lancia() { local a b m; a=$(foto); m=$(G "$@"); b=$(foto); echo "$m"; case "$m" in *'guasto pronto.'*) A 'curl -6 -sS -m 5 http://sito.filiale.internal/ 2>&1 | tail -1';; *) [ "$a" = "$b" ] && echo "  il router è com'era" || echo "  IL ROUTER È CAMBIATO";; esac; }
pulito() { d 'lezione finita'; base; lancia; }
doppia_volta() { d 'guasto già in piedi: si rilancia'; lancia; }
senza5() { d 'passo 5 a metà: niente annunci'; base; D 'sudo mv /etc/dnsmasq.d/ipv6.conf /root/; sudo systemctl restart dnsmasq'; lancia; D 'sudo mv /root/ipv6.conf /etc/dnsmasq.d/; sudo systemctl restart dnsmasq'; }
senza_inoltro() { d 'passo 5 a metà: niente inoltro'; base; D 'sudo sysctl -qw net.ipv6.conf.all.forwarding=0'; lancia; D 'sudo sysctl -qw net.ipv6.conf.all.forwarding=1'; }
senza6() { d 'passo 6 a metà: niente nomi'; base; D 'sudo cp /etc/dnsmasq.d/ipv6.conf /root/; sudo sed -i /host-record/d /etc/dnsmasq.d/ipv6.conf; sudo systemctl restart dnsmasq'; lancia; D 'sudo mv /root/ipv6.conf /etc/dnsmasq.d/; sudo systemctl restart dnsmasq'; }
senza7() { d 'passo 7 a metà: il sito solo in IPv4'; base; R "sudo sed -i 's/--bind ::/--bind 0.0.0.0/' /etc/systemd/system/sito.service; sudo systemctl daemon-reload; sudo systemctl restart sito"; lancia; R "sudo sed -i 's/--bind 0.0.0.0/--bind ::/' /etc/systemd/system/sito.service; sudo systemctl daemon-reload; sudo systemctl restart sito"; }
in_prova() { d 'una prova di regole in corso'; base; D 'sudo regole prova' > /dev/null; lancia; D 'sudo systemctl stop ritorno.timer; sudo nft -f /etc/nftables.conf'; }
altre_forme() { d 'forme equivalenti: tutto in un file, slaac al posto di ra-only, durata scritta'; base; D 'sudo cp -a /etc/dnsmasq.d /root/forme; . ~/prefisso; grep -v "^#" /etc/dnsmasq.d/ipv6.conf | sed "s/ra-only,12h/slaac,2h/; s/^enable-ra/  enable-ra/" | sudo tee -a /etc/dnsmasq.d/lan.conf > /dev/null; echo "ra-param = enp0s9, 300" | sudo tee -a /etc/dnsmasq.d/lan.conf; sudo rm /etc/dnsmasq.d/ipv6.conf; sudo dnsmasq --test; sudo systemctl restart dnsmasq'; lancia; D 'sudo rm -rf /etc/dnsmasq.d; sudo mv /root/forme /etc/dnsmasq.d; sudo systemctl restart dnsmasq'; }
password() { d 'password di sudo sbagliata, poi giusta'; base; lancia sbagliata remoto; base; d 'password sbagliata tre volte'; lancia x y z; }
ctrlc() { local s a; for s in 2 7 14 22 30; do base; a=$(foto); ./interrompi.exp 10 $s; sleep 4; [ "$a" = "$(foto)" ] && echo "  com'era" || echo "  CAMBIATO (o già pronto)"; done; d 'e poi si rilancia'; lancia; }
persa() { local s a; for s in 10 25; do base; a=$(foto); ./interrompi.exp 10 $s kill; sleep 25; [ "$a" = "$(foto)" ] && echo "  com'era" || echo "  CAMBIATO (o già pronto)"; done; lancia; }
doppio() { d 'due lanci insieme'; base; (G > /tmp/g1 &); sleep 4; G; for i in $(seq 120); do [ -s /tmp/g1 ] && break; sleep 1; done; cat /tmp/g1; rm /tmp/g1; }
vm() { d "$1 $2"; VBoxManage controlvm "$1" "$2" > /dev/null 2>&1; G; VBoxManage controlvm "$1" resume > /dev/null 2>&1; }
pausa() { base; vm net-debian pause; vm net-arch pause; vm net-rocky pause; }
salvata() { base; d 'net-debian salvata'; VBoxManage _sim state net-debian saved; G; VBoxManage _sim state net-debian running; }
avvio() { local i m; d "$1 in avvio"; for i in $(seq 20); do m=$(G); echo "$m" | head -1; case "$m" in *'guasto pronto.'*) break;; esac; sleep 5; done; }
spente_vm() { base; k rete-spegni > /dev/null; spente net-debian net-arch net-rocky; d 'tutte spente'; G; k rete-avvia > /dev/null; avvio 'tutte e tre'; A 'curl -6 -sS -m 5 http://sito.filiale.internal/ 2>&1 | tail -1'; }
for p in "$@"; do "$p"; done
