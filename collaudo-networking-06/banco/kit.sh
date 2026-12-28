#!/usr/bin/env bash
# kit.sh <assente|lez04|arch2>: prova del kit senza sistemi dentro le VM (VBOXSIM_NETNS=1).
# Prima e dopo ogni comando confronta VM, schede, istantanee e dischi. VECCHIO è il kit di main,
# con cui nasce il banco alla lezione 04; KIT quello nuovo. Con BIN32=1 gira tutto con bash 3.2.
cd "$(dirname "$0")"; export VBOXSIM_NETNS=1 VBOXSIM_DIR=${VBOXSIM_DIR:-/var/tmp/kit05-$1} VBOXSIM_ACPI_DELAY=0
VECCHIO=${VECCHIO:-/home/user/formazione_sou} KIT=${KIT:-/home/user/lez}
rm -rf "$VBOXSIM_DIR"; mkdir -p "$VBOXSIM_DIR/bin"; ln -s "$PWD/VBoxManage" "$VBOXSIM_DIR/bin/VBoxManage"
export PATH="${BIN32:+/tmp/claude-0/s/456370248391/scratchpad/vm/bin32:}$VBOXSIM_DIR/bin:$PATH"; bash --version | head -1
V() { VBoxManage "$@" > /dev/null; }
foto() { python3 - "$VBOXSIM_DIR/state.json" <<'P'
import json,sys
s=json.load(open(sys.argv[1]))
for v in sorted(s["vms"].values(),key=lambda v:v["name"]):
    n=" ".join("%s:%s/%s/%s/%s%s"%(i,c["type"],c["intnet"] if c["type"]=="intnet" else c["hostonlynet"],"on" if c["cable"] else "off",c["mac"],c["fwd"] or "") for i,c in v["nics"].items() if c["enabled"])
    print(v["name"],v["uuid"][:8],v["state"],"%dMB"%v["memory"],"disco",(v.get("cur_disk") or "-")[:8],"|",n,"|",",".join(x["name"]+":"+x["uuid"][:4] for x in v["snapshots"]) or "nessuna istantanea","| corrente",v["snapshots"][v["current"]]["name"] if v["current"] is not None else "-")
print("reti",",".join(s["hostonlynets"]))
P
}
# p <descrizione> <comando...>: uscita, codice e differenze
p() { local d=$1 rc=0; shift; foto > "$VBOXSIM_DIR/prima"; printf '\n### %s\n$ %s\n' "$d" "$*"; "$@" 2>&1 | grep -v '^0%' | sed 's/^/  /'; rc=${PIPESTATUS[0]}; foto > "$VBOXSIM_DIR/dopo"
  echo "  -> codice $rc"; if diff "$VBOXSIM_DIR/prima" "$VBOXSIM_DIR/dopo" > "$VBOXSIM_DIR/d"; then echo "  -> nessun cambiamento"; else sed 's/^/  /' "$VBOXSIM_DIR/d"; fi; }
k() { make -s -C "$KIT" "$@"; }; old() { make -s -C "$VECCHIO" "$@"; }
V _sim seed
case $1 in
assente)
  p "avvia senza banco" k rete-avvia
  p "distruggi senza banco" k rete-distruggi
  p "stato senza banco" k rete-stato
  p "crea" k rete-crea; p "crea di nuovo" k rete-crea
  p "avvia: le tre di sempre" k rete-avvia
  p "avvia la quarta: oltre il limite" env QUALI=net-arch2 make -s -C "$KIT" rete-avvia
  p "spegni" k rete-spegni; p "pronto" k rete-pronto
  p "pronto della quarta" env QUALI=net-arch2 make -s -C "$KIT" rete-pronto
  p "pronto di nuovo" k rete-pronto
  p "istantanea" env NOME=inizio-01 make -s -C "$KIT" rete-istantanea
  p "ripristina" k rete-ripristina
  p "distruggi, risposta no" sh -c "echo n | make -s -C $KIT rete-distruggi"
  p "distruggi, risposta y" sh -c "echo y | make -s -C $KIT rete-distruggi" ;;
