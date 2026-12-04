#!/usr/bin/env bash

set -o pipefail

ARCHIVIO="$1"
CARTELLA="$2"

[ "$#" != 2 ] && exit 1
[ -e "$ARCHIVIO" ] || { echo "L'archivio non esiste" && exit 3; }
if ! [[ $1 =~ .*\.(tar|gz|tgz)$ ]]; then
    echo "formato non supportato" && exit 2
fi

mkdir -p "$CARTELLA"
NOME="${ARCHIVIO##*/}"

if [[ "$NOME" == *.tar ]]; then
    tar -xvC "$CARTELLA" -f "$ARCHIVIO" || { echo "$0: tar: L'archivio non è andato a buon fine, verifica il file" && exit 5; }
elif [[ $NOME == *.tar.gz || $NOME == *.tgz ]]; then
    gzip -dc "$ARCHIVIO" | tar -xvC "$CARTELLA" -f - || { echo "$0: gzip o tar: estrazione fallita, verifica il file" && exit 5; }
else
    gzip -dc "$ARCHIVIO" > "$CARTELLA/${NOME%.gz}" || { echo "$0: gzip: L'estrazione non è andata a buon fine, verifica il file" && exit 4; }
fi
