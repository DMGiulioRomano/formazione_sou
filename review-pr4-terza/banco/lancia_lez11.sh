#!/bin/bash
# lancia_lez11.sh VM: la lezione 11, in fila con gli altri casi della VM
exec 8>/home/user/banco/run/$1.lock; flock 8; exec /home/user/rev/review-pr4-terza/prove/lez11.sh $1
