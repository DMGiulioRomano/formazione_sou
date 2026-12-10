#!/usr/bin/env bash
# Accende in QEMU (TCG) la Rocky 9.8 installata dalla ISO minimal con il
# kickstart di T601, con le schede negli slot PCI di VirtualBox.
#
#   rocky-qemu.sh avvia  <disco.qcow2> <base|clone> [porta-ssh]
#   rocky-qemu.sh ssh    <porta> [comando...]      (utente remoto, chiave id_t6)
#   rocky-qemu.sh root   <porta> '<comando>'       (sudo con la password di remoto su stdin)
#   rocky-qemu.sh mon    <disco.qcow2> <comando del monitor>
#   rocky-qemu.sh aspetta <porta> [secondi]
#   rocky-qemu.sh spegni <disco.qcow2>
#
# Disposizione «base» (lab-rocky dopo il laboratorio port scanner):
#   scheda 1 slot 3 NAT (slirp, inoltro porta -> 22)
#   scheda 2 slot 8 rete interna labnet (bridge vb-labnet)
# Disposizione «clone» (net-rocky come lo crea rete-crea):
#   scheda 1 slot 3 NAT (slirp, inoltro porta -> 22), MAC 08:00:27:00:14:01
#   scheda 2 slot 8 host-only gestione (bridge vb-gestione, il Mac è .1)
#   scheda 3 slot 9 rete interna lan (bridge vb-lan)
#
# Il disco SATA sta su un controller AHCI nello slot 0xd, come in VirtualBox.
# Tutto quello che si scarica o si crea sta in /var/tmp/review-pr6-v2/rocky.
set -euo pipefail
R=/var/tmp/review-pr6-v2/rocky
CHIAVE=$R/id_t6
SSHOPT=(-i "$CHIAVE" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null
        -o LogLevel=ERROR -o ConnectTimeout=5 -o BatchMode=yes)

ponte() {   # ponte <nome> [indirizzo/prefisso]
    ip link show "$1" >/dev/null 2>&1 || ip link add "$1" type bridge
    ip link set "$1" up
    if [ -n "${2:-}" ] && ! ip -br addr show "$1" | grep -q "${2%/*}"; then
        ip addr add "$2" dev "$1"
    fi
}

tap() {     # tap <nome> <ponte>
    ip link del "$1" 2>/dev/null || true
    ip tuntap add dev "$1" mode tap
    ip link set "$1" master "$2" up
}

nome() { basename "$1" .qcow2; }

avvia() {
    local disco=$1 forma=$2 porta=${3:-2220} n
    n=$(nome "$disco")
    local mac1=08:00:27:00:14:01
    [ "$forma" = base ] && mac1=08:00:27:aa:bb:01   # il MAC dell'installazione
    local nic=(-netdev "user,id=nat,hostfwd=tcp:127.0.0.1:$porta-:22"
               -device "e1000,netdev=nat,addr=0x3,mac=$mac1")
    case $forma in
        base)
            ponte vb-labnet; tap "t-$n-2" vb-labnet
            nic+=(-netdev "tap,id=n2,ifname=t-$n-2,script=no,downscript=no"
                  -device "e1000,netdev=n2,addr=0x8,mac=08:00:27:aa:bb:02") ;;
        clone)
            ponte vb-gestione 192.168.56.1/24; ponte vb-lan
            tap "t-$n-2" vb-gestione; tap "t-$n-3" vb-lan
            nic+=(-netdev "tap,id=n2,ifname=t-$n-2,script=no,downscript=no"
                  -device "e1000,netdev=n2,addr=0x8,mac=08:00:27:00:14:02"
                  -netdev "tap,id=n3,ifname=t-$n-3,script=no,downscript=no"
                  -device "e1000,netdev=n3,addr=0x9,mac=08:00:27:00:14:03") ;;
        *) echo "forma sconosciuta: $forma" >&2; exit 2 ;;
    esac
    # Niente slot ACPI (_SUN): con gli slot udev chiamerebbe le schede ens3,
    # ens8, ens9; VirtualBox non li dà, e le schede si chiamano enp0s3 ecc.
    qemu-system-x86_64 -machine pc -accel tcg,thread=multi -cpu max -smp 2 -m 1024 \
        -global PIIX4_PM.acpi-pci-hotplug-with-bridge-support=off \
        -global PIIX4_PM.acpi-root-pci-hotplug=off \
        -device ahci,id=ahci,addr=0xd \
        -drive "id=d0,file=$disco,if=none,format=qcow2" -device ide-hd,drive=d0,bus=ahci.0 \
        "${nic[@]}" \
        -display none \
        -chardev "socket,id=s0,path=$R/$n.serial,server=on,wait=off,logfile=$R/$n.console.log" \
        -serial chardev:s0 \
        -monitor "unix:$R/$n.mon,server,nowait" \
        -pidfile "$R/$n.pid" -daemonize
    echo "acceso $n ($forma), ssh su 127.0.0.1:$porta"
}

mon() { printf '%s\n' "$2" | socat - "UNIX-CONNECT:$R/$(nome "$1").mon" | tr -d '\r' | grep -v '^(qemu)' || true; }

vm_ssh() { local p=$1; shift; ssh "${SSHOPT[@]}" -p "$p" remoto@127.0.0.1 "$@"; }

aspetta() {
    local p=$1 max=${2:-900} t=0
    until vm_ssh "$p" true 2>/dev/null; do
        sleep 5; t=$((t + 5))
        [ "$t" -lt "$max" ] || { echo "ssh non risponde dopo ${max}s" >&2; return 1; }
    done
    echo "ssh pronto dopo ~${t}s"
}

spegni() {
    local n pid
    n=$(nome "$1"); pid=$(cat "$R/$n.pid" 2>/dev/null || true)
    [ -n "$pid" ] || return 0
    mon "$1" system_powerdown >/dev/null
    for _ in $(seq 1 120); do kill -0 "$pid" 2>/dev/null || { echo "spento $n"; return 0; }; sleep 2; done
    echo "non si spegne: kill" >&2; kill "$pid"
}

c=${1:?comando}; shift
case $c in
    avvia) avvia "$@" ;;
    ssh) vm_ssh "$@" ;;
    root) printf 'remoto\n' | vm_ssh "$1" "sudo -S -p '' bash -c $(printf %q "$2")" ;;
    mon) mon "$@" ;;
    aspetta) aspetta "$@" ;;
    spegni) spegni "$@" ;;
    *) echo "comando sconosciuto: $c" >&2; exit 2 ;;
esac
