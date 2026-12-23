#!/bin/bash
# come si usa: port-scanner.sh HOST [INIZIO FINE]
# Senza intervallo il default provs le porte da 1 a 1024.
# Codici exit stuatus:  0 porte aperte trovate, 
#                       1 nessuna porta aperta, 
#                       2 uso sbagliato,
#                       3 host non raggiungibile (nessuna porta ha risposto).

nome=${0##*/}
uso() { echo "uso: $nome HOST [INIZIO FINE]" >&2; exit 2; }
errore() { echo "$nome: $1" >&2; exit 2; }

# tutte i controlli per vedre se la porta è corretta 1-65535, lunghezza comando <= 5, ci devono essere solo numeri e non deve essere vuoto
controlla_porta() {
    [[ -n $1 ]] || errore "$2 vuoto"
    [[ $1 != *[!0-9]* ]] || errore "$2 non è un numero: $1"
    (( ${#1} <= 5 )) || errore "$2 fuori intervallo (1-65535): $1"
    (( 10#$1 >= 1 && 10#$1 <= 65535 )) || errore "$2 fuori intervallo (1-65535): $1"
}
# stato di controllo argomenti
case $# in
    1) inizio=1;  fine=1024 ;;
    3) inizio=$2; fine=$3 ;;
    *) uso ;;
esac
host=$1

[[ -n $host ]]       || errore "host vuoto"
[[ $host != -* ]]    || errore "host non valido: $host"
getent ahosts "$host" > /dev/null || errore "host sconosciuto: $host"

controlla_porta "$inizio" "INIZIO"
controlla_porta "$fine" "FINE"
# evitando i famosi ottali per sbaglio
inizio=$(( 10#$inizio ))
fine=$(( 10#$fine ))

(( inizio <= fine )) || errore "INIZIO ($inizio) maggiore di FINE ($fine)"


trovate=0     # almeno una porta aperta
risposto=0    # almeno una porta ha risposto (aperta o rifiutata)
for (( porta = inizio; porta <= fine; porta++ )); do
    # Cattura lo stderr di nc e butta lo stdout: prima 2>&1, poi > /dev/null.
    # LC_ALL=C forza i messaggi di nc in inglese, così il confronto con "Connection refused" funziona anche su un sistema in italiano
    msg=$(LC_ALL=C timeout 3 nc -w 2 "$host" "$porta" < /dev/null 2>&1 > /dev/null)
    codice=$?
    if [ "$codice" -eq 0 ] || [ "$codice" -eq 124 ]; then echo "$porta aperta"
        trovate=1; risposto=1
    elif [[ $msg == *"Connection refused"* ]]; then risposto=1
    fi
done

if (( trovate )); then exit 0
elif (( risposto )); then exit 1
else
    echo "$nome: host non raggiungibile: $host (nessuna porta ha risposto)" >&2; exit 3
fi
