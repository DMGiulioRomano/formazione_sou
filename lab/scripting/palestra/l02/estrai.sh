#!/usr/bin/env bash

ARCHIVIO=$1
CARTELLA=$2

[ "$#" != 2 ] && exit 1
[ -e "$ARCHIVIO" ] || { echo "L'archivio non esiste" && exit 3; }
if ! [[ $1 =~ .*\.(tar|gz|tgz) ]]; then
    echo "formato non supportato" && exit 2
fi

mkdir -p "$CARTELLA"
BASE_AR="${ARCHIVIO##*/}"
cp "$ARCHIVIO" "$CARTELLA/$BASE_AR"

if [[ $ARCHIVIO =~ .*\.(gz|tgz) ]]; then
    gzip -d "$CARTELLA/$BASE_AR"
fi

if [[ $ARCHIVIO == *\.@(tar|tgz)* ]]; then
    (cd "$CARTELLA" && tar -xvf "${BASE_AR%%\.*}.tar")
fi

