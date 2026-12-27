# giusta e diversa: sfdisk con uno script
d=$(lsblk -dnpo NAME,SERIAL | awk '/1111/{print $1}'); printf 'label: dos\nstart=2048,size=256MiB,type=83,bootable\nsize=256MiB,type=82\nsize=512MiB,type=83\ntype=5\nsize=256MiB,type=8e\nsize=256MiB,type=83\n' | sfdisk -q $d; lsblk $d
