#!/usr/bin/env bash

ARCHIVIO="$1"
CARTELLA="$2"

[ "$#" != 2 ] && exit 1
[ -e "$ARCHIVIO" ] || { echo "L'archivio non esiste" && exit 3; }
if ! [[ $1 =~ .*\.(tar|gz|tgz) ]]; then
    echo "formato non supportato" && exit 2
fi

mkdir -p "$CARTELLA"
BASE_AR="${ARCHIVIO##*/}"
cp "$ARCHIVIO" "$CARTELLA/$BASE_AR"

if [[ $ARCHIVIO =~ .*\.(gz|tgz) ]]; then
    gzip -d "$CARTELLA/$BASE_AR" || { echo "$0: gzip: L'estrazione non è andata a buon fine, verifica il file" && exit 4; }
    BASE_AR=${BASE_AR/%.gz/}
    BASE_AR=${BASE_AR/%.tgz/.tar}
fi

if [[ "$CARTELLA/$BASE_AR" == *\.tar ]]; then
    (cd "$CARTELLA" && tar -xvf "$BASE_AR") || { echo "$0: tar: L'archivio non è andato a buon fine, verifica il file" && exit 5; }
fi

