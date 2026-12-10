#!/usr/bin/env bash
# T404 — Percorsi con spazi e variabili vuote.
#  A. Il kit della PR copiato in una cartella con spazi e usato da lì.
#  B. Variabili vuote passate a make: messaggi del kit, non errori di bash.
#  C. lab-clona con VM vuota (R20): VM_INDICATA vale «si» e config.sh rimette
#     il nome predefinito, lab-test.
# Uso: banco/prova-vuote.sh   (PR=<copia> per provare una proposta)
# Niente pipefail: i controlli fanno «VBoxManage … | grep -q», e grep -q chiude
# la pipe alla prima riga; sotto carico VBoxManage prende SIGPIPE e la pipe
# fallirebbe anche con la riga trovata (T806b).
set -u
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-t404 VBOXSIM_NETNS=0 VBOXSIM_ACPI_DELAY=0
PR="${PR:-/home/user/pr6}"
OUT=/var/tmp/review-pr6-v2/t404
SP="/var/tmp/review-pr6-v2/con spazi/formazione sou"
mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }
# m <caso> <cartella> <target> [VAR=valore ...]   (stdin da /dev/null)
m() { local c="$1" d="$2"; shift 2; (cd "$d" && make "$@" </dev/null) >"$OUT/$c.txt" 2>&1; echo $? >"$OUT/$c.rc"; }
rc() { cat "$OUT/$1.rc"; }
vm_c() { VBoxManage list vms | grep -c "^\"$1\" "; }
nessun_errore_bash() { ! grep -qE 'unbound variable|syntax error|command not found|bad substitution' "$OUT/$1.txt"; }

# ── A: cartella con spazi ─────────────────────────────────────────────
rm -rf "/var/tmp/review-pr6-v2/con spazi"; mkdir -p "$SP"
cp -R "$PR/lab" "$PR/Makefile" "$SP/"
VBoxManage _sim reset; VBoxManage _sim seed
m a-test "$SP" rete-test
m a-crea "$SP" rete-crea
m a-avvia "$SP" rete-avvia
m a-spegni "$SP" rete-spegni
m a-pronto "$SP" rete-pronto
m a-ist "$SP" rete-istantanea NOME=prova
m a-rip "$SP" rete-ripristina NOME=prova
m a-clona "$SP" lab-clona VM=c1 SORGENTE=lab-arch
(cd /tmp && "$SP/lab/networking/rete.sh" stato) >"$OUT/a-diretto.txt" 2>&1; echo $? >"$OUT/a-diretto.rc"
(cd "$SP" && echo y | make rete-distruggi) >"$OUT/a-distr.txt" 2>&1; echo $? >"$OUT/a-distr.rc"
t "A: dalla cartella con spazi, rete-test … lab-clona e rete-distruggi: tutti rc=0" \
  'for c in a-test a-crea a-avvia a-spegni a-pronto a-ist a-rip a-clona a-diretto a-distr; do [[ $(rc $c) == 0 ]] || exit 1; done'
t "A: rete.sh lanciato per percorso da un'altra cartella trova config.sh" 'grep -q "^net-debian" "$OUT/a-diretto.txt"'
t "A: dopo rete-distruggi il banco non c'è più, c1 sì" '[[ $(vm_c net-arch) == 0 && $(vm_c c1) == 1 ]]'

# ── B: variabili vuote ────────────────────────────────────────────────
VBoxManage _sim reset; VBoxManage _sim seed
m b-crea "$PR" rete-crea
m b-avvia "$PR" rete-avvia QUALI=
t "B: QUALI= vale tutto il banco: rete-avvia accende le tre VM" '[[ $(rc b-avvia) == 0 ]] && [[ $(VBoxManage list runningvms | grep -c "^\"net-") == 3 ]]'
m b-spegni "$PR" rete-spegni QUALI=
sleep 1
m b-nat "$PR" rete-nat NODO= CAVO=
m b-nat2 "$PR" rete-nat NODO=net-arch CAVO=
m b-ist "$PR" rete-istantanea NOME=
m b-gua "$PR" rete-guasto LEZIONE=
m b-src "$PR" lab-clona VM=c2 SORGENTE=
for c in b-nat b-nat2 b-ist b-gua b-src; do
  t "B: $(head -1 "$OUT/$c.txt" | cut -c1-60) … rc=2, nessun errore di bash" "[[ \$(rc $c) == 2 ]] && nessun_errore_bash $c"
done
m b-snap "$PR" lab-clona VM=c3 SORGENTE=lab-arch ISTANTANEA=
t "B: ISTANTANEA= torna a «base» (config.sh): clone fatto da base" '[[ $(rc b-snap) == 0 && $(vm_c c3) == 1 ]] && VBoxManage snapshot lab-arch list --machinereadable | grep -q "=\"base\"$"'

# ── C: lab-clona con VM vuota (R20) ───────────────────────────────────
VBoxManage _sim reset; VBoxManage _sim seed
m c-senza "$PR" lab-clona SORGENTE=lab-arch
t "C: senza VM: «Manca VM», rc=2, nessun lab-test" '[[ $(rc c-senza) == 2 ]] && grep -q "^Manca VM" "$OUT/c-senza.txt" && [[ $(vm_c lab-test) == 0 ]]'
m c-vuota "$PR" lab-clona VM= SORGENTE=lab-arch
t "C: VM= sulla riga di comando: rc=0 e clone chiamato lab-test (R20)" '[[ $(rc c-vuota) == 0 ]] && grep -q "cloned as \"lab-test\"" "$OUT/c-vuota.txt" && [[ $(vm_c lab-test) == 1 ]]'
VBoxManage _sim reset; VBoxManage _sim seed
(cd "$PR" && VM='' make lab-clona SORGENTE=lab-arch </dev/null) >"$OUT/c-env.txt" 2>&1; echo $? >"$OUT/c-env.rc"
t "C: VM vuota dall'ambiente: rc=0 e clone chiamato lab-test (R20)" '[[ $(rc c-env) == 0 ]] && [[ $(vm_c lab-test) == 1 ]]'
(cd "$PR" && VM='' SORGENTE=lab-arch lab/vm/lab.sh clona </dev/null) >"$OUT/c-diretto.txt" 2>&1; echo $? >"$OUT/c-diretto.rc"
t "C: lab.sh clona lanciato senza make, VM vuota: «Manca VM» (config.sh, \${VM:+si})" '[[ $(rc c-diretto) == 1 ]] && grep -q "^Manca VM" "$OUT/c-diretto.txt"'
m c-nome "$PR" lab-clona VM=c4 SORGENTE=lab-arch
t "C: VM=c4: clone c4, rc=0" '[[ $(rc c-nome) == 0 && $(vm_c c4) == 1 ]]'

echo "ok=$ok fail=$ko"
(( ko == 0 ))
