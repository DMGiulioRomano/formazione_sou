#!/bin/bash
# lancia_riavvio.sh VM NN P SOLUZIONE: una prova con riavvio, in fila con gli altri casi della VM
exec 8>/home/user/banco/run/$1.lock; flock 8; exec /home/user/rev/review-pr4-terza/prove/riavvio.sh "$@"
