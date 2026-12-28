#!/usr/bin/env bash
# tempi.sh: due misure che lez05.sh non fa, con l'ora di ogni messaggio.
#   nak            durante il passo 6: quanto passa, sulla Arch, fra il RELEASE del clone e l'indirizzo nuovo
#   senza_reconf   passo 7 senza `networkctl reconfigure`: quando la Arch passa da sola a .10
# Vanno lanciate con lo stato giusto (nak dopo il passo 5, senza_reconf dopo il passo 6).
cd "$(dirname "$0")"; . ./amb.sh
O=../log
guarda() { # guarda <nome> <secondi>: cattura sul router, indirizzi e ping sulla Arch, tutto con l'ora
  D "sudo timeout $2 tcpdump -tttt -n -v -l -i enp0s9 'port 67 or port 68' 2>/dev/null" > $O/tempi-$1.cap &
  A "timeout $2 ip -4 -t monitor address dev enp0s9" > $O/tempi-$1.indirizzi & 
  A "timeout $2 ping -D -i 1 -W 1 1.1.1.1" > $O/tempi-$1.ping 2>&1 &
  sleep 3; }
riassunto() { python3 - "$O/tempi-$1.cap" << 'P'
import re,sys
t=src=None
for r in open(sys.argv[1]):
    m=re.match(r'\S+ (\d\d:\d\d:\d\d)\.\d+ IP',r)
    if m: t=m[1]
    m=re.match(r'\s+(\S+) > (\S+?):? ',r)
    if m: src=(m[1],m[2])
    m=re.search(r'DHCP-Message.*: (\w+)',r)
    if m: print(t,"%-9s"%m[1],src[0],">",src[1].rstrip(":"),end="")
    m=re.search(r'(MSG \(56\)|RN \(58\)|RB \(59\)|Lease-Time \(51\)).*: (.*)',r)
    if m: print(" ",m[1].split()[0],m[2],end="")
    if t and re.match(r'\S+ \d\d:\d\d:\d\d\.\d+ IP',r) and src: print()
print()
P
cat $O/tempi-$1.indirizzi; echo "ping perse:"; awk -F'[][ =]' '/icmp_seq/{for(i=1;i<=NF;i++) if($i=="icmp_seq"||$i ~ /icmp_seq/) n=$(i+1); if(p&&n>p+1) print "da",p,"a",n,"("n-p-1")"; p=n}' $O/tempi-$1.ping; tail -3 $O/tempi-$1.ping; }
nak() { guarda nak 230; ./lez05.sh p6 > $O/lez05-p6.log 2>&1; wait; riassunto nak; D 'sudo journalctl -u dnsmasq --no-pager -n 25 -o short'; A 'journalctl -u systemd-networkd --no-pager -n 8'; }
senza_reconf() {
  D 'sudo sed -i "s/,2m\$/,12h/" /etc/dnsmasq.d/lan.conf; echo "dhcp-host=08:00:27:00:0a:03,192.168.10.10" | sudo tee -a /etc/dnsmasq.d/lan.conf; cat /var/lib/misc/dnsmasq.leases'
  guarda senza-reconf 170; date +%T; D 'sudo systemctl restart dnsmasq'; wait; riassunto senza-reconf; D 'sudo journalctl -u dnsmasq --no-pager -n 25 -o short'; }
for p in "$@"; do "$p"; done
