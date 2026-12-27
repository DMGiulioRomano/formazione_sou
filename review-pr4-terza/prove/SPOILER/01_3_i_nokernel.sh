# ingenua: sfdisk --no-tell-kernel, il kernel non lo sa
d=$(lsblk -dnpo NAME,SERIAL | awk '/2222/{print $1}'); echo 'start=1050624, size=1GiB, name=indici' | sfdisk -a --no-reread --no-tell-kernel --force $d
