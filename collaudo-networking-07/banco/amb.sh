# source amb.sh: il «Mac» del banco. KIT = worktree della PR (o una copia)
export BANCO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
: "${LAV:?scegli la cartella di lavoro: export LAV=...}"; export LAV   # immagini in $LAV/vm, stato in $LAV/rete
export VBOXSIM_DIR=${VBOXSIM_DIR:-$LAV/rete} VBOXSIM_IMG=${VBOXSIM_IMG:-$LAV/vm} KIT=${KIT:-/home/user/lez07}
mkdir -p "$VBOXSIM_DIR/bin"; [ -n "$MINI" ] || ln -sf "$BANCO/VBoxManage" "$VBOXSIM_DIR/bin/VBoxManage"
export PATH="$VBOXSIM_DIR/bin:$PATH"
[ -n "$MINI" ] || . "$BANCO/internet.sh"   # MINI=1 da mini.sh: internet ce la mette lui
if [ ! -f ~/.ssh/config ] || ! grep -q rete24 ~/.ssh/config; then mkdir -p ~/.ssh; printf '# rete24\nHost 192.168.56.* 127.0.0.1\n  IdentityFile %s/vm/key\n  StrictHostKeyChecking no\n  UserKnownHostsFile /dev/null\n  LogLevel ERROR\n' "$LAV" >> ~/.ssh/config; chmod 600 ~/.ssh/config $LAV/vm/key; fi
# Comandi come li lancia lo studente: A e B = Arch e seconda Arch da root (su -), D e R = remoto con sudo
P='printf "#!/bin/sh\necho remoto\n" > /tmp/ap; chmod 700 /tmp/ap; export SUDO_ASKPASS=/tmp/ap; sudo(){ command sudo -A "$@"; }; export LC_ALL=C.UTF-8
'
S="ssh -o ConnectTimeout=20"
A() { $S root@192.168.56.10 "$@"; }
B() { $S root@192.168.56.40 "$@"; }
D() { $S remoto@192.168.56.30 "$P$*"; }
R() { $S remoto@192.168.56.20 "$P$*"; }
# (con remoto: sulla Rocky root non entra, e dopo troppi tentativi falliti il suo sshd blocca il Mac, PerSourcePenalties)
# aspetta <ultimo byte>...: finché SSH risponde; spente <vm>...: finché sono spente
aspetta() { local h i; for h in "$@"; do for i in $(seq 90); do ssh -o ConnectTimeout=12 -o BatchMode=yes remoto@192.168.56.$h true 2>/dev/null && break; sleep 1; done; done; }
spente() { local v i; for v in "$@"; do for i in $(seq 90); do VBoxManage showvminfo "$v" --machinereadable | grep -q 'VMState="poweroff"' && break; sleep 1; done; done; }
k() { make -s -C "$KIT" "$@"; }
