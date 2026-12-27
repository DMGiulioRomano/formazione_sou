# giusta: e2fsck -fy, i nomi dalla prima riga, l'albero rimesso con install -d
systemctl stop lab-occupa-archivio; umount /srv/archivio; d=$(findfs LABEL=ARCHIVIO); e2fsck -fy $d >/dev/null; mount /srv/archivio; cd /srv/archivio; install -d -o root -g amministrazione -m 2770 fatture
for f in lost+found/*; do [ -f "$f" ] && mv "$f" "fatture/$(sed -n '1s/^Fattura n\. //p' "$f").txt"; done; ls -A lost+found | head; ls fatture | wc -l; stat -c '%U %G %a' fatture/* | sort | uniq -c
