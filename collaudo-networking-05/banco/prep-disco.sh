#!/usr/bin/env bash
# prep-disco.sh <immagine.qcow2> <script> [argomento]: lancia lo script in un chroot sul disco dell'immagine
set -e; img=$1; s=$2; shift 2; d=$(mktemp -d /home/user/vm/disco.XXXX); mkdir $d/m
trap 'umount -R $d/m 2>/dev/null || true; [ -n "$l" ] && losetup -d $l; rm -rf $d' EXIT
qemu-img convert -O raw $img $d/raw; l=$(losetup -f --show $d/raw)
off=$(sfdisk -J $l | python3 -c 'import json,sys; p=max(json.load(sys.stdin)["partitiontable"]["partitions"],key=lambda p:p["size"]); print(p["start"]*512)')
losetup -d $l; l=$(losetup -f --show -o $off $d/raw)
mount $l $d/m; for x in proc sys dev; do mount --rbind /$x $d/m/$x; mount --make-rslave $d/m/$x; done
cp $s $d/m/root/p.sh; chroot $d/m bash /root/p.sh "$@"; rm $d/m/root/p.sh; umount -R $d/m; losetup -d $l; l=
qemu-img convert -O qcow2 $d/raw $img
