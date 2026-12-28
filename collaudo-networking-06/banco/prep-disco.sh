#!/usr/bin/env bash
# prep-disco.sh <immagine.qcow2> <script> [argomento]: lancia lo script in un chroot sul disco dell'immagine.
# Riscritto nella review: la versione del collaudo montava /proc, /sys e /dev dell'host con --rbind e in uscita
# faceva «umount -R || true; rm -rf». Se lo smontaggio falliva (gpg-agent di pacman-key ancora vivo), rm cancellava
# i nodi di /dev dell'host. Qui: spazi dei nomi di mount e PID propri, /dev proprio, e niente rm ricorsivo.
set -euo pipefail
img=$(readlink -f "$1"); s=$(readlink -f "$2"); shift 2
d=$(mktemp -d /tmp/claude-0/s/456370248391/scratchpad/vm/disco.XXXX); mkdir "$d/m"; l=
fine() { [ -z "$l" ] || losetup -d "$l" || true; rm -f "$d/raw"; rmdir "$d/m" "$d" || echo "da guardare: $d" >&2; }
trap fine EXIT
qemu-img convert -O raw "$img" "$d/raw"
off=$(sfdisk -J "$d/raw" | python3 -c 'import json,sys; p=max(json.load(sys.stdin)["partitiontable"]["partitions"],key=lambda p:p["size"]); print(p["start"]*512)')
l=$(losetup -f --show -o "$off" "$d/raw")
# Con --pid --kill-child, quando lo script finisce muore anche ciò che ha lasciato acceso; i mount spariscono con lo spazio dei nomi
unshare --mount --pid --fork --kill-child --propagation private bash -euc '
  l=$1 m=$2 s=$3; shift 3
  mount "$l" "$m"; mount -t proc proc "$m/proc"; mount -t tmpfs dev "$m/dev"; mkdir "$m/dev/pts" "$m/dev/shm"
  for n in "null 1 3" "zero 1 5" "full 1 7" "random 1 8" "urandom 1 9" "tty 5 0"; do set -- "$@"; read -r a b c <<< "$n"; mknod -m 666 "$m/dev/$a" c "$b" "$c"; done
  ln -s /proc/self/fd "$m/dev/fd"; cp "$s" "$m/root/p.sh"
  rc=0; chroot "$m" bash /root/p.sh "$@" || rc=$?; rm "$m/root/p.sh"; sync; exit $rc' _ "$l" "$d/m" "$s" "$@"
losetup -d "$l"; l=
qemu-img convert -O qcow2 "$d/raw" "$img.nuova"; mv "$img.nuova" "$img"
