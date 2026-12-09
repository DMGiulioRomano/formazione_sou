#!/usr/bin/env bash
# T504-T505 — Il sintomo della lezione 01 sul banco del kit in namespace.
# Solo i comandi della lezione (make rete-guasto, ping -c 15 dalla Arch) e la
# tabella dei vicini della Arch nel tempo; nessuna ispezione del guasto.
#  A. la Arch ricorda ancora la Rocky (voce STALE)
#  B. la tabella della Arch è vuota
# Serve root. Dura circa 3 minuti. Uso: banco/prova-sintomo-01.sh
set -uo pipefail
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-t504 VBOXSIM_NETNS=1 \
  VBOXSIM_ACPI_DELAY=0 VBOXSIM_LINKUP_DELAY=1
PR="${PR:-/home/user/pr6}"
OUT=/var/tmp/review-pr6-v2/t504
mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }
m() { local c="$1"; shift; (cd "$PR" && env "$@" make "${MK[@]}" </dev/null) >"$OUT/$c.txt" 2>&1; echo $? >"$OUT/$c.rc"; }
rc() { cat "$OUT/$1.rc"; }
[[ $EUID -eq 0 ]] || { echo "serve root" >&2; exit 2; }
trap 'kill "${MON:-}" 2>/dev/null; VBoxManage _sim reset >/dev/null 2>&1' EXIT

# secondi dal via al primo FAILED della voce della Rocky nel monitor
primo_failed() { # primo_failed <file monitor> <epoca del via>
  local riga
  riga="$(grep -m1 '192\.168\.10\.20 .*FAILED' "$1")" || return 0
  riga="${riga#[}"; riga="${riga%%]*}"
  awk -v e="$(date -d "$riga" +%s.%N)" -v t0="$2" 'BEGIN { printf "%.1f\n", e - t0 }'
}
sintomo() { # sintomo <caso>: ping -c 15 dalla Arch, con il monitor dei vicini
  local c="$1"
  ip -n net-arch neigh show dev enp0s9 > "$OUT/$c-vicini-prima.txt"
  ip -n net-arch -ts monitor neigh dev enp0s9 > "$OUT/$c-monitor.txt" 2>&1 & MON=$!
  sleep 0.5
  date +%s.%N > "$OUT/$c-t0.txt"
  ip netns exec net-arch ping -c 15 192.168.10.20 > "$OUT/$c-ping.txt" 2>&1; echo $? > "$OUT/$c-ping.rc"
  sleep 1
  kill "$MON" 2>/dev/null; wait "$MON" 2>/dev/null; MON=
  primo_failed "$OUT/$c-monitor.txt" "$(cat "$OUT/$c-t0.txt")" > "$OUT/$c-failed.txt"
}

# ── Banco alla fine del passo 7 ──────────────────────────────────────
VBoxManage _sim reset; VBoxManage _sim seed
MK=(rete-crea); m crea
VBoxManage _sim guest net-arch enp0s8 192.168.56.10/24
VBoxManage _sim guest net-rocky enp0s8 192.168.56.20/24
VBoxManage _sim guest net-debian enp0s8 192.168.56.30/24
MK=(rete-pronto); m pronto
VBoxManage _sim guest net-arch enp0s9 192.168.10.10/24
VBoxManage _sim guest net-rocky enp0s9 192.168.10.20/24
MK=(rete-istantanea); m ist QUALI="net-arch net-rocky" NOME=inizio-01
MK=(rete-avvia); m avvia QUALI="net-arch net-rocky"
sleep 2
ip netns exec net-arch ping -c 2 192.168.10.20 > "$OUT/sano.txt" 2>&1; echo $? > "$OUT/sano.rc"
t "banco sano: kit rc=0 e la Arch raggiunge la Rocky" '[[ $(rc crea)$(rc pronto)$(rc ist)$(rc avvia)$(rc sano) == 00000 ]]'

# ── A: la voce della Rocky è STALE ───────────────────────────────────
sleep 65
MK=(rete-guasto); m guasto-a LEZIONE=01
t "A: rete-guasto a VM accese, rc=0" '[[ $(rc guasto-a) == 0 ]]'
sintomo a
t "A: prima del ping la Arch ricorda la Rocky, in STALE" 'grep -q "^192.168.10.20 lladdr 08:00:27:00:14:03 STALE" "$OUT/a-vicini-prima.txt"'
t "A: nessuna risposta su 15" 'grep -q "15 packets transmitted, 0 received" "$OUT/a-ping.txt"'
t "A: la tabella della Arch nel tempo (SPOILER sez. 9)" 'grep -q PROBE "$OUT/a-monitor.txt" && grep -q FAILED "$OUT/a-monitor.txt"'
t "A: la voce cede dopo 7 s o più (SPOILER sez. 9)" '[[ -s "$OUT/a-failed.txt" ]] && awk "{exit !(\$1 >= 7)}" "$OUT/a-failed.txt"'
t "A: i primi 7 ping non stampano nulla, poi compaiono messaggi d'errore" '! grep -qE "icmp_seq=[1-7] " "$OUT/a-ping.txt" && grep -q "Destination Host Unreachable" "$OUT/a-ping.txt"'

# ── B: tabella vuota ─────────────────────────────────────────────────
MK=(rete-spegni); m spegni QUALI="net-arch net-rocky"; sleep 1
MK=(rete-ripristina); m rip QUALI="net-arch net-rocky" NOME=inizio-01
MK=(rete-guasto); m guasto-b LEZIONE=01
MK=(rete-avvia); m avvia-b QUALI="net-arch net-rocky"
sleep 2
t "B: ripristino, guasto a VM spente, riaccensione: rc=0" '[[ $(rc spegni)$(rc rip)$(rc guasto-b)$(rc avvia-b) == 0000 ]]'
sintomo b
t "B: prima del ping la Arch non ha la Rocky" '! grep -q "^192.168.10.20 " "$OUT/b-vicini-prima.txt"'
t "B: nessuna risposta su 15" 'grep -q "15 packets transmitted, 0 received" "$OUT/b-ping.txt"'
t "B: la tabella della Arch nel tempo (SPOILER sez. 9)" '! grep -q "PROBE" "$OUT/b-monitor.txt" && grep -q FAILED "$OUT/b-monitor.txt"'
t "B: la voce cede entro 4 s (SPOILER sez. 9)" '[[ -s "$OUT/b-failed.txt" ]] && awk "{exit !(\$1 >= 0 && \$1 <= 4)}" "$OUT/b-failed.txt"'
t "B: messaggi d'errore fin dal primo ping" 'grep -qE "icmp_seq=1 .*Destination Host Unreachable" "$OUT/b-ping.txt"'

# ── Ritorno: l'istantanea riporta il banco sano ──────────────────────
MK=(rete-spegni); m spegni-c QUALI="net-arch net-rocky"; sleep 1
MK=(rete-ripristina); m rip-c QUALI="net-arch net-rocky" NOME=inizio-01
MK=(rete-avvia); m avvia-c QUALI="net-arch net-rocky"
sleep 2
ip netns exec net-arch ping -c 2 192.168.10.20 > "$OUT/ritorno.txt" 2>&1; echo $? > "$OUT/ritorno.rc"
t "ritorno con rete-ripristina NOME=inizio-01: la Arch raggiunge la Rocky" '[[ $(rc spegni-c)$(rc rip-c)$(rc avvia-c)$(rc ritorno) == 0000 ]]'

echo "ok=$ok fail=$ko"
(( ko == 0 ))
