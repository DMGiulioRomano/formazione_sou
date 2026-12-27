# giusta: pvcreate con l'UUID, poi vgcfgrestore senza file, montaggio con systemd
m=$(pvs -o pv_uuid,pv_name 2>/dev/null | awk '/unknown/{print $1}'); b=$(lsblk -dnpo NAME,SERIAL | awk '/2222/{print $1}'); pvcreate -y --norestorefile --uuid $m $b; vgcfgrestore vgdati; vgchange -ay vgdati; systemctl start srv-db.mount
