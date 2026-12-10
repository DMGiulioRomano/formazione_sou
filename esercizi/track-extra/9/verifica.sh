#!/bin/bash
# Verifica di port-scanner.sh, da lanciare sulla Rocky.
#
# Uso: verifica.sh [SCRIPT] [TARGET] [ASSENTE]
#   SCRIPT   lo scanner da provare (predefinito ./port-scanner.sh)
#   TARGET   la Debian (predefinito 192.168.77.4)
#   ASSENTE  un indirizzo della rete che nessuno usa (predefinito 192.168.77.99)
#
# Per la prova del servizio muto, sulla Debian deve essere acceso:
#   systemd-socket-activate -l 7000 --accept sleep 1000
# Se non lo è, quella prova viene saltata.
# Esce con 0 se tutte le prove passano, 1 altrimenti.

SCRIPT=${1:-./port-scanner.sh}
T=${2:-192.168.77.4}
ASSENTE=${3:-192.168.77.99}
nome=${SCRIPT##*/}

[[ -x $SCRIPT ]] || { echo "verifica: $SCRIPT non esiste o non è eseguibile" >&2; exit 2; }

file_err=$(mktemp) || exit 2
trap 'rm -f "$file_err"' EXIT

passate=0
fallite=0
saltate=0

# Lancia lo scanner con gli argomenti dati; riempie out, err, codice, secondi.
esegui() {
    local inizio fine
    inizio=$(date +%s)
    out=$(timeout 120 "$SCRIPT" "$@" 2> "$file_err")
    codice=$?
    fine=$(date +%s)
    err=$(< "$file_err")
    secondi=$(( fine - inizio ))
}

# caso DESCRIZIONE CODICE STDOUT [MAX_SECONDI] -- ARGOMENTI...
caso() {
    local descr=$1 atteso_codice=$2 atteso_out=$3 max=${4:-30}
    shift 4
    [[ $1 == -- ]] && shift
    esegui "$@"

    local problemi=() volte
    [[ $codice == "$atteso_codice" ]] || problemi+=("codice $codice, atteso $atteso_codice")
    [[ $out == "$atteso_out" ]] \
        || problemi+=("stdout «${out//$'\n'/ | }», atteso «${atteso_out//$'\n'/ | }»")
    (( secondi <= max )) || problemi+=("$secondi s, al massimo $max")

    if (( atteso_codice >= 2 )); then
        [[ -n $err ]] || problemi+=("nessun messaggio su stderr")
        volte=$(grep -o -F -- "$nome" <<< "$err" | wc -l)
        (( volte == 1 )) || problemi+=("il nome dello script compare $volte volte nel messaggio: «$err»")
    else
        [[ -z $err ]] || problemi+=("stderr non vuoto: «$err»")
    fi

    if (( ${#problemi[@]} == 0 )); then
        printf 'OK     %s\n' "$descr"
        passate=$(( passate + 1 ))
    else
        printf 'ERRORE %s\n' "$descr"
        printf '         - %s\n' "${problemi[@]}"
        fallite=$(( fallite + 1 ))
    fi
}

salta() {
    printf 'SALTATA %s\n         - %s\n' "$1" "$2"
    saltate=$(( saltate + 1 ))
}

echo "Verifica di $SCRIPT, target $T"
echo

echo "== Porte"
caso "da 20 a 25: solo la 22"                0 "22 aperta" 30 -- "$T" 20 25
caso "una porta sola, da 22 a 22"            0 "22 aperta" 30 -- "$T" 22 22
caso "solo la 23, chiusa"                    1 ""          30 -- "$T" 23 23
caso "da 5295 a 5305: niente da fuori"       1 ""          30 -- "$T" 5295 5305
caso "022: la 22, non la 18"                 0 "22 aperta" 30 -- "$T" 022 022

timeout 4 nc -w 2 "$T" 7000 < /dev/null > /dev/null 2>&1
if (( $? == 124 )); then
    caso "da 6998 a 7002, servizio muto: la 7000, e finisce" 0 "7000 aperta" 15 -- "$T" 6998 7002
else
    salta "servizio muto sulla 7000" "non è acceso sulla Debian (systemd-socket-activate -l 7000 --accept sleep 1000)"
fi

echo
echo "== Porte non valide (codice 2)"
caso "porta 0"                               2 "" 5 -- "$T" 0 10
caso "porta 65536"                           2 "" 5 -- "$T" 1 65536
caso "porta 70000"                           2 "" 5 -- "$T" 1 70000
caso "abc"                                   2 "" 5 -- "$T" abc 30
caso "-5"                                    2 "" 5 -- "$T" -5 30
caso "22x"                                   2 "" 5 -- "$T" 22x 30
caso "porta vuota"                           2 "" 5 -- "$T" "" 30
caso "intervallo rovesciato, da 25 a 20"     2 "" 5 -- "$T" 25 20
caso "18446744073709551617 (overflow)"       2 "" 5 -- "$T" 1 18446744073709551617

echo
echo "== Argomenti e host (codice 2)"
caso "nessun argomento"                      2 "" 5 --
caso "un solo estremo"                       2 "" 5 -- "$T" 20
caso "un argomento in più"                   2 "" 5 -- "$T" 20 25 30
caso "host vuoto"                            2 "" 5 -- "" 20 25
caso "host -h"                               2 "" 5 -- -h 20 25
caso "host nonesiste.invalid"                2 "" 5 -- nonesiste.invalid 20 25

echo
echo "== Chi non risponde (codice 3)"
caso "$ASSENTE, da 20 a 25: finisce e lo dice" 3 "" 30 -- "$ASSENTE" 20 25

echo
echo "== Uso in una pipe"
righe=$(timeout 60 "$SCRIPT" "$T" 20 25 2> /dev/null | wc -l)
if (( righe == 1 )); then
    printf 'OK     %s\n' "| wc -l conta solo le porte aperte"
    passate=$(( passate + 1 ))
else
    printf 'ERRORE %s\n         - %s\n' "| wc -l conta solo le porte aperte" "$righe righe, attesa 1"
    fallite=$(( fallite + 1 ))
fi

echo
echo "Passate: $passate · fallite: $fallite · saltate: $saltate"
(( fallite == 0 ))
