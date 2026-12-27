# giusta: tar con numeri di proprietario, ext4 con un inode ogni 4 KiB
cd /; p=$(findmnt -no SOURCE /srv/posta); tar --numeric-owner --acls --xattrs -C /srv/posta --exclude=./lost+found -cf /root/posta.tar .; umount /srv/posta; mkfs.ext4 -q -F -N 60000 -L POSTA -m 0 $p; mount $p /srv/posta; tar --numeric-owner -C /srv/posta -xpf /root/posta.tar; df -i /srv/posta
