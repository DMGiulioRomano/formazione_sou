#!/usr/bin/env bash
# Terza review: rete-spegni, rete-ripristina e rete-avvia con una VM in
# gurumeditation (VMState del sorgente per MachineState_Stuck), sul simulatore.
#   PR=<worktree> banco/prova-stuck.sh
set -u
SIM="${SIM:-/var/tmp/review-pr6-v3/seconda/review-pr6-seconda/banco/sim}"
export PATH="$SIM:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v3/sim-stuck VBOXSIM_NETNS=0 VBOXSIM_ACPI_DELAY=1
PR="${PR:-/var/tmp/review-pr6-v3/pr}"
OUT=/var/tmp/review-pr6-v3/out-stuck/$(basename "$PR"); mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ok=$((ok+1)); else echo "FAIL $1"; ko=$((ko+1)); fi; }
m() { local c="$1" tg="$2"; shift 2; (cd "$PR" && env "$@" make "$tg") >"$OUT/$c.txt" 2>&1 < /dev/null; echo $? >"$OUT/$c.rc"; echo "--- $c (rc=$(cat "$OUT/$c.rc"))"; sed 's/^/    /' "$OUT/$c.txt"; }
st() { VBoxManage showvminfo "$1" --machinereadable | sed -n 's/^VMState="\(.*\)"$/\1/p'; }
echo "kit: $PR ($(git -C "$PR" rev-parse --short HEAD))"
VBoxManage _sim reset >/dev/null; VBoxManage _sim seed >/dev/null
m s0 rete-crea >/dev/null
VBoxManage _sim state net-arch gurumeditation >/dev/null
m s1 rete-spegni QUALI=net-arch
t "S1 rete-spegni su una VM in gurumeditation: il consiglio porta a spegnerla (poweroff)" 'grep -q "poweroff" "$OUT/s1.txt"'
m s2 rete-ripristina QUALI=net-arch
m s3 rete-spegni QUALI=net-arch
t "S3 rilanciato: la VM resta in gurumeditation (il consiglio non cambia niente)" '[[ "$(st net-arch)" == gurumeditation ]]'
printf '\nok=%d fail=%d\n' "$ok" "$ko"
