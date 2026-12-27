# giusta: dimensione in percentuale dell'origine, UUID nuovo invece di nouuid
lvcreate -y -s -n lvapp-prima -l 40%ORIGIN vgapp/lvapp; mkdir -p /srv/app-prima; mount -o nouuid /dev/vgapp/lvapp-prima /srv/app-prima; umount /srv/app-prima; xfs_admin -U generate /dev/vgapp/lvapp-prima; mount -o ro /dev/vgapp/lvapp-prima /srv/app-prima; lvs vgapp; findmnt /srv/app-prima
