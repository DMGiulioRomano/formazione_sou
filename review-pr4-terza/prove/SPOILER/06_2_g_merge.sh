# giusta: merge a volume smontato
systemctl stop lab-occupa-app; umount /srv/app; lvconvert --merge vgapp/lvapp-prima; lvs -a vgapp; mount /srv/app
