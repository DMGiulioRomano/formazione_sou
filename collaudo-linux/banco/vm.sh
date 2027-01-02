#!/bin/bash
# La VM del banco: QEMU senza KVM, disco di sistema e tre dischi da 2 GiB «VBOX HARDDISK» su AHCI.
#   vm.sh accendi [OPZIONI QEMU...] | attendi [SECONDI] | ssh COMANDO... | mon COMANDO... | spegni
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/vm"
PORTA=${PORTA:-2301}
SSH=(-q -i id -p "$PORTA" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout="${CT:-10}" -o ServerAliveInterval=15)
acceso() { [[ -f pid ]] && kill -0 "$(cat pid)" 2>/dev/null; }

cmd=${1:-}; shift || true
case $cmd in
accendi)
    ! acceso || exit 0
    rm -f pid
    dischi=() i=0
    for d in sys:VB00000000-aaaa0000 d1:VB11111111-aaaa1111 d2:VB22222222-bbbb2222 d3:VB33333333-cccc3333; do
        n=${d%%:*}
        dischi+=(-drive "if=none,id=$n,file=$n.qcow2,format=qcow2,cache=unsafe,discard=unmap"
            -device "ide-hd,drive=$n,bus=ahci.$i,serial=${d#*:},model=VBOX HARDDISK$([[ $n != sys ]] || echo ,bootindex=1)")
        i=$((i + 1))
    done
    # -daemonize non cambia cartella per i percorsi già aperti: i socket restano relativi a vm/.
    setsid qemu-system-x86_64 -name lab-rocky -machine q35,sata=off -accel tcg,thread=multi,tb-size=1024 \
        -cpu max -smp 2 -m 2048 -device ahci,id=ahci "${dischi[@]}" \
        -netdev "user,id=n0,hostfwd=tcp:127.0.0.1:$PORTA-:22" -device e1000,netdev=n0,romfile= \
        -display none -vga std -rtc base=utc -serial file:console.log \
        -monitor unix:mon.sock,server=on,wait=off -daemonize -pidfile pid "$@" ;;
acceso) acceso ;;
attendi)
    for ((t = SECONDS + ${1:-900}; SECONDS < t; )); do
        CT=5 timeout 20 ssh "${SSH[@]}" pino@127.0.0.1 true 2>/dev/null && exit 0
        acceso || { echo "QEMU non è acceso" >&2; exit 1; }
        sleep 2
    done
    echo "ssh non risponde" >&2; exit 1 ;;
ssh) exec ssh "${SSH[@]}" pino@127.0.0.1 "$@" ;;
mon) exec python3 -I ../monitor.py mon.sock "$*" ;;
spegni)
    acceso || exit 0
    p=$(cat pid); kill "$p"
    while kill -0 "$p" 2>/dev/null; do sleep 0.5; done ;;
*) sed -n '2,3p' ../vm.sh; exit 2 ;;
esac
