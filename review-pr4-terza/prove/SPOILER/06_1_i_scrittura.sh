# ingenua: 200 MiB e montato in scrittura
lvcreate -y -s -n lvapp-prima -L 200M vgapp/lvapp; mkdir -p /srv/app-prima; mount -o nouuid /dev/vgapp/lvapp-prima /srv/app-prima; lvs vgapp; findmnt /srv/app-prima
