# giusta e diversa: riserva spostata con sfdisk --relocate, partizione allungata con sfdisk -N, partx -u
d=$(lsblk -dnpo NAME,SERIAL | awk '/2222/{print $1}'); sfdisk --relocate gpt-bak-std $d; echo ", +" | sfdisk --no-reread --force -N 1 $d; partx -u $d; xfs_growfs /srv/app | tail -1; df -h /srv/app
