#!/usr/bin/env bash
# SPOILER: riparazioni del guasto 06, giuste e sbagliate, e casi storti dello script.
# SPOILER-guasto06.sh <caso>...  Ogni riparazione parte dal guasto presente; dopo, il guasto si rifà senza rimettere a posto niente.
cd "$(dirname "$0")"; . ./amb.sh
C=/etc/NetworkManager/conf.d/90-dns.conf
g() { ./guasto.exp 06 "$@" 2>&1 | tr -d '\r' | grep -v '^spawn' | grep . ; }
sito() { R 'curl -sS -m 30 -o /dev/null -w "%{http_code} " http://sito.filiale.internal/; echo "codice $?"' 2>&1 | tr '\n' ' '; echo; }
impronta() { R 'sudo sh -c "cat /etc/NetworkManager/NetworkManager.conf /etc/NetworkManager/conf.d/*.conf /etc/hosts /etc/resolv.conf 2>/dev/null | md5sum | cut -c1-8; ls -A /etc/NetworkManager/conf.d; ls -A /etc /etc/NetworkManager/conf.d /tmp | grep -c -e guasto06 -e ^tmp\\."' | tr '\n' ' '; echo; }
riavvia() { mac_ rete-spegni; spente net-debian net-arch net-rocky; mac_ rete-avvia; aspetta 10 20 30; sleep 15; }
mac_() { k "$1" > /dev/null; }
verifica() { ./lez06.sh verifica 2>&1 | grep .; }
giro() { # giro <nome> <comando sulla Rocky> [riavvio]
  echo; echo "== $1  [$(date +%T)]"; echo "col guasto: $(sito)"; R "$2" 2>&1; [ -z "$3" ] || riavvia; verifica; echo "-- guasto rifatto:"; g remoto; echo "sintomo: $(sito)"; }
g1() { giro "giusta 1: tolto il file, reload" "sudo rm $C; sudo systemctl reload NetworkManager"; }
g2() { giro "giusta 2: dns=default nello stesso file, restart" "sudo sed -i 's/^dns=none/dns=default/' $C; sudo systemctl restart NetworkManager; sleep 5"; }
g3() { giro "giusta 3: tolto il file, riavvio di tutte le VM" "sudo rm $C" riavvio; }
g4() { giro "giusta 4: un file che vince, con spazi, reload" "printf '[main]\n dns = default\n' | sudo tee /etc/NetworkManager/conf.d/99-nomi.conf; sudo systemctl reload NetworkManager"; }
s1() { giro "sbagliata 1: i nomi in /etc/hosts" "echo '192.168.20.20 sito.filiale.internal' | sudo tee -a /etc/hosts"; }
s2() { giro "sbagliata 2: resolv.conf corretto a mano" "echo 'nameserver 192.168.20.1' | sudo tee /etc/resolv.conf"; }
s3() { giro "sbagliata 3: di nuovo nmcli ipv4.dns" "sudo nmcli connection modify srv ipv4.dns 192.168.20.1; sudo nmcli connection up srv"; }
s4() { giro "sbagliata 4: a mano e bloccato con chattr, con riavvio" "echo 'nameserver 192.168.20.1' | sudo tee /etc/resolv.conf; sudo chattr +i /etc/resolv.conf" riavvio; }
s5() { giro "sbagliata 5: DNS pubblico anche nel profilo" "sudo nmcli connection modify srv ipv4.dns 1.1.1.1; sudo nmcli connection up srv"
  echo "-- il messaggio dice il passo 5, riquadro della Rocky:"; R 'sudo nmcli connection modify srv ipv4.dns 192.168.20.1; sudo nmcli connection up srv'; g remoto; sito; }
password() { echo "== password sbagliata tre volte"; impronta; g a b c; impronta; }
ctrlc() { echo "== Ctrl+C alla password"; impronta; g ^C; impronta; }
interrotto() { for t in ${T:-0.2 0.6 1 1.5 2 3 4 5 7}; do echo "== Ctrl+C dopo $t s"; impronta; ./interrompi.exp 06 $t | cut -c1-200; impronta; done; echo "poi rilanciato:"; g remoto; sito; }
doppio() { echo "== due volte di fila"; g remoto; g remoto; sito; echo "== due insieme"; (g remoto > /tmp/g1) & (sleep 1; g remoto > /tmp/g2) & wait; cat /tmp/g1 /tmp/g2; g remoto; sito; impronta; }
fermo() { echo "== DNS del router fermo"; D 'sudo systemctl stop dnsmasq'; g remoto; D 'sudo systemctl start dnsmasq'; echo "== sito fermo"; R 'sudo systemctl stop sito'; g remoto; R 'sudo systemctl start sito'; sleep 3; g remoto; }
pausa() { for v in net-rocky net-debian; do echo "== $v in pausa"; VBoxManage controlvm $v pause >/dev/null; g remoto; VBoxManage controlvm $v resume >/dev/null; done; }
salvata() { echo "== net-rocky salvata"; VBoxManage controlvm net-rocky savestate >/dev/null 2>&1; g remoto; VBoxManage startvm net-rocky --type headless >/dev/null; aspetta 20; }
avvio() { for v in net-rocky net-debian; do echo "== $v spenta"; VBoxManage controlvm $v poweroff >/dev/null 2>&1; sleep 2; g remoto; echo "== $v in avvio"; VBoxManage startvm $v --type headless >/dev/null; sleep 3; g remoto; aspetta 20 30; sleep 10; done; echo "== poi, accese:"; g remoto; sito; }
bash32() { echo "== con bash 3.2"; (PATH=$W32:$PATH; bash --version | head -1; g remoto); sito; }
W32=$LAV/vm/bin32
for c in "$@"; do "$c"; done
