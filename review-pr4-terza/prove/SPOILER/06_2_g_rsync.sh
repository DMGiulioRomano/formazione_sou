# giusta e diversa: copia dallo snapshot, poi lo toglie, senza merge
systemctl stop lab-occupa-app; mkdir -p /root/s; mount -o ro,nouuid /dev/vgapp/lvapp-prima /root/s; find /srv/app -mindepth 1 -delete; cp -a /root/s/. /srv/app/; umount /root/s; lvremove -y vgapp/lvapp-prima; lvs -a vgapp
