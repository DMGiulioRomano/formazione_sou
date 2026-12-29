#!/usr/bin/env bash
# SPOILER. Lo script corretto lanciato mentre la Rocky del banco intero si avvia: prima con il sito sano, poi con il guasto già messo.
cd "$(dirname "$0")"; export KIT=${CORRETTO:-/home/user/pr23c} PATH="$LAV/vm/bin32:$PATH"; . ./amb.sh
G() { ./guasto.exp 07 remoto 2>&1 | tr -d '\r' | grep -vE '^spawn|^$|Password di|password chieste|make:' | cut -c1-170; }
for c in sano guastata; do echo "== $c: riavvio, e lanci di fila"; R 'sudo systemctl reboot' 2>/dev/null; sleep 8; for i in $(seq 60); do o="$(G | tail -2)"; echo "[$(date +%T)] $o"; case $o in *'guasto pronto'*) break;; esac; sleep 2; done
  $S remoto@192.168.56.10 'curl -sS -m 5 http://sito.filiale.internal/; echo "dalla Arch: codice $?"'; done
