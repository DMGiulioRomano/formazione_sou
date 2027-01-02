#!/usr/bin/env bash
# secondo-banco.sh <comando...>: un banco in parallelo al primo, da una copia dei suoi dischi, in una rete e in uno
# spazio dei processi suoi. A VM spente, riparte da dov'è il primo. «Internet» (1.1.1.1) è quella del primo, oltre una rotta.
set -e; cd "$(dirname "$0")"; A=${LAV:?}/rete B=$LAV/rete-b
if [ ! -f $B/state.json ] || [ -n "$NUOVO" ]; then   # la copia solo la prima volta, o con NUOVO=1
mkdir -p $B/disks; cp --sparse=always -u $A/disks/* $B/disks/
python3 - $A $B <<'P'
import json,sys
a,b=sys.argv[1:]; s=json.load(open(a+"/state.json"))
for m in s["media"].values(): m["path"]=m["path"].replace(a+"/",b+"/")
for v in s["vms"].values(): v.update(state="poweroff",acpi_at=None,locked_until=0)
json.dump(s,open(b+"/state.json","w"),indent=1)
P
fi
ip netns list | grep -q '^rev2' || { ip netns add rev2; ip link add vrev0 type veth peer name vrev1 netns rev2; ip addr add 172.31.99.1/24 dev vrev0; ip link set vrev0 up
  ip -n rev2 addr add 172.31.99.2/24 dev vrev1; ip -n rev2 link set vrev1 up; ip -n rev2 link set lo up; ip -n rev2 route add default via 172.31.99.1; }
# Il kernel del container può non avere IPv6: allora br_netfilter scarta ogni pacchetto IPv6 fra le VM. Si spegne, in tutti e due i banchi
sysctl -qw net.bridge.bridge-nf-call-ip6tables=0 2>/dev/null; ip netns exec rev2 sysctl -qw net.bridge.bridge-nf-call-ip6tables=0 2>/dev/null || true
export VBOXSIM_DIR=$B VBOXSIM_INTERNET=fuori
exec ip netns exec rev2 unshare -pfm --mount-proc --kill-child bash -c "$*"
