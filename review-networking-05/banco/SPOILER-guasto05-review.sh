#!/usr/bin/env bash
# SPOILER: casi del guasto 05 che il collaudo dell'autore non prova. Ognuno parte dalla lezione finita
# (passo 7, guasto riparato) e ci torna. SPOILER-guasto05-review.sh <caso>...
cd "$(dirname "$0")"; . ./amb.sh
F=/etc/dnsmasq.d/lan.conf; N=/etc/systemd/network/10-lan.network
curl_() { A 'curl -sS -m 5 -o /dev/null -w "%{http_code} " http://1.1.1.1; echo "codice $? | $(ip route show default)"' 2>&1; }
g() { ./guasto.exp 05 remoto 2>&1 | grep -v '^spawn\|^Password' | grep . | tr '\r\n' '  '; echo; }
passo7() { ./lez05.sh p7mini 2>/dev/null; }   # i due riquadri del passo 7 (Debian e Arch), dal testo
conf() { D "sudo tee $F > /dev/null; sudo dnsmasq --test --conf-file=$F 2>&1; sudo systemctl restart dnsmasq && echo riavviato"; }
base() { printf 'port=0\ninterface=enp0s9\nbind-interfaces\n%s\ndhcp-option=option:dns-server,1.1.1.1\n' "$1"; }
prova() { # prova <nome>: rinnova il client, guarda, rifa' il guasto, guarda
  A 'networkctl reconfigure enp0s9'; sleep 7; echo "riparato: $(curl_)"; echo "guasto: $(g)"; echo "sintomo: $(curl_)"
  D "grep -rhE '^dhcp-(option|range|host)' /etc/dnsmasq.conf /etc/dnsmasq.d | grep -v dns-server | tr '\n' ' '; echo"; }
torna() { passo7 > /dev/null 2>&1; sleep 1; echo "tornato: $(curl_)"; }
# Primo tentativo naturale e sbagliato: il gateway scritto sul client. Poi si vuole rifare il guasto.
clientefisso() { echo "== gateway a mano sulla Arch, accanto a DHCP=ipv4"; A "cp $N /tmp/n; printf 'Gateway=192.168.10.1\n' >> $N; networkctl reload; networkctl reconfigure enp0s9"; sleep 7
  echo "col rimedio sul client: $(curl_)"; echo "guasto: $(g)"
  echo "-- faccio ciò che dice il messaggio: il passo 7, alla lettera"; passo7 | tail -4; echo "guasto: $(g)"
  A "cp /tmp/n $N; networkctl reload"; torna; }
clientestatico() { echo "== la Arch riportata a mano com'era nella lezione 04"; A "cp $N /tmp/n; printf '[Match]\nName=enp0s9\n\n[Network]\nAddress=192.168.10.10/24\nGateway=192.168.10.1\n' > $N; networkctl reload"; sleep 3
  echo "guasto: $(g)"; echo "-- il passo 7, alla lettera"; passo7 | tail -4; echo "guasto: $(g)"
  A "cp /tmp/n $N; networkctl reload"; torna; }
# La verifica della lezione passa anche se la riparazione sta solo sul client? E un altro portatile naviga?
soloclient() { echo "== guasto presente, e sulla Arch il file della lezione 04"; echo "guasto: $(g)"; echo "sintomo: $(curl_)"
  A "printf '[Match]\nName=enp0s9\n\n[Network]\nAddress=192.168.10.10/24\nGateway=192.168.10.1\n' > $N; networkctl reload"; sleep 4; echo "la verifica della lezione, sulla Arch: $(curl_)"
  k rete-spegni QUALI=net-arch; spente net-arch; k rete-avvia QUALI=net-arch | tail -1; aspetta 10; echo "dopo un riavvio della Arch: $(curl_) $(A 'ip -4 -br addr show enp0s9')"
  k rete-avvia QUALI=net-arch2 | tail -1; aspetta 40; sleep 5
  echo "un altro portatile, net-arch2: $(B 'curl -sS -m 5 -o /dev/null -w "%{http_code} " http://1.1.1.1; echo "codice $? | $(ip route show default)"' 2>&1)"
  ./lez05.sh p2arch > /dev/null 2>&1; torna; B 'networkctl reconfigure enp0s9'; sleep 7
  echo "net-arch2 dopo la riparazione sul server: $(B 'curl -sS -m 5 -o /dev/null -w "%{http_code} " http://1.1.1.1; echo "codice $? | $(ip route show default)"' 2>&1)"
  B poweroff; spente net-arch2; }
