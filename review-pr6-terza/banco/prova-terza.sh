#!/usr/bin/env bash
# Terza review della PR 6: i bordi delle correzioni (da9f32e, 9254a06),
# sul simulatore della seconda review.
#   PR=<worktree del kit> banco/prova-terza.sh
# PR=/var/tmp/review-pr6-v3/pr (6502079, predefinito) o /var/tmp/review-pr6-v3/old
# (7e01a60): le prove dicono che cosa fa il kit, il confronto è in log/T106.log.
# Niente pipefail: i controlli fanno «VBoxManage … | grep -q» (T806b della seconda).
set -u
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SIM="${SIM:-/var/tmp/review-pr6-v3/seconda/review-pr6-seconda/banco/sim}"
export PATH="$SIM:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v3/sim-terza VBOXSIM_NETNS=0 VBOXSIM_ACPI_DELAY=1
PR="${PR:-/var/tmp/review-pr6-v3/pr}"
OUT=/var/tmp/review-pr6-v3/out-terza/$(basename "$PR")
mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ok=$((ok+1)); else echo "FAIL $1"; ko=$((ko+1)); fi; }
m() { local c="$1" tg="$2"; shift 2; (cd "$PR" && env "$@" make "$tg") >"$OUT/$c.txt" 2>&1 < /dev/null; echo $? >"$OUT/$c.rc"; }
d() { local c="$1" r="$2"; shift 2; (cd "$PR" && echo "$r" | env "$@" make rete-distruggi) >"$OUT/$c.txt" 2>&1; echo $? >"$OUT/$c.rc"; }
rc() { cat "$OUT/$1.rc"; }
st() { VBoxManage showvminfo "$1" --machinereadable | sed -n 's/^VMState="\(.*\)"$/\1/p'; }
esiste() { VBoxManage list vms | cut -d'"' -f2 | grep -Fqx "$1"; }
nuovo() { VBoxManage _sim reset >/dev/null; VBoxManage _sim seed >/dev/null; }
mostra() { echo "--- $1 (rc=$(rc "$1"))"; sed 's/^/    /' "$OUT/$1.txt"; }

echo "kit: $PR ($(git -C "$PR" rev-parse --short HEAD))"

# ── A. rete-distruggi con QUALI su VM fuori dal banco ─────────────────
# Una VM dell'utente, non del banco: un clone completo di lab-rocky, come
# rock_clone del laboratorio port scanner.
nuovo; m a0 rete-crea
VBoxManage clonevm lab-rocky --name rock_clone --register >/dev/null 2>&1
t "A0 preparazione: banco creato e rock_clone registrata" '[[ $(rc a0) == 0 ]] && esiste rock_clone'
d a1 y QUALI=rock_clone
mostra a1
t "A1 QUALI=rock_clone (fuori dal banco) + y: rock_clone resta" 'esiste rock_clone'
d a2 y QUALI=lab-arch
mostra a2
t "A2 QUALI=lab-arch (VM di partenza) + y: lab-arch resta registrata" 'esiste lab-arch'
t "A2 QUALI=lab-arch + y: rete-crea riparte dopo" 'm a3 rete-crea; [[ $(rc a3) == 0 ]]'
mostra a3
nuovo; m a5 rete-crea
d a4 n QUALI=net-arch
t "A4 QUALI=net-arch (del banco) + n: non si cancella niente" 'esiste net-arch && [[ $(rc a4) == 0 ]]'

# ── B. R04 ai bordi: regole su due schede NAT, rilancio ────────────────
# Il simulatore vieta lo stesso nome su due schede; VirtualBox no
# (NATEngineImpl.cpp:312-318, mapRules è della singola scheda): il caso del
# nome uguale si giudica in lettura (log/T101.log).
nuovo
VBoxManage modifyvm deb-base --nic2 nat >/dev/null
VBoxManage modifyvm deb-base --natpf1 "web1,tcp,127.0.0.1,8081,,80" >/dev/null
VBoxManage modifyvm deb-base --natpf2 "web,tcp,127.0.0.1,8080,,80" >/dev/null
m b1 rete-crea
t "B1 regole sulle schede 1 e 2: rete-crea finisce" '[[ $(rc b1) == 0 ]]'
fw="$(VBoxManage showvminfo net-debian --machinereadable | grep '^Forwarding')"
echo "    Forwarding di net-debian dopo B1: $fw"
t "B1 sulla scheda 1 del clone resta solo la regola ssh del banco" '[[ "$fw" == "Forwarding(0)=\"ssh,tcp,127.0.0.1,2230,,22\"" ]]'
m b2 rete-crea
t "B2 il rilancio finisce" '[[ $(rc b2) == 0 ]]'

