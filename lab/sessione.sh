#!/usr/bin/env bash
# Registra il terminale durante una lezione, così Claude legge i comandi e gli
# output senza che io li incolli. Si apre sul Mac, prima di entrare in una VM.
#
#   lab/sessione.sh avvia    apre una shell registrata (si chiude con exit)
#   lab/sessione.sh stato    dice se la registrazione è attiva (0 sì, 1 no)
#   lab/sessione.sh leggi    stampa solo ciò che è nuovo dall'ultima lettura
#   lab/sessione.sh tutto    ristampa la sessione intera, senza spostare il segno
set -euo pipefail

CARTELLA="${SESSIONE_DIR:-$HOME/.local/state/formazione-sou}"
FILE="$CARTELLA/sessione.txt"
SEGNO="$CARTELLA/segno"
TESTA=50    # oltre TESTA + CODA righe nuove si stampano solo inizio e fine
CODA=100

attiva() { pgrep -f "script -q -F $FILE" > /dev/null; }

# Toglie sequenze di controllo del terminale, caratteri cancellati e
# riscritture della stessa riga.
pulisci() {
  perl -pe '
    s/\e\][^\a\e]*(?:\a|\e\\)//g;        # titolo della finestra
    s/\e\[[0-9;?<=>]*[ -\/]*[@-~]//g;    # colori e movimenti del cursore
    s/\e[()][A-Z0-9]//g; s/\e[=>78cDEHMNOZ]//g;
    s/\r+\n/\n/; s/\s*\r+$//;
    1 while s/[^\x08\r\n]\x08//;
    s/^.*\r(?=[^\r\n])//;
    s/[\x00-\x08\x0b-\x1f\x7f]//g;
    s/[ \t]+$//;
  ' | cat -s
}

avvia() {
  if [[ -n "${SESSIONE_ATTIVA:-}" ]] || attiva; then
    echo "La registrazione è già attiva." >&2
    exit 1
  fi
  mkdir -p "$CARTELLA"
  chmod 700 "$CARTELLA"
  if [[ -f "$FILE" ]]; then mv "$FILE" "$FILE.precedente"; fi
  echo 0 > "$SEGNO"
  echo "Registro in $FILE. Per chiudere: exit"
  SESSIONE_ATTIVA=1 exec script -q -F "$FILE"
}

stato() {
  if attiva; then echo "attiva"; else echo "non attiva"; return 1; fi
}

leggi() {
  local da fino testo righe
  [[ -f "$FILE" ]] || { echo "Nessuna sessione: lab/sessione.sh avvia" >&2; exit 1; }
  da="$(cat "$SEGNO" 2> /dev/null || echo 0)"
  fino="$(wc -c < "$FILE" | tr -d ' ')"
  if (( fino <= da )); then echo "(niente di nuovo)"; return; fi

  testo="$(tail -c "+$((da + 1))" "$FILE" | head -c "$((fino - da))" | pulisci)"
  righe="$(wc -l <<< "$testo" | tr -d ' ')"
  if (( righe <= TESTA + CODA )); then
    printf '%s\n' "$testo"
  else
    sed -n "1,${TESTA}p" <<< "$testo"
    echo "[… $((righe - TESTA - CODA)) righe saltate; quelle con un errore:]"
    sed -n "$((TESTA + 1)),$((righe - CODA))p" <<< "$testo" \
      | grep -n -i -E 'error|fail|fallit|fatal|denied|negat|not found|non trovat|no such|file o directory|cannot|impossibile|unable|refused|rifiutat' \
      | tail -n 20 || true
    echo "[… fine delle righe saltate]"
    tail -n "$CODA" <<< "$testo"
  fi
  echo "$fino" > "$SEGNO"
}

case "${1:-}" in
  avvia) avvia ;;
  stato) stato ;;
  leggi) leggi ;;
  tutto) pulisci < "$FILE" ;;
  *) sed -n '5,8s/^#   //p' "$0" >&2; exit 2 ;;
esac
