#!/usr/bin/env bash
# Terza review della PR 6: rilancia tutte le prove, da stato pulito, e
# confronta le verifiche fallite con quelle attese.
#
#   banco/collaudo.sh pr         il kit della testa (6502079)
#   banco/collaudo.sh proposte   una copia della testa con banco/proposte.diff
#
# Prerequisiti: i worktree e gli strumenti di STATO.md, «Come rifare le prove»
# (simulatore e prove della seconda review in /var/tmp/review-pr6-v3/seconda).
# COLLAUDO_REGRESSIONI=0 salta le prove della seconda review (circa 40 minuti).
# COLLAUDO_QEMU=1 aggiunge R22 e R23 sulla Rocky 9.8 in QEMU (prove della
# seconda review, T603-T604b): vuole il disco di log/T105b.log e ore di TCG.
#
# Le verifiche fallite attese sono in banco/attesi/<kit>.txt, una per riga
# («script: verifica»). Su «pr» falliscono i difetti di REPERTI.md e, nelle prove
# della seconda review, le verifiche che controllavano un difetto ora corretto
# (log/T106.log). Su «proposte» non ne fallisce nessuna, salvo quelle
# della seconda review. Esce con 0 se le fallite sono proprio quelle attese.
set -u
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
V=/var/tmp/review-pr6-v3
S="$V/seconda/review-pr6-seconda/banco"
KIT="${1:-pr}"
case "$KIT" in
  pr) PR="$V/pr" ;;
  proposte)
    PR="$V/proposte-collaudo"
    git -C "$V/pr" worktree remove --force "$PR" >/dev/null 2>&1
    git -C "$V/pr" worktree add -q --detach "$PR" 6502079 || exit 2
    git -C "$PR" apply "$B/proposte.diff" || exit 2 ;;
  *) echo "uso: banco/collaudo.sh pr|proposte" >&2; exit 2 ;;
esac
OUTD="$V/collaudo/$KIT"; rm -rf "$OUTD"; mkdir -p "$OUTD"

# Le prove in QEMU lasciano dnsmasq e i bridge vb-*: vb-gestione ha la
# sottorete delle prove in namespace e ne ruba la rotta (T806b della seconda).
pulisci() {
  local p l
  for p in /var/tmp/review-pr6-v2/rocky/*.pid; do
    [[ -e "$p" ]] && "$S/rocky-qemu.sh" spegni "${p%.pid}.qcow2" >/dev/null 2>&1
  done
  pkill -f '^dnsmasq .*vb-gestione' 2>/dev/null
  for l in $(ip -o link show 2>/dev/null | awk -F': ' '{print $2}' | sed 's/@.*//' | grep -E '^(vb-|t-(lab|net)-rocky-)'); do
    ip link del "$l" 2>/dev/null
  done
  return 0
}

# esegui <nome> <comando...>: uscita in $OUTD/<nome>.txt, fallite in fallite.txt
esegui() {
  local n="$1"; shift
  pulisci
  PR="$PR" timeout 3600 "$@" > "$OUTD/$n.txt" 2>&1
  grep -E '^ *(ok|OK)=|ok=[0-9]+ (fail|falliti)=' "$OUTD/$n.txt" | tail -1 | sed "s/^/$n: /"
  sed -n "s/^ *FAIL *\(.*\)$/$n: \1/p" "$OUTD/$n.txt" >> "$OUTD/fallite.txt"
}
: > "$OUTD/fallite.txt"

echo "kit: $KIT ($PR, $(git -C "$PR" rev-parse --short HEAD), proposte: $([[ $KIT == proposte ]] && echo applicate || echo no))"
esegui prova-terza bash "$B/prova-terza.sh"
esegui prova-stuck bash "$B/prova-stuck.sh"
esegui prova-s01   bash "$B/prova-s01.sh"
esegui prova-testi bash "$B/prova-testi.sh"
esegui prova-correzioni-pr "$S/prova-correzioni-pr.sh"
if [[ "${COLLAUDO_REGRESSIONI:-1}" == 1 ]]; then
  for p in prova-vicini prova-rete-crea prova-rete-vita prova-rete-nat prova-rete-pronto \
           prova-rete-istantanea prova-rete-guasto prova-rete-distruggi prova-lab-clona \
           prova-correzioni prova-lab-distruggi prova-pausa prova-make-shellflags prova-awk \
           prova-vuote prova-banco-netns prova-lezione01-1a4 prova-lezione01-5a7 \
           prova-sintomo-01 prova-router-acceso; do
    esegui "$p" "$S/$p.sh"
  done
fi
if [[ "${COLLAUDO_QEMU:-0}" == 1 ]]; then
  for p in prova-rocky-t603 prova-rocky-t604 prova-rocky-t604b; do
    esegui "$p" "$S/$p.sh"
  done
fi
pulisci

# Confronto con le attese (solo le prove lanciate)
lanciate="$(ls "$OUTD" | sed -n 's/\.txt$//p' | grep -v '^fallite$')"
attese="$(grep -v '^#' "$B/attesi/$KIT.txt" | while IFS= read -r r; do
            [[ -n "$r" ]] && grep -qx -- "${r%%:*}" <<< "$lanciate" && printf '%s\n' "$r"; done)"
diverse="$(diff <(sort <<< "$attese" | sed '/^$/d') <(sort "$OUTD/fallite.txt"))"
if [[ -z "$diverse" ]]; then
  echo "COLLAUDO OK: fallite $(grep -c . "$OUTD/fallite.txt"), tutte attese"
  exit 0
fi
echo "COLLAUDO DIVERSO DALLE ATTESE (< attesa e non fallita, > fallita e non attesa):"
echo "$diverse"
exit 1
