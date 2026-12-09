#!/usr/bin/env bash
# Collaudo delle correzioni sul simulatore
B=/home/user/formazione_sou/review-pr6/banco
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-fix VBOXSIM_NETNS=0
K=/home/user/fix-pr6
m() { echo "\$ $*"; ( cd "$K" && "$@" ) 2>&1 | grep -v '^[0-9]*%\|^make\[' ; echo "rc=${PIPESTATUS[0]}"; }
reset() { VBoxManage _sim reset >/dev/null; VBoxManage _sim seed >/dev/null; }
echo "### R01 a: rete larga /21 che copre 192.168.56.0"; reset
VBoxManage hostonlynet add --name=larga --netmask=255.255.248.0 --lower-ip=192.168.57.1 --upper-ip=192.168.57.9 --enable >/dev/null
m make rete-crea
echo "### R01 b: rete vicina 192.168.57.0/24, nessun conflitto"; reset
VBoxManage hostonlynet add --name=vicina --netmask=255.255.255.0 --lower-ip=192.168.57.1 --upper-ip=192.168.57.9 --enable >/dev/null
m make rete-crea | grep -E "gestione|rc="
echo "### R01 c: stessa /24 (il caso già rifiutato prima)"; reset
VBoxManage hostonlynet add --name=altra --netmask=255.255.255.0 --lower-ip=192.168.56.1 --upper-ip=192.168.56.99 --enable >/dev/null
m make rete-crea
echo "### R02: gestione esistente con un altro intervallo"; reset
VBoxManage hostonlynet add --name=gestione --netmask=255.255.255.0 --lower-ip=192.168.56.1 --upper-ip=192.168.56.199 --enable >/dev/null
m make rete-crea
echo "### R02 b: gestione esistente giusta"; reset
VBoxManage hostonlynet add --name=gestione --netmask=255.255.255.0 --lower-ip=192.168.56.1 --upper-ip=192.168.56.9 --enable >/dev/null
m make rete-crea | grep -E "gestione|rc="
echo "### R03"
m env NODO=lab-rocky CAVO=off make rete-nat
m env NODO=net-arch CAVO=off make rete-nat
m env NODO=net-arch CAVO=on make rete-nat
echo "### R04"
m env SORGENTE=lab-arch make lab-clona
m make lab-clona VM=prova SORGENTE=lab-arch
m env VM=prova2 SORGENTE=lab-arch make lab-clona
VBoxManage list vms | cut -d'"' -f2 | tr '\n' ' '; echo
echo "### R06: net-arch salvata"
VBoxManage _sim state net-arch saved
m make rete-pronto
m env QUALI=net-arch NOME=prova make rete-istantanea
m make rete-crea | grep -E "net-arch|discardstate|rc="
VBoxManage _sim state net-arch poweroff
echo "### R05: istantanea fallita a metà"
VBoxManage _sim fail "snapshot take" net-arch
m make rete-pronto
m make rete-pronto
m VBoxManage snapshot net-debian delete pronto
m make rete-pronto
m make rete-pronto
echo "### R06 c: ripristino da salvata ammesso"
VBoxManage _sim state net-arch saved
m make rete-ripristina
m make rete-stato | grep -E "^net-"
m make rete-test
