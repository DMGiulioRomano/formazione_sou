#!/usr/bin/env bash
# T403a — Le ricette rete-* con una make che ignora .SHELLFLAGS, come la
# GNU Make 3.81 di Apple: si simula passando .SHELLFLAGS=-c. Ogni caso parte
# dallo stesso stato del simulatore nelle due modalità; si confrontano codice
# d'uscita e uscita (senza le righe di make).
# Uso: banco/prova-make-shellflags.sh   (una riga per prova e ok=N fail=M)
set -uo pipefail
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-t403 VBOXSIM_NETNS=0 VBOXSIM_ACPI_DELAY=0
PR="${PR:-/home/user/pr6}"
OUT=/var/tmp/review-pr6-v2/t403
mkdir -p "$OUT"
ok=0; ko=0

# stato iniziale: vuoto (solo le VM di partenza) o banco creato
prepara() {
  VBoxManage _sim reset; VBoxManage _sim seed
  if [[ "$1" == banco ]]; then (cd "$PR" && make rete-crea) >/dev/null 2>&1; fi
}

caso() {
  local tag="$1" stato="$2"; shift 2
  local m
  for m in pr c; do
    prepara "$stato"
    if [[ "$m" == c ]]; then
      (cd "$PR" && make .SHELLFLAGS=-c "$@" </dev/null) >"$OUT/$tag.$m.txt" 2>&1
    else
      (cd "$PR" && make "$@" </dev/null) >"$OUT/$tag.$m.txt" 2>&1
    fi
    echo $? >"$OUT/$tag.$m.rc"
    grep -v '^make' "$OUT/$tag.$m.txt" | sed -E 's/(UUID|GUID): *[0-9a-f-]+/\1: X/' >"$OUT/$tag.$m.norm"
  done
  local a b
  a="$(cat "$OUT/$tag.pr.rc")"; b="$(cat "$OUT/$tag.c.rc")"
  if [[ "$a" == "$b" ]] && cmp -s "$OUT/$tag.pr.norm" "$OUT/$tag.c.norm"; then
    echo "ok   $tag: rc=$a in tutte e due"; ((ok++))
  else
    echo "FAIL $tag: rc=$a con .SHELLFLAGS della PR, rc=$b con -c"; ((ko++))
  fi
}

caso help                  vuoto help
caso rete-test             vuoto rete-test
caso stato-vuoto           vuoto rete-stato
caso avvia-senza-banco     vuoto rete-avvia
caso nat-argomenti         vuoto rete-nat NODO=x CAVO=boh
caso guasto-lezione        vuoto rete-guasto LEZIONE=1
caso istantanea-senza-nome vuoto rete-istantanea
caso crea                  vuoto rete-crea
caso stato                 banco rete-stato
caso avvia-quali-x         banco rete-avvia QUALI=xx
caso avvia                 banco rete-avvia
caso spegni                banco rete-spegni
caso nat-off               banco rete-nat NODO=net-arch CAVO=off
caso pronto                banco rete-pronto
caso istantanea            banco rete-istantanea NOME=prova
caso ripristina-manca      banco rete-ripristina NOME=nessuna
caso distruggi-no          banco rete-distruggi

echo "ok=$ok fail=$ko"
(( ko == 0 ))
