# prep-lin.sh deb|arch : rootfs + kernel 6.12 -> immagine ext4
set -e
T=$1; K=6.12.0-264.29.1.el10_3.x86_64
[ $T = deb ] && S=root-deb-kind/b/rootfs || S=root-arch/b/rootfs
R=build-$T; rm -rf $R; cp -a $S $R
mkdir -p $R/lib/modules; cp -a k6/lib/modules/$K $R/lib/modules/$K; rm -f $R/lib/modules/$K/{build,source}
# sshd e tcpdump di servizio (non di Arch) in /opt/banco
B=$R/opt/banco; mkdir -p $B/lib $B/bin $R/run/sshd $R/etc/ssh
cp sshb/usr/sbin/sshd $B/bin/; cp sshb/usr/lib/x86_64-linux-gnu/libwrap.so.0* $B/lib/
for l in $(LD_LIBRARY_PATH=sshb/usr/lib/x86_64-linux-gnu ldd sshb/usr/sbin/sshd | awk '$3~/^\/lib/{print $3}' | grep -vE '/libc\.so'); do cp -L $l $B/lib/; done
printf 'Port 22\nHostKey /etc/ssh/ssh_host_ed25519_key\nUsePAM no\nPermitRootLogin yes\nPasswordAuthentication yes\nSubsystem sftp internal-sftp\nPidFile none\n' > $R/etc/ssh/sshd_banco
rm -f $R/etc/ssh/ssh_host_ed25519_key; ssh-keygen -q -t ed25519 -N '' -f $R/etc/ssh/ssh_host_ed25519_key
cat > $R/etc/systemd/system/banco-ssh.service <<U
[Unit]
After=systemd-tmpfiles-setup.service
[Service]
Environment=LD_LIBRARY_PATH=/opt/banco/lib
ExecStartPre=/bin/mkdir -p /run/sshd
ExecStart=/opt/banco/bin/sshd -D -e -f /etc/ssh/sshd_banco
Restart=always
[Install]
WantedBy=multi-user.target
U
grep -q '^sshd:' $R/etc/passwd || echo 'sshd:x:399:399::/run/sshd:/usr/sbin/nologin' >> $R/etc/passwd
grep -q '^sshd:' $R/etc/group || echo 'sshd:x:399:' >> $R/etc/group
echo '/dev/vda / ext4 rw,relatime 0 1' > $R/etc/fstab
rm -f $R/.dockerenv $R/etc/machine-id; python3 -c "import uuid;print(uuid.uuid4().hex)" > $R/etc/machine-id; ln -sf /dev/null $R/etc/systemd/system/systemd-firstboot.service; rm -f $R/etc/localtime; ln -s /usr/share/zoneinfo/UTC $R/etc/localtime
if [ $T = deb ]; then
  rm -f $R/etc/sysctl.d/10-network-* 
  D=root-deb-dev/b/rootfs
  for p in sudo man-db groff-base libpipeline1 libgdbm6t64 less; do
    f=$(ls $D/var/lib/dpkg/info/$p.list $D/var/lib/dpkg/info/$p:amd64.list 2>/dev/null | head -1); [ -n "$f" ] || continue
    while read -r x; do [ -d "$D$x" ] && [ ! -L "$D$x" ] && mkdir -p "$R$x" || cp -a "$D$x" "$R$x" 2>/dev/null || true; done < $f
  done
  # conntrack arriva dopo, come nella lezione 04
  mkdir -p $R/opt/banco/conntrack; for x in $(cat $R/var/lib/dpkg/info/conntrack.list); do [ -f $R$x ] && (cd $R; cp --parents .$x opt/banco/conntrack/ && rm .$x); done
  for d in ifupdown udhcpc iputils-ping tcpdump libpcap0.8t64 traceroute; do dpkg-deb -x debs/${d}_*.deb $R; done
  chmod u+s $R/usr/bin/ping; cp /usr/bin/busybox $R/usr/bin/busybox
  for l in $(ldd /usr/bin/tcpdump | awk '/=> \/lib/{print $3}'); do [ -e $R/usr/lib/x86_64-linux-gnu/$(basename $l) ] || cp -L $l $R/usr/lib/x86_64-linux-gnu/; done
  for b in /usr/sbin/ifup /usr/bin/ping /usr/bin/tcpdump /usr/bin/sudo /usr/bin/man /usr/bin/traceroute.db; do chroot $R ldd $b 2>&1 | grep -iE 'not found|No such' && echo "ROTTO $b"; done || true
  ln -sf ifup $R/usr/sbin/ifdown; ln -sf ifup $R/usr/sbin/ifquery
  mkdir -p $R/etc/network/interfaces.d $R/run/network
  printf '# The loopback network interface\nsource /etc/network/interfaces.d/*\n\nauto lo\niface lo inet loopback\n\n# The primary network interface\nallow-hotplug enp0s3\niface enp0s3 inet dhcp\n' > $R/etc/network/interfaces
  printf '127.0.0.1\tlocalhost\n127.0.1.1\tdeb-base\n' > $R/etc/hosts; echo deb-base > $R/etc/hostname
  grep -q '^dhcpcd:' $R/etc/passwd || echo 'dhcpcd:x:398:65534::/usr/lib/dhcpcd:/usr/sbin/nologin' >> $R/etc/passwd
  grep -q '^tcpdump:' $R/etc/passwd || { echo 'tcpdump:x:397:397::/nonexistent:/usr/sbin/nologin' >> $R/etc/passwd; echo 'tcpdump:x:397:' >> $R/etc/group; }
  chroot $R systemctl disable containerd kubelet undo-mount-hacks containerd-fuse-overlayfs iscsi 2>/dev/null || true
  rm -f $R/etc/systemd/system/{undo-mount-hacks,containerd*,kubelet,iscsi}.service; rm -rf $R/etc/systemd/system/kubelet*
  chroot $R systemctl disable systemd-networkd systemd-networkd-wait-online ifupdown-wait-online systemd-resolved nftables 2>/dev/null || true; mkdir -p $R/var/lib/dhcp; chroot $R systemctl enable serial-getty@ttyS0 2>/dev/null || true; chroot $R systemctl enable networking 2>&1 | tail -1
  chroot $R systemctl is-enabled nftables || true
  G=sudo
