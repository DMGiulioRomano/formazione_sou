#!/usr/bin/env bash
# Terza review: rilancia le prove ripetibili della seconda review (senza QEMU)
# sul kit indicato e stampa un esito per script.
#   banco/regressioni.sh <worktree del kit> <cartella delle uscite>
# Le prove sono quelle del branch review/pr6-seconda, invariate (D-03).
set -u
PR="$1"; OUTD="$2"; mkdir -p "$OUTD"
S="${SECONDA:-/var/tmp/review-pr6-v3/seconda/review-pr6-seconda/banco}"
# I resti delle prove in QEMU rompono quelle in namespace (T806b della seconda)
pulisci() { local l; for l in $(ip -o link show 2>/dev/null | awk -F': ' '{print $2}' | sed 's/@.*//' | grep -E '^vb-'); do ip link del "$l" 2>/dev/null; done; return 0; }
for p in prova-vicini prova-rete-crea prova-rete-vita prova-rete-nat prova-rete-pronto \
         prova-rete-istantanea prova-rete-guasto prova-rete-distruggi prova-lab-clona \
         prova-correzioni prova-lab-distruggi prova-pausa prova-make-shellflags prova-awk \
         prova-vuote prova-banco-netns prova-lezione01-1a4 prova-lezione01-5a7 \
         prova-sintomo-01 prova-router-acceso; do
  pulisci
  PR="$PR" timeout 1200 "$S/$p.sh" > "$OUTD/$p.txt" 2>&1; rc=$?
  r="$(grep -E '^(ok|OK)=|ok=[0-9]+ fail=' "$OUTD/$p.txt" | tail -1)"
  printf '%-24s rc=%-3s %s\n' "$p" "$rc" "$r"
done