lez04|arch2)
  { old rete-crea; old rete-pronto; QUALI="net-arch net-rocky" NOME=inizio-01 old rete-istantanea; QUALI="net-arch net-rocky" NOME=inizio-02 old rete-istantanea
    V modifyvm net-rocky --intnet3 srv; NOME=inizio-03 old rete-istantanea; NOME=inizio-04 old rete-istantanea; } > /dev/null 2>&1
  echo "== Il banco alla lezione 04"; foto
  p "kit nuovo, prima di rete-crea: stato" k rete-stato
  p "kit nuovo, prima di rete-crea: avvia" k rete-avvia; p "spegni" k rete-spegni
  p "kit nuovo, prima di rete-crea: ripristina inizio-04" env NOME=inizio-04 make -s -C "$KIT" rete-ripristina
  if [ "$1" = lez04 ]; then
    p "avvia, poi crea a VM accese" k rete-avvia; p "crea" k rete-crea; p "crea di nuovo" k rete-crea
    p "ripristina inizio-04 a VM accese" env NOME=inizio-04 make -s -C "$KIT" rete-ripristina
    p "spegni" k rete-spegni; p "ripristina inizio-04, più vecchia della quarta" env NOME=inizio-04 make -s -C "$KIT" rete-ripristina
    p "ripristina pronto" k rete-ripristina
    p "istantanea che c'è già" env NOME=inizio-04 make -s -C "$KIT" rete-istantanea
    p "distruggi senza QUALI, no" sh -c "echo | make -s -C $KIT rete-distruggi"
    V snapshot net-rocky delete pronto; p "tolta pronto alla Rocky: crea non deve toccarla" k rete-crea
  else
    k rete-crea > /dev/null 2>&1; echo; echo "== Il banco con net-arch2"; foto
    p "crea" k rete-crea; p "avvia" k rete-avvia
    p "avvia la quarta: oltre il limite" env QUALI=net-arch2 make -s -C "$KIT" rete-avvia
    p "spegni la Rocky" env QUALI=net-rocky make -s -C "$KIT" rete-spegni
    p "avvia la quarta" env QUALI=net-arch2 make -s -C "$KIT" rete-avvia
    p "avvia senza QUALI, con la quarta accesa" k rete-avvia
    p "pronto della quarta, accesa" env QUALI=net-arch2 make -s -C "$KIT" rete-pronto
    p "spegni senza QUALI: anche la quarta" k rete-spegni
    p "pronto senza QUALI" k rete-pronto
    p "pronto della quarta" env QUALI=net-arch2 make -s -C "$KIT" rete-pronto
    p "pronto della quarta, di nuovo" env QUALI=net-arch2 make -s -C "$KIT" rete-pronto
    p "cavo NAT della quarta" env NODO=net-arch2 CAVO=on make -s -C "$KIT" rete-nat; p "cavo NAT della quarta" env NODO=net-arch2 CAVO=off make -s -C "$KIT" rete-nat
    p "istantanea inizio-05" env NOME=inizio-05 make -s -C "$KIT" rete-istantanea
    V modifyvm net-arch2 --memory 700; V modifyvm net-rocky --intnet3 lan
    p "ripristina inizio-05: tutte e quattro" env NOME=inizio-05 make -s -C "$KIT" rete-ripristina
    p "ripristina inizio-04: le tre" env NOME=inizio-04 make -s -C "$KIT" rete-ripristina
    p "ripristina inizio-04 della quarta" env NOME=inizio-04 QUALI=net-arch2 make -s -C "$KIT" rete-ripristina
    p "ripristina pronto: tutte" k rete-ripristina
    V _sim state net-arch2 saved; p "quarta salvata: avvia" env QUALI=net-arch2 make -s -C "$KIT" rete-avvia; p "quarta salvata: ripristina" env NOME=inizio-05 make -s -C "$KIT" rete-ripristina
    echo; echo "== QUALI fuori dal banco: niente deve cambiare"
    export QUALI; for q in lab-arch lab-rocky deb-base "net-arch lab-arch" "net-arch*" "*" " " "net-arch
lab-arch" "$(VBoxManage list vms | sed -n 's/^"lab-arch" {\(.*\)}$/\1/p')" NET-ARCH net-arch3; do for c in distruggi ripristina istantanea avvia spegni pronto; do
      QUALI=$q; p "QUALI=[$q] $c" sh -c "echo y | NOME=base-rete make -s -C $KIT rete-$c" ; done; done; unset QUALI
    for c in CLIENT2=lab-arch CLIENT=lab-rocky SERVER=net-arch "CLIENT2=a b"; do p "$c distruggi" env "$c" sh -c "echo y | make -s -C $KIT rete-distruggi"; done
    p "nome ripetuto" env QUALI="net-arch2 net-arch2" NOME=doppia make -s -C "$KIT" rete-istantanea
    p "ripetuta: una sola istantanea" sh -c "VBoxManage snapshot net-arch2 list --machinereadable | grep -c "^SnapshotName.*doppia""
    p "distruggi solo la quarta" sh -c "echo y | QUALI=net-arch2 make -s -C $KIT rete-distruggi"
    p "crea la rimette" k rete-crea
    p "distruggi tutto" sh -c "echo y | make -s -C $KIT rete-distruggi"; echo; echo "== Alla fine"; foto
  fi ;;
esac
V _sim reset
