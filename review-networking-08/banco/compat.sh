#!/usr/bin/env bash
# compat.sh <14|15|16|17|19|ritorno>...: sullo «Stato finale» della 08, le prove che servono alle lezioni dopo, ricavate dalle issue
# #14 (MTU), #15 (IPv6), #16 (tunnel SSH), #17 (container), #19 (TLS). Ogni parte aggiunge ciò che la lezione dopo aggiungerebbe, e poi lo toglie.
cd "$(dirname "$0")"; . ./amb.sh
d() { printf '\n== %s [%s]\n' "$*" "$(date +%T)"; }
Dx() { $S remoto@192.168.56.30 "${P}export PATH=\$PATH:/usr/sbin; $(cat)" 2>&1; }
Rx() { $S remoto@192.168.56.20 "$P$(cat)" 2>&1; }
Ax() { $S root@192.168.56.10 "$(cat)" 2>&1; }
# la chiave del banco sulla Arch, per provare SSH dalla lan senza password; la toglie «ritorno»
chiave() { A 'cat > /tmp/k; chmod 600 /tmp/k' < "$LAV/vm/key"; }
KA='-i /tmp/k -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=8'
copia() { A "timeout 40 sh -c 'head -c 8000000 /dev/zero | ssh $KA remoto@192.168.20.20 \"wc -c\"'; echo codice \$?"; }
c14() {
  chiave; d '14. prima: il percorso a 1500'; A 'tracepath -n 192.168.20.20 2>&1 | tail -4; ping -M do -c 1 -s 1472 192.168.20.20 | tail -2'
  d '14. srv a 1400 sul router e sulla Rocky'; D 'sudo ip link set enp0s10 mtu 1400'; R 'sudo ip link set enp0s9 mtu 1400'
  A 'ip route flush cache; ping -M do -c 2 -s 1472 192.168.20.20 | grep -i mtu; ping -M do -c 1 -s 1372 192.168.20.20 | tail -2; echo "-- tracepath"; ip route flush cache; tracepath -n 192.168.20.20; echo "-- dalla Rocky alla Arch"'; R 'tracepath -n 192.168.10.10 | tail -4; ping -M do -c 2 -s 1472 192.168.10.10 | grep -i mtu'
  d '14. la Rocky a 1500, solo il router stretto: la copia passa grazie a «frag needed»'; R 'sudo ip link set enp0s9 mtu 1500'; A 'ip route flush cache'; copia; A 'ip route get 192.168.20.20 | tail -1'
  d '14. fermato quell ICMP (router, output): la copia si blocca, e si ripete'; D 'sudo nft insert rule inet filter output icmp type destination-unreachable icmp code frag-needed counter drop'
  for i in 1 2; do A 'ip route flush cache'; copia; done
  d '14. rimedio: MSS limitato sul router'; D 'sudo nft insert rule inet filter forward tcp flags syn tcp option maxseg size set rt mtu'; A 'ip route flush cache'; copia
  d '14. ritorno'; D 'sudo ip link set enp0s10 mtu 1500; sudo systemctl reload nftables; sudo nft list ruleset | grep -cE "maxseg|frag-needed"'; A 'ip route flush cache; tracepath -n 192.168.20.20 | tail -2'; }
