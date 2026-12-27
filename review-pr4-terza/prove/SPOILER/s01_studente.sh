# Lezione 01 da studente: i problemi che p01_* non copre (01 2 con fdisk interattivo, pulizia), e i comandi citati nella lezione.
d=$(lsblk -dnpo NAME,SERIAL | awk '/1111/{print $1}'); prepara 01 2 | grep -c '│'
printf 'o\nn\np\n1\n\n+256M\nn\np\n2\n\n+256M\nn\np\n3\n\n+512M\nn\ne\n\n\nn\n\n+256M\nn\n\n+256M\na\n1\nt\n2\n82\nt\n5\n8e\nw\n' | fdisk $d 2>&1 | tail -4; lsblk $d; verifica 01 2 --dettagli | grep -v '^  ok'
titolo pulizia; prepara 01 pulizia | tail -22; lsblk -f; systemctl list-units 'lab-occupa-*' --plain --no-legend
wipefs -a $d; echo "wipefs in uso: $?"; systemctl stop lab-occupa-archivio; umount /srv/archivio; for x in $(d1) $(d2) $(d3); do wipefs -a $x[0-9]* $x 2>&1 | tail -2; blockdev --rereadpt $x; done; verifica 01 pulizia --dettagli | grep -v '^  ok'
titolo 'gabbia del 01 4: gli esempi della lezione'; truncate -s 512M /tmp/a.img /tmp/b.img; losetup -f --show -P /tmp/a.img; losetup -d /dev/loop0; echo $?; rm -f /tmp/a.img /tmp/b.img
man -k partition | head -12; man sfdisk | grep -c dump; ls -l /dev/disk/by-partuuid | wc -l; prepara azzera | tail -2
