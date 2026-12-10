#!/usr/bin/env bash
# T310 — make lab-clona sul simulatore.
# Uso: banco/prova-lab-clona.sh   (una riga per prova e ok=N fail=M)
# Niente pipefail: i controlli fanno «VBoxManage … | grep -q», e grep -q chiude
# la pipe alla prima riga; sotto carico VBoxManage prende SIGPIPE e la pipe
# fallirebbe anche con la riga trovata (T806b).
set -u
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-t310 VBOXSIM_NETNS=0
PR="${PR:-/home/user/pr6}"
OUT=/var/tmp/review-pr6-v2/t310
mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }
# m <caso> [VAR=val ...]: make lab-clona con quelle variabili sulla riga di comando
m() { local c="$1"; shift; (cd "$PR" && make lab-clona "$@") >"$OUT/$c.txt" 2>&1; echo $? >"$OUT/$c.rc"; }
rc() { cat "$OUT/$1.rc"; }
esiste() { VBoxManage list vms | grep -q "^\"$1\" "; }
ha() { VBoxManage snapshot "$1" list --machinereadable 2>/dev/null | grep -qE "^SnapshotName(-[0-9]+)*=\"$2\"$"; }
dump() { VBoxManage _sim dump; }
VBoxManage _sim reset; VBoxManage _sim seed

m a1
t "A senza SORGENTE: messaggio, make 2" '[[ $(rc a1) == 2 ]] && grep -q "^Manca SORGENTE" "$OUT/a1.txt"'
m a2 SORGENTE=lab-arch
t "A senza VM: messaggio (il lab-test predefinito non vale), make 2" '[[ $(rc a2) == 2 ]] && grep -q "^Manca VM, il nome del clone" "$OUT/a2.txt" && ! esiste lab-test'
m a3 SORGENTE=nessuna VM=c1
t "A sorgente inesistente: «non registrata»" '[[ $(rc a3) == 2 ]] && grep -qx "VM sorgente '\''nessuna'\'' non registrata." "$OUT/a3.txt"'

m b1 SORGENTE=lab-arch VM=c1
t "B caso normale: rc=0, istantanea «base» creata, clone registrato" '[[ $(rc b1) == 0 ]] && ha lab-arch base && esiste c1'
t "B il disco del clone è figlio di quello dell'istantanea" 'dump | python3 -c "import json,sys; s=json.load(sys.stdin); v={x[\"name\"]:x for x in s[\"vms\"].values()}; sn=[y for y in v[\"lab-arch\"][\"snapshots\"] if y[\"name\"]==\"base\"][0]; sys.exit(0 if s[\"media\"][v[\"c1\"][\"cur_disk\"]][\"parent\"]==sn[\"disk\"] else 1)"'
t "B MAC del clone diversi da quelli della sorgente" '[[ "$(VBoxManage showvminfo c1 --machinereadable | grep ^macaddress1)" != "$(VBoxManage showvminfo lab-arch --machinereadable | grep ^macaddress1)" ]]'
m b2 SORGENTE=lab-arch VM=c1
t "B rilancio: «Esiste già una VM 'c1', salto.», rc=0" '[[ $(rc b2) == 0 ]] && grep -qx "Esiste già una VM '\''c1'\'', salto." "$OUT/b2.txt"'
m b3 SORGENTE=lab-rocky VM=lab-arch
t "B nome già di una VM di partenza: salta senza toccarla" '[[ $(rc b3) == 0 ]] && grep -q "salto" "$OUT/b3.txt" && ! ha lab-rocky base'

VBoxManage _sim state lab-rocky running
m c1 SORGENTE=lab-rocky VM=c2
t "C sorgente accesa, istantanea assente: rifiuto, nessun clone" '[[ $(rc c1) == 2 ]] && grep -qx "'\''lab-rocky'\'' è '\''running'\'': spegnila prima dell'\''istantanea." "$OUT/c1.txt" && ! esiste c2 && ! ha lab-rocky base'
m c2 SORGENTE=lab-arch VM=c3
VBoxManage _sim state lab-arch running
m c3 SORGENTE=lab-arch VM=c4
t "C sorgente accesa, istantanea già presente: il clone si fa" '[[ $(rc c3) == 0 ]] && esiste c4'
VBoxManage _sim state lab-arch poweroff; VBoxManage _sim state lab-rocky poweroff

m d1 SORGENTE=lab-rocky VM=c5 ISTANTANEA=base-rete
t "D ISTANTANEA esplicita: creata con quel nome" '[[ $(rc d1) == 0 ]] && ha lab-rocky base-rete && esiste c5'

echo "ok=$ok fail=$ko"
[[ $ko == 0 ]]
