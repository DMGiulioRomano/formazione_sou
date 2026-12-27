#!/bin/bash
# confronta.sh PRIMA DOPO: cosa è cambiato, un blocco per file.
for f in "$1"/*; do n=${f##*/}; if ! cmp -s "$f" "$2/$n"; then echo "--- $n"; diff "$f" "$2/$n" | grep '^[<>]' | cut -c1-230 | head -${3:-25}; fi; done
