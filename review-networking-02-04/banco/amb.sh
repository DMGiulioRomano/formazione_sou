# source amb.sh: il «Mac» del banco. KIT = worktree della PR (o una copia corretta)
export BANCO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export VBOXSIM_DIR=${VBOXSIM_DIR:-/var/tmp/rete24} VBOXSIM_IMG=/home/user/vm KIT=${KIT:-/home/user/lez}
mkdir -p "$VBOXSIM_DIR" "$VBOXSIM_DIR/bin"; ln -sf "$BANCO/VBoxManage" "$VBOXSIM_DIR/bin/VBoxManage"
export PATH="$VBOXSIM_DIR/bin:$PATH"
if [ ! -f ~/.ssh/config ] || ! grep -q rete24 ~/.ssh/config; then mkdir -p ~/.ssh; printf '# rete24\nHost 192.168.56.* 127.0.0.1\n  IdentityFile /home/user/vm/key\n  StrictHostKeyChecking no\n  UserKnownHostsFile /dev/null\n  LogLevel ERROR\n' >> ~/.ssh/config; chmod 600 ~/.ssh/config /home/user/vm/key; fi
sysctl -qw net.ipv4.ping_group_range="0 2147483647"
ip addr show lo | grep -q 1.1.1.1/32 || ip addr add 1.1.1.1/32 dev lo
pgrep -f web301.py >/dev/null || ( setsid nohup python3 "$BANCO/web301.py" >/dev/null 2>&1 </dev/null & )
# Comandi come li lancia lo studente: A = Arch da root (su -), D e R = remoto con sudo
P='printf "#!/bin/sh\necho remoto\n" > /tmp/ap; chmod 700 /tmp/ap; export SUDO_ASKPASS=/tmp/ap; sudo(){ command sudo -A "$@"; }; export LC_ALL=C.UTF-8
'
S="ssh -o ConnectTimeout=20"
A() { $S root@192.168.56.10 "$@"; }
D() { $S remoto@192.168.56.30 "$P$*"; }
R() { $S remoto@192.168.56.20 "$P$*"; }
Dr() { $S root@192.168.56.30 "$@"; }
Rr() { $S root@192.168.56.20 "$@"; }
aspetta() { local h; for h in "$@"; do for i in $(seq 90); do ssh -o ConnectTimeout=2 -o BatchMode=yes root@192.168.56.$h true 2>/dev/null && break; sleep 1; done; done; }
k() { make -s -C "$KIT" "$@"; }
