set -e
M=m-rocky
cp /etc/resolv.conf $M/etc/resolv.conf 2>/dev/null || true
mkdir -p $M/root/ca; cp /root/.ccr/ca-bundle.crt $M/root/ca/ca.crt
for d in dev proc sys; do mountpoint -q $M/$d || mount --bind /$d $M/$d; done
rm -rf /tmp/yr; mkdir -p $M/etc/yum.repos.d.off; mv $M/etc/yum.repos.d/*.repo $M/etc/yum.repos.d.off/ 2>/dev/null || true
for r in BaseOS AppStream; do printf "[$r]\nname=$r\nbaseurl=https://dl.rockylinux.org/vault/rocky/9.8/$r/x86_64/os/\ngpgcheck=1\ngpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-Rocky-9\nsslcacert=/root/ca/ca.crt\n"; done > $M/etc/yum.repos.d/v.repo
chroot $M env https_proxy="$HTTPS_PROXY" HTTPS_PROXY="$HTTPS_PROXY" dnf install -y -q tcpdump traceroute nmap-ncat bind-utils nftables firewalld 2>&1 | tail -5
chroot $M rpm -q tcpdump traceroute nmap-ncat firewalld nftables
rm -f $M/etc/yum.repos.d/v.repo; mv $M/etc/yum.repos.d.off/*.repo $M/etc/yum.repos.d/; rmdir $M/etc/yum.repos.d.off; rm -rf $M/root/ca
chroot $M useradd -m -G wheel remoto || true
echo 'remoto:remoto' | chroot $M chpasswd; echo 'root:root' | chroot $M chpasswd
for u in root home/remoto; do mkdir -p $M/$u/.ssh; cp key.pub $M/$u/.ssh/authorized_keys; chmod 700 $M/$u/.ssh; chmod 600 $M/$u/.ssh/authorized_keys; done
chroot $M chown -R remoto:remoto /home/remoto
touch $M/etc/cloud/cloud-init.disabled
rm -f $M/etc/sysconfig/network-scripts/ifcfg-eth0
sed -i 's/^SELINUX=.*/SELINUX=permissive/' $M/etc/selinux/config
echo lab-rocky > $M/etc/hostname
chroot $M systemctl enable firewalld sshd NetworkManager 2>&1 | tail -1
chroot $M ssh-keygen -A >/dev/null
grep -E '^%wheel' $M/etc/sudoers; ls $M/etc/sudoers.d
grep -v '^#' $M/etc/fstab
for d in dev proc sys; do umount $M/$d; done
umount $M
mount -o loop,offset=$((210944*512)) rocky.raw $M; ls $M; cp $M/vmlinuz-5* kr; cp $M/initramfs-5*64.img ir; cat $M/loader/entries/*.conf | grep options; umount $M
