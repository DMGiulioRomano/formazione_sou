#!/usr/bin/env bash
# SPOILER. Lo script lanciato mentre la Rocky si sta avviando: uno dopo l'altro, senza aspettare, finché dice «guasto pronto».
# Parte dal sito sano e dal guasto già messo.
cd "$(dirname "$0")"; . ./SPOILER-m.sh
giro() { T 'systemctl reboot' 2>/dev/null; sleep ${1:-10}; for i in $(seq 25); do o="$(G | tail -3 | grep -vE 'password chieste|make:' | cut -c1-200)"; echo "[$(date +%T)] $o"; case $o in *'guasto pronto'*) break;; esac; done; stato7; }
for c in "$@"; do echo "== $c: riavvio, e lanci di fila"; [ $c = sano ] && ./SPOILER-casi07.sh buono > /dev/null 2>&1; giro; done; echo "FINE [$(date +%T)]"
