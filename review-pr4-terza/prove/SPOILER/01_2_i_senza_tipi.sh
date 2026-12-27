# ingenua: dimensioni giuste, ma tipi e partizione attiva dimenticati
d=$(lsblk -dnpo NAME,SERIAL | awk '/1111/{print $1}'); printf 'label: dos\nstart=2048,size=256MiB\nsize=256MiB\nsize=512MiB\ntype=5\nsize=256MiB\nsize=256MiB\n' | sfdisk -q $d; lsblk $d
