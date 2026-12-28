#!/usr/bin/env bash
# kit-nuovo.sh: stato che kit.sh non prova. Banco nato già con quattro VM (chi comincia oggi il percorso),
# con le istantanee che le lezioni 01-04 fanno fare, poi il passo 5 della preparazione, poi si torna indietro.
# Usa kit.sh solo per le funzioni: ne copia foto() e p().
cd "$(dirname "$0")"; export VBOXSIM_NETNS=1 VBOXSIM_DIR=${VBOXSIM_DIR:-/var/tmp/kit05-nuovo} VBOXSIM_ACPI_DELAY=0
KIT=${KIT:-/home/user/pr21}
rm -rf "$VBOXSIM_DIR"; mkdir -p "$VBOXSIM_DIR/bin"; ln -s "$PWD/VBoxManage" "$VBOXSIM_DIR/bin/VBoxManage"
export PATH="${BIN32:+/home/user/vm/bin32:}$VBOXSIM_DIR/bin:$PATH"; bash --version | head -1
eval "$(sed -n '/^foto()/,/^}/p; /^p()/,/fi; }$/p' kit.sh)"
k() { make -s -C "$KIT" "$@"; }; V() { VBoxManage "$@" > /dev/null; }
riga() { foto | grep '^net-arch2'; }
V _sim seed
{ k rete-crea; k rete-pronto; QUALI="net-arch net-rocky" NOME=inizio-01 k rete-istantanea; QUALI="net-arch net-rocky" NOME=inizio-02 k rete-istantanea
  V modifyvm net-rocky --intnet3 srv; NOME=inizio-03 k rete-istantanea; NOME=inizio-04 k rete-istantanea; } > /dev/null 2>&1
echo "== lezione 04, banco nato con il kit nuovo"; riga
p "passo 5: crea" k rete-crea
V _sim guest net-arch2 enp0s8 192.168.56.40/24   # ciò che il passo 5 scrive dentro la VM
p "passo 5: pronto della quarta" env QUALI=net-arch2 make -s -C "$KIT" rete-pronto
echo; echo "== dopo il passo 5"; riga; python3 -c 'import json,sys; print("dentro la VM:",[v["guest"] for v in json.load(open(sys.argv[1]))["vms"].values() if v["name"]=="net-arch2"])' "$VBOXSIM_DIR/state.json"
p "torna all'inizio della 04" env NOME=inizio-04 make -s -C "$KIT" rete-ripristina
echo; echo "== dopo il ripristino"; riga; python3 -c 'import json,sys; print("dentro la VM:",[v["guest"] for v in json.load(open(sys.argv[1]))["vms"].values() if v["name"]=="net-arch2"])' "$VBOXSIM_DIR/state.json"
p "la lezione 05 dice: cavo on, rifai il passo 5: crea" k rete-crea
p "passo 5: pronto della quarta" env QUALI=net-arch2 make -s -C "$KIT" rete-pronto
echo; echo "== clonazione interrotta della quarta, poi rilancio"
echo y | QUALI=net-arch2 k rete-distruggi > /dev/null 2>&1
V _sim fail modifyvm net-arch2; p "crea, modifyvm fallisce" k rete-crea; p "crea di nuovo" k rete-crea
V _sim reset