# ── C. R16 con un clone in pausa ──────────────────────────────────────
nuovo; m c0 rete-crea; m c1 rete-avvia QUALI=net-arch
VBoxManage controlvm net-arch pause >/dev/null
m c2 rete-crea
mostra c2
t "C2 clone in pausa: la riga del clone dice di spegnerlo, la finale è neutra" '[[ $(rc c2) == 2 ]] && grep -q "net-arch. è .paused.: la salto" "$OUT/c2.txt" && grep -q "fai quello che è scritto sopra" "$OUT/c2.txt"'
m c3 rete-spegni QUALI=net-arch; sleep 2
m c4 rete-crea
t "C3 seguendo le righe (rete-spegni), il rilancio finisce" '[[ $(rc c4) == 0 ]]'

# ── D. Lo script del guasto in stati diversi (forma neutra) ───────────
nuovo; m d0 rete-crea
for s in saved aborted-saved starting; do
  for v in net-debian net-arch net-rocky; do VBoxManage _sim state "$v" "$s" >/dev/null; done
  m "d-$s" rete-guasto LEZIONE=01
  t "D stato $s su tutto il banco: rifiuto con messaggio del kit, senza nomi di VM" '[[ $(rc d-'"$s"') == 2 ]] && grep -q "Il banco non è pronto" "$OUT/d-'"$s"'.txt" && ! grep -q "net-" "$OUT/d-'"$s"'.txt"'
done
for v in net-debian net-arch net-rocky; do VBoxManage _sim state "$v" poweroff >/dev/null; done

# ── E. lab-clona e VM vuota o di soli spazi (R20) ─────────────────────
nuovo
m e1 lab-clona "VM= " SORGENTE=lab-arch
t "E1 VM di soli spazi: rifiuto, nessun clone" '[[ $(rc e1) == 2 ]] && ! esiste lab-test && ! esiste " "'
(cd "$PR" && env VM= SORGENTE=lab-arch make lab-clona) > "$OUT/e2.txt" 2>&1 < /dev/null; echo $? > "$OUT/e2.rc"
t "E2 VM vuota da ambiente: rifiuto" '[[ $(rc e2) == 2 ]] && ! esiste lab-test'
(cd "$PR" && env -u VM SORGENTE=lab-arch make lab-clona) > "$OUT/e3.txt" 2>&1 < /dev/null; echo $? > "$OUT/e3.rc"
t "E3 VM non data: rifiuto" '[[ $(rc e3) == 2 ]] && ! esiste lab-test'

# ── G. R11 in lab.sh: un punto nel nome non è un carattere qualsiasi ─
nuovo
m g0 lab-clona VM=c-4 SORGENTE=lab-arch
m g1 lab-clona VM=c.4 SORGENTE=lab-arch
t "G1 c.4 con c-4 presente: il clone si fa" '[[ $(rc g1) == 0 ]] && esiste c.4'
m g3 lab-clona VM=c3 SORGENTE=lab-arch ISTANTANEA=base-rete
m g2 lab-clona VM=c5 SORGENTE=lab-arch ISTANTANEA=base.rete
t "G2 ISTANTANEA=base.rete con base-rete presente: nasce base.rete" '[[ $(rc g2) == 0 ]] && VBoxManage snapshot lab-arch list --machinereadable | grep -Eq "^SnapshotName(-[0-9]+)*=\"base[.]rete\"$"'

# ── H. T01: il messaggio per una VM di partenza mancante ───────────────
# Dopo il merge con main il port scanner non usa più lab-arch: il messaggio
# deve portare a un file che crea quella VM.
nuovo; VBoxManage unregistervm lab-arch >/dev/null 2>&1; m h1 rete-crea
mostra h1
t "H1 lab-arch mancante: rete-crea si ferma" '[[ $(rc h1) != 0 ]]'
t "H1 il messaggio porta a laboratorio-installazione-arch.md" 'grep -Fq laboratorio-installazione-arch.md "$OUT/h1.txt"'

# ── F. Controlli statici ───────────────────────────────────────────────
m f1 rete-test
t "F1 make rete-test passa" '[[ $(rc f1) == 0 ]]'
t "F2 shellcheck dei file toccati" '(cd "$PR" && shellcheck -x lab/networking/*.sh lab/networking/guasti/*.sh lab/vm/lab.sh)'

printf '\nok=%d fail=%d\n' "$ok" "$ko"
[[ $ko -eq 0 ]]
