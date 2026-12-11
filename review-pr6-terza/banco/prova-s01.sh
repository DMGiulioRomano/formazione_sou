#!/usr/bin/env bash
# Terza review, S-01: rete-distruggi quando il processo della VM chiude la
# sessione dopo la fine di controlvm poweroff. Simulatore della terza review
# (banco/sim: SessionName finché la VM è bloccata), VBOXSIM_UNLOCK_DELAY = il
# ritardo dello sblocco in secondi.
#   PR=<worktree> banco/prova-s01.sh
set -u
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v3/sim-s01 VBOXSIM_NETNS=0 VBOXSIM_ACPI_DELAY=1
PR="${PR:-/var/tmp/review-pr6-v3/pr}"
OUT=/var/tmp/review-pr6-v3/out-s01/$(basename "$PR"); mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ok=$((ok+1)); else echo "FAIL $1"; ko=$((ko+1)); fi; }
esiste() { VBoxManage list vms | cut -d'"' -f2 | grep -Fqx "$1"; }
prova() { # prova <caso> <ritardo>
  VBoxManage _sim reset >/dev/null; VBoxManage _sim seed >/dev/null
  (cd "$PR" && make rete-crea && make rete-avvia) >/dev/null 2>&1 < /dev/null
  (cd "$PR" && echo y | VBOXSIM_UNLOCK_DELAY="$2" make rete-distruggi) > "$OUT/$1.txt" 2>&1; echo $? > "$OUT/$1.rc"
  echo "--- $1: sblocco dopo $2 s, rc=$(cat "$OUT/$1.rc")"; grep -v '^0%' "$OUT/$1.txt" | sed 's/^/    /'
}
echo "kit: $PR ($(git -C "$PR" rev-parse --short HEAD))"
prova d0 0
t "sblocco immediato: tutto il banco cancellato" '[[ $(cat "$OUT/d0.rc") == 0 ]] && ! esiste net-debian && ! esiste net-arch && ! esiste net-rocky'
prova d3 3
t "sblocco dopo 3 s: tutto il banco cancellato" '[[ $(cat "$OUT/d3.rc") == 0 ]] && ! esiste net-debian && ! esiste net-arch && ! esiste net-rocky'
prova d12 12
t "sblocco dopo 12 s: si ferma con un messaggio del kit" '[[ $(cat "$OUT/d12.rc") == 2 ]] && grep -q "rilancia make rete-distruggi" "$OUT/d12.txt"'
sleep 13
(cd "$PR" && echo y | make rete-distruggi) > "$OUT/d12b.txt" 2>&1; echo $? > "$OUT/d12b.rc"
t "dopo il fermo, il rilancio finisce il lavoro" '[[ $(cat "$OUT/d12b.rc") == 0 ]] && ! esiste net-debian && ! esiste net-arch && ! esiste net-rocky'
printf '\nok=%d fail=%d\n' "$ok" "$ko"
[[ $ko -eq 0 ]]
