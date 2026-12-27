titolo "mkfs.xfs esce con 1 a metà scenario: cosa vede chi studia?"
mkdir -p /root/finti; for c in mkfs.xfs sfdisk useradd; do for r in 1 3 4 5; do rm -f /root/finti/*; printf '#!/bin/bash\n[[ "$*" == *-J* ]] && exec /usr/sbin/%s "$@"\necho "%s: guasto finto" >&2; exit %s\n' $c $c $r >/root/finti/$c; chmod +x /root/finti/$c
 echo; echo "== $c esce con $r"; PATH=/root/finti:$PATH $K/prepara.sh 03 4 </dev/null 2>&1 | tail -4; echo "uscita ${PIPESTATUS[0]}"; done; done; rm -rf /root/finti
titolo "disco di sistema pieno"
dd if=/dev/zero of=/riempi bs=1M status=none; df -h / | tail -1; cp /etc/fstab /root/fstab.ok 2>/dev/null; prepara 04 3 2>&1 | tail -4; cmp /etc/fstab /root/fstab.ok; wc -c /etc/fstab; prepara azzera 2>&1 | tail -5; wc -c /etc/fstab; rm -f /riempi; prepara azzera | tail -3; cat /etc/fstab
