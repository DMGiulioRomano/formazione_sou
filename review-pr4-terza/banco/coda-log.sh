#!/bin/bash
# coda-log.sh: le righe nuove di ogni log, in corso (vivi/) o finito (log/)
L=${L:-180}; for f in /home/user/rev/review-pr4-terza/log/*.log /home/user/banco/vivi/*.log; do [ -f "$f" ] || continue; n=$(basename "$f"); l=$(wc -l <"$f"); v=$(cat /home/user/banco/run/visti/$n 2>/dev/null || echo 0); ((l < v)) && v=0; ((l > v)) && { echo "=== $n ($l righe)"; tail -n +$((v + 1)) "$f" | cut -c1-$L; }; echo $l >/home/user/banco/run/visti/$n; done; uptime
