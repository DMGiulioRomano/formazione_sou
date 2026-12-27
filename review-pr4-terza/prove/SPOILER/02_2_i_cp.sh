# ingenua: cp -r, i messaggi cambiano proprietario e data
cd /; p=$(findmnt -no SOURCE /srv/posta); cp -r /srv/posta /root/posta; umount /srv/posta; mkfs.ext4 -q -F -N 60000 -L POSTA $p; mount $p /srv/posta; cp -r /root/posta/maildrop /srv/posta/
