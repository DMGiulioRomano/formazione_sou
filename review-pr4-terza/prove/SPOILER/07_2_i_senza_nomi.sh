# ingenua: ripara e lascia i nomi con il cancelletto
systemctl stop lab-occupa-archivio; umount /srv/archivio; fsck -y LABEL=ARCHIVIO >/dev/null; mount /srv/archivio; cd /srv/archivio; install -d -o root -g amministrazione -m 2770 fatture; mv lost+found/* fatture/
