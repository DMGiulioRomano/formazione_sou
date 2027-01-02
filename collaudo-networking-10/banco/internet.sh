# source internet.sh: accende «internet» se non c'è, tutta sul lo del Mac finto.
#   1.1.1.1            risolutore vero (unbound), HTTP 301 e, con i nomi dei mirror, i pacchetti veri (internet.py)
#   198.41.0.4         un server radice; 192.5.6.30 com e net; 199.43.135.53 example.com (nsd, uno per indirizzo)
#   23.192.228.80,.84  il sito example.com
# internet_dns spento|acceso: la rete che blocca il DNS verso 1.1.1.1 (nftables, silenzio) e la rete normale
export VBOXSIM_DIR=${VBOXSIM_DIR:-${LAV:?}/rete}; mkdir -p "$VBOXSIM_DIR/dns"
_q="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
sysctl -qw net.ipv4.ping_group_range="0 2147483647"
for _a in 1.1.1.1 1.0.0.1 198.41.0.4 192.5.6.30 199.43.135.53 23.192.228.80 23.192.228.84; do ip addr show lo | grep -q " $_a/32" || ip addr add $_a/32 dev lo; done
# Review 08: l'ora. Quattro server NTP, e *.pool.ntp.org che porta a loro (nel banco dell'autore i nomi dei pool non esistevano)
_ora="162.159.200.1 162.159.200.123 129.6.15.28 129.6.15.29"
for _a in $_ora; do ip addr show lo | grep -q " $_a/32" || ip addr add $_a/32 dev lo; done
pgrep -f "[o]ra.py" >/dev/null || ( setsid nohup python3 "$_q/ora.py" $_ora >"$VBOXSIM_DIR/ora.err" 2>&1 </dev/null & )
pgrep -f "[i]nternet.py" >/dev/null || ( setsid nohup python3 "$_q/internet.py" >"$VBOXSIM_DIR/internet.err" 2>&1 </dev/null & )
_nsd() { # _nsd <nome> <indirizzo> <zona=file>...
  local n=$1 a=$2 z; shift 2; pgrep -f "[n]sd.*dns/$n.conf" >/dev/null && return
  { printf 'server:\n  ip-address: %s\n  username: ""\n  zonesdir: "%s/dns"\n  database: ""\n  pidfile: "%s/dns/%s.pid"\n  xfrdfile: "%s/dns/%s.xfrd"\n  zonelistfile: "%s/dns/%s.list"\n  server-count: 1\n  hide-version: yes\nremote-control:\n  control-enable: no\n' "$a" "$_q" "$VBOXSIM_DIR" "$n" "$VBOXSIM_DIR" "$n" "$VBOXSIM_DIR" "$n"
    for z in "$@"; do printf 'zone:\n  name: "%s"\n  zonefile: "%s"\n' "${z%%=*}" "${z#*=}"; done; } > "$VBOXSIM_DIR/dns/$n.conf"
  nsd -c "$VBOXSIM_DIR/dns/$n.conf"; }
_nsd root 198.41.0.4 .=root.zone; _nsd gtld 192.5.6.30 com=com.zone net=net.zone; _nsd iana 199.43.135.53 example.com=example.com.zone iana-servers.net=iana-servers.net.zone
if ! pgrep -f "[u]nbound.*dns/unbound.conf" >/dev/null; then
  printf '. 518400 IN NS a.root-servers.net.\na.root-servers.net. 518400 IN A 198.41.0.4\n' > "$VBOXSIM_DIR/dns/hints"
  { printf 'server:\n  interface: 1.1.1.1\n  interface: 1.0.0.1\n  access-control: 0.0.0.0/0 allow\n  username: ""\n  chroot: ""\n  directory: "%s/dns"\n  pidfile: "%s/dns/unbound.pid"\n  root-hints: "%s/dns/hints"\n  module-config: "iterator"\n  do-ip6: no\n  use-syslog: no\n  logfile: "%s/dns/unbound.log"\n  num-threads: 1\n  local-zone: "internal." nodefault\n' "$VBOXSIM_DIR" "$VBOXSIM_DIR" "$VBOXSIM_DIR" "$VBOXSIM_DIR"
    for _m in deb.debian.org security.debian.org geo.mirror.pkgbuild.com fastly.mirror.pkgbuild.com dl.rockylinux.org; do printf '  local-zone: "%s." redirect\n  local-data: "%s. 60 IN A 1.1.1.1"\n' $_m $_m; done
    printf '  local-zone: "pool.ntp.org." redirect\n'; for _a in $_ora; do printf '  local-data: "pool.ntp.org. 60 IN A %s"\n' $_a; done
    printf 'remote-control:\n  control-enable: yes\n  control-interface: "%s/dns/unbound.ctl"\n  control-use-cert: no\n' "$VBOXSIM_DIR"; } > "$VBOXSIM_DIR/dns/unbound.conf"
  unbound -c "$VBOXSIM_DIR/dns/unbound.conf"
fi
echo 'nameserver 1.0.0.1' > "$VBOXSIM_DIR/resolv.conf"
# Il DNS del NAT (10.0.2.3) chiede al resolv.conf qui sopra. Con «spento» si blocca solo chi chiede a 1.1.1.1 da una VM:
# QEMU manda le due cose dallo stesso indirizzo, quindi 10.0.2.3 passa da un secondo indirizzo di unbound, 1.0.0.1
internet_dns() { nft delete table inet bancodns 2>/dev/null; [ "$1" != spento ] || nft -f - << 'FINE'
table inet bancodns {
  chain o {
    type filter hook input priority 0;
    ip daddr 1.1.1.1 udp dport 53 drop
    ip daddr 1.1.1.1 tcp dport 53 drop
  }
}
FINE
}
