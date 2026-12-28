# source internet.sh: accende «internet» se non c'è: 1.1.1.1 sul lo del Mac finto, HTTP e DNS
# Con VBOXSIM_INTERNET=fuori c'è già, oltre una rotta (secondo-banco.sh)
export VBOXSIM_DIR=${VBOXSIM_DIR:-/var/tmp/rete24}; mkdir -p "$VBOXSIM_DIR"
echo 'nameserver 1.1.1.1' > "$VBOXSIM_DIR/resolv.conf"; [ "${VBOXSIM_INTERNET:-}" != fuori ] || return 0
sysctl -qw net.ipv4.ping_group_range="0 2147483647"
ip addr show lo | grep -q 1.1.1.1/32 || ip addr add 1.1.1.1/32 dev lo
_q="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
pgrep -f "[i]nternet.py" >/dev/null || ( setsid nohup python3 "$_q/internet.py" >"$VBOXSIM_DIR/internet.err" 2>&1 </dev/null & )
pgrep -f "[d]nsmasq.*dns-del-banco" >/dev/null || dnsmasq --pid-file="$VBOXSIM_DIR/dns-del-banco.pid" --conf-file=/dev/null --no-resolv --no-hosts --bind-interfaces --listen-address=1.1.1.1 \
  --address=/deb.debian.org/1.1.1.1 --address=/security.debian.org/1.1.1.1 --address=/geo.mirror.pkgbuild.com/1.1.1.1 --address=/fastly.mirror.pkgbuild.com/1.1.1.1 --address=/dl.rockylinux.org/1.1.1.1
echo 'nameserver 1.1.1.1' > "$VBOXSIM_DIR/resolv.conf"
