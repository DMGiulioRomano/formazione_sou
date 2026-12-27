#!/bin/bash
# lancia_problema.sh VM NN P: un problema, in fila con gli altri casi della VM (S= e CODA= si esportano)
exec 8>/home/user/banco/run/$1.lock; flock 8; exec /home/user/rev/review-pr4-terza/prove/problema.sh "$@"
