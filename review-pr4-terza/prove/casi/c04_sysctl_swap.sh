for v in prima-27e19cc PR; do KIT=$V/$v; [ $v = PR ] && KIT=$K
 for forma in 'vm.swappiness = 10' 'vm/swappiness = 10' '-vm.swappiness=10' ; do titolo "$v: $forma"
 zitto $KIT/prepara.sh 04 3; echo "$forma" >/etc/sysctl.d/99-lab.conf; sysctl -q -p /etc/sysctl.d/99-lab.conf; sysctl -n vm.swappiness
 verifica 04 3 | grep -i 'vm.sw\|varrà\|uscita'
 zitto $KIT/prepara.sh azzera; ls /etc/sysctl.d; sysctl -n vm.swappiness; rm -f /etc/sysctl.d/99-lab.conf; done; done
