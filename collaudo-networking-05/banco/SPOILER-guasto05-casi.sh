#!/usr/bin/env bash
# Il guasto 05 nei casi storti: cosa stampa, con che codice esce, e se la configurazione resta com'era.
cd "$(dirname "$0")"; . ./amb.sh
impronta() { D 'cat /etc/dnsmasq.conf /etc/dnsmasq.d/* | md5sum | cut -c1-8; systemctl is-active dnsmasq; sudo ls -A /etc | grep -c guasto05' | tr '\n' ' '; }
g() { ./guasto.exp 05 "$@" 2>&1 | grep -v '^spawn' | grep .; }
ripara() { D 'sudo sed -i "s/^dhcp-option=option:router,.*/dhcp-option=option:router,192.168.10.1/" /etc/dnsmasq.d/lan.conf; sudo systemctl restart dnsmasq'; A 'networkctl reconfigure enp0s9'; sleep 6; }
password() { echo "== password sbagliata tre volte"; impronta; g a b c; impronta; }
ctrlc() { echo "== Ctrl+C alla password"; impronta; g ^C; impronta; }
fermo() { echo "== dnsmasq fermo"; D 'sudo systemctl stop dnsmasq'; g remoto; D 'sudo systemctl start dnsmasq'; }
interrotto() { for t in ${T:-0.3 1 2 4 8}; do ripara; echo "== riparato, poi Ctrl+C dopo $t s"; impronta; ./interrompi.exp 05 $t | cut -c1-200; impronta; VBoxManage showvminfo net-arch --machinereadable | grep -i cableconnected3; done; echo "poi rilanciato:"; g remoto; }
reteclient() { echo "== la Arch con l'indirizzo scritto a mano"; A 'cp /etc/systemd/network/10-lan.network /tmp/; printf "[Match]\nName=enp0s9\n\n[Network]\nAddress=192.168.10.10/24\nGateway=192.168.10.1\n" > /etc/systemd/network/10-lan.network; networkctl reload'; g remoto; A 'cp /tmp/10-lan.network /etc/systemd/network/; networkctl reload'; sleep 5; }
spenta() { echo "== $1 in pausa"; VBoxManage controlvm $1 pause >/dev/null; g remoto; VBoxManage controlvm $1 resume >/dev/null; }
pausa() { spenta net-arch; spenta net-debian; }
doppio() { echo "== due insieme"; (g remoto > /tmp/g1) & (sleep 1; g remoto > /tmp/g2) & wait; cat /tmp/g1 /tmp/g2; impronta; }
spente_() { for v in net-arch net-debian; do echo "== $v salvata"; VBoxManage controlvm $v savestate >/dev/null 2>&1; VBoxManage showvminfo $v --machinereadable | grep VMState=; g remoto; VBoxManage startvm $v --type headless >/dev/null; done; }
avvio() { echo "== $1 spenta"; VBoxManage controlvm $1 poweroff >/dev/null 2>&1; sleep 2; g remoto; echo "== $1 in avvio"; VBoxManage startvm $1 --type headless >/dev/null; sleep 3; g remoto; }
avvii() { avvio net-debian; aspetta 30; avvio net-arch; aspetta 10; echo "== poi, accese:"; g remoto; }
for c in "$@"; do "$c"; done
