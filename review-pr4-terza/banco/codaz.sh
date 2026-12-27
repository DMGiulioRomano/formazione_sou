#!/bin/bash
# codaz.sh: la coda della 9.8 in ordine di importanza
P=/home/user/rev/review-pr4-terza/prove; exec 8>/home/user/banco/run/z.lock; flock 8
PR=/tmp/claude-0/s/702141219072/scratchpad/prop
PROP=$PR $P/problema.sh z 05 1; PROP=$PR $P/problema.sh z 04 3
$P/lez11.sh z; $P/riavvio.sh z 07 4 07_4_g_label; $P/riavvio.sh z 08 4 08_4_g_indice; $P/riavvio.sh z 08 3 08_3_g_grubby; $P/riavvio.sh z 09 4 09_4_g_requires
for x in "06 3" "07 1" "07 2" "07 3" "08 1" "10 2" "10 3" "09 1" "10 1" "10 4" "09 2" "06 2" "04 1" "04 2" "02 2"; do set -- $x; $P/problema.sh z $1 $2; done
$P/riavvio.sh z 08 3 08_3_i_solo_uno; $P/riavvio.sh z 08 4 08_4_i_reboot; $P/riavvio.sh z 07 4 07_4_i_nofail; $P/riavvio.sh z 09 4 09_4_i_solo_sleep
