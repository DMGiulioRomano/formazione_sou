#!/usr/bin/env bash

set -o pipefail

ARCHIVIO="$1"
CARTELLA="$2"

[ "$#" != 2 ] && exit 1
[ -e "$ARCHIVIO" ] || { echo "L'archivio non esiste" >&2 && exit 3; }
if ! [[ $1 =~ .*\.(tar|gz|tgz)$ ]]; then
    echo "formato non supportato" >&2 && exit 2
fi

mkdir -p "$CARTELLA"
NOME="${ARCHIVIO##*/}"

if [[ $(file -b --mime-type "$ARCHIVIO") == *-tar ]]; then
    tar -xvC "$CARTELLA" -f "$ARCHIVIO" || { echo "$0: tar: L'archivio non è andato a buon fine, verifica il file" >&2 && exit 5; }
elif [[ $(file -bz --mime-type "$ARCHIVIO") == *-tar ]]; then
    gzip -dc "$ARCHIVIO" | tar -xvC "$CARTELLA" -f - || { echo "$0: gzip o tar: estrazione fallita, verifica il file" >&2 && exit 5; }
else
    [ -e "$CARTELLA/${NOME%.*}" ] && { echo "$0: esiste già il file nella cartella selezionata" >&2 && exit 6;  }
    gzip -dc "$ARCHIVIO" > "$CARTELLA/${NOME%.*}" || { echo "$0: gzip: L'estrazione non è andata a buon fine, verifica il file" >&2 && exit 4; }
fi


