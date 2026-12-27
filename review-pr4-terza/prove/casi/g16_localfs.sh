# local-fs.target dopo azzera: chi lo spegne, e che effetto ha?
echo "all'inizio: $(systemctl is-active local-fs.target)"
for s in "01 1" "03 2" "05 2" "07 3"; do $K/prepara.sh $s >/dev/null 2>&1 </dev/null; a=$(systemctl is-active local-fs.target); $K/prepara.sh azzera >/dev/null 2>&1; echo "$s: dopo prepara $a, dopo azzera $(systemctl is-active local-fs.target)"; systemctl start local-fs.target; done
titolo "lo stesso con un umount qualsiasi, senza il kit"
truncate -s 400M /root/x.img; mkfs.xfs -q /root/x.img; mkdir -p /mnt/x; echo "/root/x.img /mnt/x xfs loop 0 0" >>/etc/fstab; systemctl daemon-reload; systemctl start mnt-x.mount; echo "montato: $(systemctl is-active local-fs.target)"; umount /mnt/x; sleep 1; echo "umount di una riga di fstab: $(systemctl is-active local-fs.target)"
sed -i '\|/mnt/x|d' /etc/fstab; systemctl daemon-reload
titolo "effetti"; systemctl is-active local-fs.target; systemctl is-system-running; systemctl restart crond && echo "crond riparte"; systemctl is-active local-fs.target; systemctl restart httpd && echo "httpd parte"; systemd-run -q --wait true && echo "systemd-run ok"; systemctl start local-fs.target; systemctl is-active local-fs.target
