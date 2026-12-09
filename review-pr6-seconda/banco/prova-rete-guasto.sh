#!/usr/bin/env bash
# T308 — make rete-guasto sul simulatore, in forma neutra: le prove contano le
# righe di configurazione cambiate, senza nominarle. Il confronto completo va
# in /var/tmp/review-pr6-v2/t308/ (fuori dal repo). Cosa cambia il guasto lo
# dice solo SPOILER-guasto-01.md.
# Uso: banco/prova-rete-guasto.sh   (una riga per prova e ok=N fail=M)
set -uo pipefail
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-t308 VBOXSIM_NETNS=0 VBOXSIM_ACPI_DELAY=1
PR="${PR:-/home/user/pr6}"
OUT=/var/tmp/review-pr6-v2/t308
mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }
m() { local c="$1" tg="$2"; shift 2; (cd "$PR" && env "$@" make "$tg") >"$OUT/$c.txt" 2>&1; echo $? >"$OUT/$c.rc"; }
rc() { cat "$OUT/$1.rc"; }
# configurazione di una VM senza stato, ora, UUID e istantanee
conf() { VBoxManage showvminfo "$1" --machinereadable | grep -v '^VMState\|^UUID\|Snapshot'; }
# una foto = la configurazione delle tre VM, ogni riga col nome della VM davanti
foto() { for v in net-debian net-arch net-rocky; do conf "$v" | sed "s/^/$v /"; done >"$OUT/$1.conf"; }
# righe cambiate fra due foto, in tutto il banco
cambiate() { diff "$OUT/$1.conf" "$OUT/$2.conf" | grep -c '^>'; }
DUE="net-arch net-rocky"

# ── A: argomenti ─────────────────────────────────────────────────────
VBoxManage _sim reset; VBoxManage _sim seed
for l in "" 1 ../01 0a 001; do
  m "a-${l//\//_}" rete-guasto "LEZIONE=$l"
  t "A LEZIONE='$l': uso, make 2" "[[ \$(rc 'a-${l//\//_}') == 2 ]] && grep -q '^Uso: LEZIONE=<NN> make rete-guasto' '$OUT/a-${l//\//_}.txt'"
done
m a99 rete-guasto LEZIONE=99
t "A LEZIONE=99: «non ha un guasto»" '[[ $(rc a99) == 2 ]] && grep -qx "La lezione 99 non ha un guasto nel kit." "$OUT/a99.txt"'

# ── B: banco assente ─────────────────────────────────────────────────
m b1 rete-guasto LEZIONE=01
t "B banco assente: make 2 (R10)" '[[ $(rc b1) == 2 ]]'

# ── C: come nella lezione, a VM spente dopo inizio-01 ────────────────
m crea rete-crea; m pronto rete-pronto
m c0 rete-istantanea "QUALI=$DUE" NOME=inizio-01
foto prima
m c1 rete-guasto LEZIONE=01
foto dopo1
t "C1 rc=0, una sola riga d'uscita neutra" '[[ $(rc c1) == 0 ]] && [[ $(grep -vc "^make" "$OUT/c1.txt") == 1 ]] && grep -qx "Lezione 01: guasto pronto." "$OUT/c1.txt"'
t "C1 in tutto il banco cambia una sola riga di configurazione" '[[ $(cambiate prima dopo1) == 1 ]]'
m c2 rete-guasto LEZIONE=01
foto dopo2
t "C2 applicato due volte: stesso stato di una volta" 'diff -q "$OUT/dopo1.conf" "$OUT/dopo2.conf"'
m c3 rete-ripristina "QUALI=$DUE" NOME=inizio-01
foto ritorno
t "C3 rete-ripristina inizio-01 lo annulla del tutto" 'diff -q "$OUT/prima.conf" "$OUT/ritorno.conf"'

# ── D: a VM accese, poi spente ───────────────────────────────────────
m d0 rete-avvia "QUALI=$DUE"
m d1 rete-guasto LEZIONE=01
t "D1 VM accese: rc=0" '[[ $(rc d1) == 0 ]]'
m d2 rete-spegni "QUALI=$DUE"; sleep 2
foto dopo-acceso
t "D2 dopo lo spegnimento il guasto resta (una riga cambiata)" '[[ $(cambiate prima dopo-acceso) == 1 ]] && diff -q "$OUT/dopo1.conf" "$OUT/dopo-acceso.conf"'
m d3 rete-ripristina "QUALI=$DUE" NOME=inizio-01

# ── E: VM in pausa ───────────────────────────────────────────────────
m e0 rete-avvia "QUALI=$DUE"
VBoxManage controlvm net-arch pause; VBoxManage controlvm net-rocky pause
m e1 rete-guasto LEZIONE=01
t "E VM della lezione in pausa: errore di VirtualBox, make 2 (R10)" '[[ $(rc e1) == 2 ]] && grep -q "already locked" "$OUT/e1.txt"'
VBoxManage controlvm net-arch resume; VBoxManage controlvm net-rocky resume; m e2 rete-spegni "QUALI=$DUE"; sleep 2

echo "ok=$ok fail=$ko"
[[ $ko == 0 ]]
