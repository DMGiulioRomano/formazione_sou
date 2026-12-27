for v in prima-3bbfbb9 PR; do KIT=$V/$v; [ $v = PR ] && KIT=$K
 titolo "$v: dmsetup linear su D1"
 dmsetup create mio --table "0 204800 linear $(d1) 0"; dmsetup create mio2 --table "0 2048 linear /dev/mapper/mio 0"
 prepara azzera; dmsetup ls; dmsetup remove mio2; dmsetup remove mio;  prepara azzera | tail -2; done
titolo "PR: scenario 05 2 montato e un dm su D3: cosa è già successo quando si ferma?"
KIT=$K; zitto $K/prepara.sh 05 2; dmsetup create mio --table "0 204800 linear $(d3) 0"; vgs; grep srv /etc/fstab; prepara azzera; vgs; grep srv /etc/fstab; lsblk -no NAME,FSTYPE $(d1); dmsetup remove mio; prepara azzera | tail -2
titolo "PR: volume cifrato"; command -v cryptsetup mdadm
if command -v cryptsetup; then printf pw | cryptsetup -q luksFormat --pbkdf pbkdf2 --iter-time 100 $(d1) -; printf pw | cryptsetup open $(d1) segreto -; prepara azzera; cryptsetup close segreto; prepara azzera | tail -2; fi
titolo "PR: loop aperto a mano su una partizione di D1"
printf 'label: gpt\nstart=2048,size=204800\n' | sfdisk -q $(d1); udevadm settle; l=$(losetup -f --show $(d1)1); mkfs.ext4 -q $l; mkdir -p /mnt/x; mount $l /mnt/x; echo ciao >/mnt/x/f; findmnt /mnt/x; prepara azzera; umount /mnt/x; prepara azzera; losetup -a; sync; blkid -p $(d1); losetup -D;  prepara azzera | tail -1
