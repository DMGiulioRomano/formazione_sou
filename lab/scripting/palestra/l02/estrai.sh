#!/usr/bin/env bash

ARCHIVIO=$1
CARTELLA=$2

mkdir -p "$CARTELLA"

if [ "$#" != 2 ]; then
    exit 1
fi

if ! [[ $1 =~ .*\.(tar|gz|tgz) ]]; then
    echo "formato non supportato" && exit 2
fi

[ -e "$ARCHIVIO" ] || { echo "L'archivio non esiste" && exit 3; }

NEW_AR="$CARTELLA/${ARCHIVIO##*/}"

cp "$ARCHIVIO" "$NEW_AR"

if [[ $ARCHIVIO =~ .*\.(gz|tgz) ]]; then
    gzip -d "$NEW_AR"
fi

tar -xvf "${ARCHIVIO%%\.*}.tar"