c15() {
  L6D=$(D 'ip -6 -br addr show enp0s9 scope link' | grep -o 'fe80[^/]*'); L6R=$(R 'ip -6 -br addr show enp0s9 scope link' | grep -o 'fe80[^/]*'); L6DS=$(D 'ip -6 -br addr show enp0s10 scope link' | grep -o 'fe80[^/]*')
  d "15. link-local: router $L6D e $L6DS, Rocky $L6R"; A "ping -6 -c 2 -W 2 $L6D%enp0s9 | tail -2; ip -6 neigh show dev enp0s9"; R "ping -6 -c 2 -W 2 $L6DS%enp0s9 | tail -2"; D "ping -6 -c 2 -W 2 $L6R%enp0s10 | tail -2"
  d '15. le regole ICMPv6, l inoltro, gli indirizzi ULA e gli annunci (dnsmasq)'; Dx <<'F'
sudo cp /etc/nftables.conf /tmp/prima.conf
sudo sed -i '/icmp type echo-request counter accept/{s/.*/&/;h;s/icmp type echo-request/icmpv6 type { echo-request, nd-neighbor-solicit, nd-neighbor-advert, nd-router-solicit }/;H;x}' /etc/nftables.nuovo
sudo regole prova
sudo sysctl -w net.ipv6.conf.all.forwarding=1
sudo ip -6 addr add fd5a:1b2c:3d4e:10::1/64 dev enp0s9; sudo ip -6 addr add fd5a:1b2c:3d4e:20::1/64 dev enp0s10
printf 'enable-ra\ndhcp-range=fd5a:1b2c:3d4e:10::,ra-only\ndhcp-range=fd5a:1b2c:3d4e:20::,ra-only\n' | sudo tee /etc/dnsmasq.d/ipv6.conf
sudo systemctl restart dnsmasq; systemctl is-active dnsmasq
sudo nft list chain inet filter input | grep -c icmpv6; sudo nft list chain inet filter forward | grep icmpv6
F
  sleep 12; A 'ip -6 -br addr show enp0s9; ip -6 route show default'; R 'ip -6 -br addr show enp0s9; ip -6 route show default'
  U=$(R 'ip -6 -br addr show enp0s9' | grep -o 'fd5a[^/]*' | head -1); d "15. la Arch verso il router e verso la Rocky ($U) in IPv6"
  A "ping -6 -c 2 -W 2 fd5a:1b2c:3d4e:10::1 | tail -2; ping -6 -c 2 -W 2 $U | tail -2; ncat -6 -z -v -w 3 $U 80 2>&1 | tail -1; ncat -6 -z -v -w 3 $U 22 2>&1 | tail -1"
  d '15. la porta 80 e la 22 anche in IPv6 sul router'; D 'sudo nft insert rule inet filter forward iifname enp0s9 ip6 daddr fd5a:1b2c:3d4e:20::/64 tcp dport "{ 22, 80 }" counter accept'; A "ncat -6 -z -v -w 3 $U 22 2>&1 | tail -1; ncat -6 -z -v -w 3 $U 80 2>&1 | tail -1"; R 'sudo firewall-cmd --zone=public --list-all | head -9; sudo ss -tlnp | grep ":80"'
  d '15. ritorno'; Dx <<'F'
sudo rm /etc/dnsmasq.d/ipv6.conf; sudo systemctl restart dnsmasq; sudo systemctl stop ritorno.timer; sudo cp /etc/nftables.conf /etc/nftables.nuovo; sudo systemctl reload nftables
sudo sysctl -w net.ipv6.conf.all.forwarding=0; sudo ip -6 addr flush dev enp0s9 scope global; sudo ip -6 addr flush dev enp0s10 scope global; sudo cmp /etc/nftables.conf /tmp/prima.conf && echo "regole come prima"
F
}
c16() {
  d '16. il salto: Mac, router, Rocky per 192.168.20.20'; J="-i $LAV/vm/key -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=20"
  ssh $J -o "ProxyCommand=ssh $J -W %h:%p remoto@192.168.56.30" remoto@192.168.20.20 'hostname; echo $SSH_CONNECTION'
  R 'mkdir -p /tmp/db; echo "riga del database" > /tmp/db/index.html; cd /tmp/db; setsid nohup python3 -m http.server 5432 --bind 127.0.0.1 >/dev/null 2>&1 </dev/null & sleep 2; ss -tln | grep 5432'
  d '16. tunnel locale'; ssh $J -f -N -o ExitOnForwardFailure=yes -o "ControlMaster=yes" -o "ControlPath=/tmp/t16" -o "ProxyCommand=ssh $J -W %h:%p remoto@192.168.56.30" -L 15432:127.0.0.1:5432 -D 11080 -R 127.0.0.1:18080:1.1.1.1:80 remoto@192.168.20.20 && { curl -sS -m 10 http://127.0.0.1:15432/; echo "codice $?"; }
  d '16. tunnel dinamico'; curl -sS -m 10 --noproxy '' -x socks5h://127.0.0.1:11080 http://127.0.0.1:5432/; echo "codice $?"
  d '16. tunnel remoto, dalla Rocky'; R 'curl -sS -m 10 -o /dev/null -w "HTTP %{http_code}\n" http://127.0.0.1:18080/; ss -tln | grep 18080'
  d '16. senza tunnel la 5432 è chiusa'; A 'ncat -z -v -w 3 192.168.20.20 5432 2>&1 | tail -1'
  d '16. i pacchetti del database, dalla Rocky per la strada del router'; R 'sudo dnf -q makecache 2>&1 | tail -2; echo "makecache $?"; dnf -q repoquery --latest-limit 1 mariadb-server postgresql-server 2>&1 | tail -3'
  ssh -O exit -o ControlPath=/tmp/t16 x 2>/dev/null; R 'pkill -f "[h]ttp.server 5432"; rm -r /tmp/db'; }
c17() {
  d '17. un namespace con bridge e veth: senza regole'; Dx <<'F'
sudo cp /etc/nftables.conf /tmp/prima.conf
sudo ip netns add c1; sudo ip link add br0 type bridge; sudo ip addr add 10.88.0.1/24 dev br0; sudo ip link set br0 up
sudo ip link add v0 type veth peer name eth0 netns c1; sudo ip link set v0 master br0 up
sudo ip -n c1 addr add 10.88.0.2/24 dev eth0; sudo ip -n c1 link set eth0 up; sudo ip -n c1 link set lo up; sudo ip -n c1 route add default via 10.88.0.1
c() { sudo ip netns exec c1 "$@"; }
c ping -c 1 -W 2 10.88.0.1 | tail -2 | head -1; c ping -c 1 -W 2 1.1.1.1 | tail -2 | head -1; c dig +short +time=2 +tries=1 @10.88.0.1 sito.filiale.internal | tail -1
echo "-- con le regole del container nel file di lavoro"
sudo python3 - <<'PY'
p='/etc/nftables.nuovo'; s=open(p).read()
a='\t\t# Dentro si risponde di no'; assert a in s
s=s.replace(a,'\t\tiifname "br0" meta l4proto { tcp, udp } th dport 53 counter accept\n'+a,1)
a='\t\t# Dalla lan al server'; assert a in s
s=s.replace(a,'\t\tiifname "br0" oifname "enp0s3" counter accept\n\t\tiifname "enp0s9" oifname "br0" ct status dnat counter accept\n'+a,1)
s=s.replace('\tchain postrouting {','\tchain prerouting {\n\t\ttype nat hook prerouting priority dstnat; policy accept;\n\t\tiifname "enp0s9" tcp dport 8080 dnat to 10.88.0.2:80\n\t}\n\tchain postrouting {',1)
open(p,'w').write(s)
PY
sudo regole prova
c ping -c 1 -W 2 1.1.1.1 | tail -2 | head -1; c dig +short +time=2 +tries=1 @10.88.0.1 sito.filiale.internal; c curl -s -m 5 -o /dev/null -w 'HTTP %{http_code}\n' http://1.1.1.1/
mkdir -p /tmp/w; echo "ciao dal container" > /tmp/w/index.html; cd /tmp/w; sudo setsid nohup ip netns exec c1 python3 -m http.server 80 >/dev/null 2>&1 </dev/null &
sleep 3
F
  A 'curl -sS -m 5 http://192.168.10.1:8080/; echo "codice $?"; ncat -z -v -w 3 192.168.10.1 22 2>&1 | tail -1'
  d '17. ritorno'; Dx <<'F'
sudo pkill -f "[h]ttp.server 80"; sudo systemctl stop ritorno.timer; sudo cp /etc/nftables.conf /etc/nftables.nuovo; sudo systemctl reload nftables; sudo ip netns del c1; sudo ip link del br0; rm -r /tmp/w
sudo nft list tables; sudo cmp /etc/nftables.conf /tmp/prima.conf && echo "regole come prima"; apt-cache policy podman | head -3
F
}
c19() {
  d '19. la 443 sul router e sulla Rocky, un sito HTTPS di prova'; Rx <<'F'
mkdir -p /tmp/tls; cd /tmp/tls; openssl req -x509 -newkey rsa:2048 -nodes -keyout k.pem -out c.pem -days 30 -subj /CN=sito.filiale.internal -addext subjectAltName=DNS:sito.filiale.internal 2>/dev/null
echo "Sito della filiale" > index.html; sudo setsid nohup openssl s_server -accept 443 -cert c.pem -key k.pem -WWW >/dev/null 2>&1 </dev/null &
sudo firewall-cmd --permanent --zone=public --add-service=https; sudo firewall-cmd --reload
F
  D 'sudo sed -i "s/tcp dport 80 counter accept/tcp dport { 80, 443 } counter accept/" /etc/nftables.nuovo; sudo regole prova'; $S remoto@192.168.56.30 "${P}sudo regole tieni"
  R 'cat /tmp/tls/c.pem' > /tmp/c19.pem
  for h in A D; do $h 'cat > /tmp/c.pem' < /tmp/c19.pem; $h 'curl -sS -m 10 --cacert /tmp/c.pem https://sito.filiale.internal/index.html; echo "codice $?"'; done; R 'curl -sS -m 10 --cacert /tmp/tls/c.pem https://sito.filiale.internal/index.html; echo "codice $?"'
  curl -sS -k -m 5 https://192.168.56.20/ ; echo "dalla gestione: codice $?"
  d '19. certbot, lego e pebble dalla Debian'; D 'apt-cache policy certbot lego pebble | grep -E "^[a-z]|Candidate"'
  d '19. ritorno'; Rx <<'F'
sudo pkill -f "[s]_server"; rm -r /tmp/tls; sudo firewall-cmd --permanent --zone=public --remove-service=https; sudo firewall-cmd --reload
F
  D 'sudo sed -i "s/tcp dport { 80, 443 } counter accept/tcp dport 80 counter accept/" /etc/nftables.nuovo; sudo regole prova'; $S remoto@192.168.56.30 "${P}sudo regole tieni"; }
ritorno() { A 'rm -f /tmp/k /tmp/c.pem'; D 'sudo rm -f /tmp/prima.conf /tmp/c.pem'; d 'i flussi, dopo'; ./miei-flussi.sh 08 | grep -v '^ok '; }
for p in "$@"; do case $p in 1?) c$p;; *) $p;; esac; done