else
  rm -rf $R/etc/systemd/network/*; printf '[Match]\nName=en*\n\n[Network]\nDHCP=yes\n' > $R/etc/systemd/network/20-wired.network
  echo lab-arch > $R/etc/hostname
  dpkg-deb -x debs/traceroute_*.deb t-tr; cp t-tr/usr/bin/traceroute.db $R/usr/bin/traceroute
  dpkg-deb -x debs/tcpdump_*.deb t-tr; dpkg-deb -x debs/libpcap*.deb t-tr; cp t-tr/usr/bin/tcpdump $R/usr/bin/tcpdump; cp t-tr/usr/lib/x86_64-linux-gnu/libpcap.so.0.8* $R/usr/lib/
  cp -L /lib/x86_64-linux-gnu/libcrypto.so.3 /lib/x86_64-linux-gnu/libdbus-1.so.3 $R/usr/lib/ 2>/dev/null || true
  chroot $R systemctl enable systemd-networkd systemd-resolved 2>&1 | tail -1
  G=wheel
fi
chroot $R getent group $G >/dev/null || chroot $R groupadd $G
chroot $R useradd -m -s /bin/bash -G $G remoto
echo 'remoto:remoto' | chroot $R chpasswd; echo 'root:root' | chroot $R chpasswd
for u in root home/remoto; do mkdir -p $R/$u/.ssh; cp key.pub $R/$u/.ssh/authorized_keys; chmod 700 $R/$u $R/$u/.ssh; done; chroot $R chown -R remoto:remoto /home/remoto
chroot $R systemctl enable banco-ssh 2>&1 | tail -1; chroot $R systemctl set-default multi-user.target 2>&1 | tail -1
rm -f $T.img; truncate -s 4G $T.img; mkfs.ext4 -q -d $R $T.img; qemu-img convert -O qcow2 $T.img base-$T.qcow2; rm -rf $T.img $R; ls -la base-$T.qcow2
