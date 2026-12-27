# I difetti dei correttori corretti dai commit: stesso stato, correttore di prima e della PR.
S=/tmp/sol
titolo "407954d: 01 4 con uno script che non scrive niente"
zitto $K/prepara.sh 01 4; mkdir -p $K/palestra/l01; printf '#!/bin/bash\n(($# == 2)) && [[ -b $1 && -b $2 && $1 != "$2" ]] || exit 2\nexit 0\n' >$K/palestra/l01/clona-schema.sh; chmod +x $K/palestra/l01/clona-schema.sh
mkdir -p $V/prima-407954d/palestra/l01; cp $K/palestra/l01/clona-schema.sh $V/prima-407954d/palestra/l01/
for k in $V/prima-407954d $K; do echo "== $k"; $k/verifica.sh 01 4 --dettagli 2>&1 | grep -i 'GUID\|identificativo\|jq\|Passate'; done; rm -f $K/palestra/l01/clona-schema.sh
titolo "b0afe31: 03 4 con la cartella di anna"
zitto $K/prepara.sh 03 4; echo "UUID=$(blkid -L PROGETTI | xargs blkid -s UUID -o value) /srv/progetti xfs nodev,nosuid 0 0" >>/etc/fstab; systemctl daemon-reload; mount /srv/progetti; chown anna:sviluppo /srv/progetti; chmod 3770 /srv/progetti
for k in $V/prima-b0afe31 $K; do echo "== $k"; $k/verifica.sh 03 4 --dettagli 2>&1 | grep -A2 '^  NO\|Passate'; done
titolo "711a424 e 9b0cc8c: 05 2 con il filesystem cresciuto in parte, e poi tutto"
zitto $K/prepara.sh 05 2; vgextend -q -y vgdati $(d2); lvextend -q -L 3G vgdati/lvdb; xfs_growfs -D $((2900 * 256)) /srv/db >/dev/null
for k in $V/prima-711a424 $V/prima-9b0cc8c $K; do echo "== $k"; $k/verifica.sh 05 2 --dettagli 2>&1 | grep -A2 '^  NO\|Passate'; done; xfs_growfs /srv/db >/dev/null; echo "-- cresciuto tutto"
for k in $V/prima-711a424 $V/prima-9b0cc8c $K; do echo "== $k"; $k/verifica.sh 05 2 --dettagli 2>&1 | grep -A2 '^  NO\|Passate'; done