# Con lo script corretto (KIT=la copia con le proposte): si fa ciò che dice il messaggio nuovo, e il ciclo si chiude
dopocorrezione() { for m in fisso statico; do echo "== $m, con i messaggi nuovi"; A "cp $N /tmp/n"
    [ $m = fisso ] && A "printf 'Gateway=192.168.10.1\n' >> $N; networkctl reload; networkctl reconfigure enp0s9"
    [ $m = statico ] && A "printf '[Match]\nName=enp0s9\n\n[Network]\nAddress=192.168.10.10/24\nGateway=192.168.10.1\n' > $N; networkctl reload"
    sleep 6; echo "guasto: $(g)"; echo "-- il file del passo 2, poi il passo 7"; ./lez05.sh p2arch > /dev/null 2>&1; passo7 | tail -1; echo "guasto: $(g)"; echo "sintomo: $(curl_)"; torna; done; }
etichetta() { echo "== opzione legata a un'etichetta dell'intervallo"; base 'dhcp-range=set:lan,192.168.10.100,192.168.10.199,12h
dhcp-option=tag:lan,3,192.168.10.1
dhcp-host=08:00:27:00:0a:03,192.168.10.10' | conf; prova; torna; }
perhost() { echo "== opzione legata alla prenotazione, piu' quella di tutti"; base 'dhcp-range=192.168.10.100,192.168.10.199,255.255.255.0,12h
dhcp-option=3,192.168.10.1
dhcp-host=08:00:27:00:0a:03,set:arch,net-arch,192.168.10.10,12h
dhcp-option=tag:arch,option:router,192.168.10.1' | conf; prova; torna; }
altronome() { echo "== un altro file, senza .conf"; D "sudo sed -i 's/^dhcp-option=option:router,.*/dhcp-option=option:router,192.168.10.1/' $F; sudo mv $F /etc/dnsmasq.d/00-filiale; sudo systemctl restart dnsmasq"; prova; D "sudo rm /etc/dnsmasq.d/00-filiale"; torna; }
collegamento() { echo "== lan.conf e' un collegamento a un file altrove"; D "sudo mkdir -p /root/conf; sudo mv $F /root/conf/lan.conf; sudo ln -s /root/conf/lan.conf $F; sudo systemctl restart dnsmasq"; prova; D "ls -l $F; sudo rm $F; sudo rm -r /root/conf"; torna; }
infinito() { echo "== lease infinito"; base 'dhcp-range=192.168.10.100,192.168.10.199,infinite
dhcp-host=08:00:27:00:0a:03,192.168.10.10' | conf; A 'networkctl reconfigure enp0s9'; sleep 7; D 'cat /var/lib/misc/dnsmasq.leases'; prova; torna; }
opzioniavvio() { echo "== opzione data all'avvio, in /etc/default/dnsmasq"; D "sudo sed -i '/^dhcp-option=option:router/d' $F; echo 'DNSMASQ_OPTS=\"--dhcp-option=3,192.168.10.1\"' | sudo tee -a /etc/default/dnsmasq; sudo systemctl restart dnsmasq; pgrep -a dnsmasq | head -1"; prova; D "sudo sed -i '/^DNSMASQ_OPTS=/d' /etc/default/dnsmasq"; torna; }
copia() { echo "== una copia di sicurezza accanto al file"; D "sudo cp $F $F.bak; sudo systemctl restart dnsmasq; systemctl is-active dnsmasq; sudo journalctl -u dnsmasq -n 4 --no-pager -o cat"; echo "guasto: $(g)"; D "sudo rm $F.bak; sudo systemctl reset-failed dnsmasq; sudo systemctl restart dnsmasq"; torna; }
cavo() { echo "== Ctrl+C mentre il cavo e' staccato"; for t in 5 6 7; do ./interrompi.exp 05 $t | cut -c1-160; VBoxManage showvminfo net-arch --machinereadable | grep -i cableconnected3; done; echo "poi: $(g)"; torna; }
bash32() { echo "== con bash 3.2"; echo "guasto: $(PATH=/home/user/vm/bin32:$PATH g)"; echo "sintomo: $(curl_)"; torna; }
for c in "$@"; do echo; echo "[$(date +%T)]"; "$c"; done
