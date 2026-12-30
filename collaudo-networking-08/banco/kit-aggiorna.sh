#!/usr/bin/env bash
# kit-aggiorna.sh <repo> <cartella>: la copia del repo che si prova, così una modifica a metà non entra in una prova in corso
set -e; mkdir -p "$2"; (cd "$1" && tar c --exclude=.git .) | tar x -C "$2"; echo "kit: $(cd "$1" && git rev-parse --short HEAD), 08.sh $(sha256sum < "$2/lab/networking/guasti/08.sh" | cut -c1-12)"
