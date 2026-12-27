#!/bin/bash
# vm.sh start NOME BASE PORTA [seed]  | qmp NOME CMD | ssh NOME CMD | stop NOME
# Banco della review: AHCI, sistema 20 GiB e tre dischi da 2 GiB «VBOX HARDDISK».
B=/home/user/banco; R=$B/run; cmd=$1 n=$2; shift 2
porta() { cat $R/$n.porta; }
case $cmd in
start)
  base=$1 p=$2 seed=${3:-}
  echo $p >$R/$n.porta
  [ -f $B/img/$n-sys.qcow2 ] || qemu-img create -q -f qcow2 -b $base -F qcow2 $B/img/$n-sys.qcow2 20G
  for i in 1 2 3; do [ -f $B/img/$n-d$i.qcow2 ] || qemu-img create -q -f qcow2 $B/img/$n-d$i.qcow2 2G; done
  D=(); i=0
  for d in sys d1 d2 d3; do
    case $d in sys) s=VB00000000-aaaa0000;; d1) s=VB11111111-aaaa1111;; d2) s=VB22222222-bbbb2222;; d3) s=VB33333333-cccc3333;; esac
    D+=(-drive if=none,id=$d,file=$B/img/$n-$d.qcow2,format=qcow2,cache=unsafe,discard=unmap -device "ide-hd,drive=$d,bus=ahci.$i,serial=$s,model=VBOX HARDDISK$([ $d = sys ] && echo ,bootindex=1)"); i=$((i+1))
  done
  [ -n "$seed" ] && D+=(-drive if=none,id=cd,media=cdrom,readonly=on,file=$B/seed.iso -device ide-cd,drive=cd,bus=ahci.5)
  exec setsid qemu-system-x86_64 -name $n -machine q35,sata=off -accel tcg,thread=multi,tb-size=1024 -cpu max -smp 2 -m ${MEM:-2048} \
    -device ahci,id=ahci "${D[@]}" -netdev user,id=n0,hostfwd=tcp:127.0.0.1:$p-:22 -device e1000,netdev=n0 \
    -display none -vga std -rtc base=utc \
    -chardev socket,id=ser,path=$R/$n.ser,server=on,wait=off,logfile=$R/$n.log -serial chardev:ser \
    -monitor unix:$R/$n.mon,server=on,wait=off -daemonize -pidfile $R/$n.pid ;;
mon) printf '%s\n' "$*" | socat -t${T:-3} - UNIX-CONNECT:$R/$n.mon | tr -d '\r' | tail -n +2 ;;
ssh) exec ssh -q -i $R/id -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=${CT:-10} -o ServerAliveInterval=15 -p $(porta) ${U:-pino}@127.0.0.1 "$@" ;;
put) exec scp -q -r -i $R/id -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -P $(porta) "$1" pino@127.0.0.1:"$2" ;;
wait) for ((k=0;k<${1:-300};k+=3)); do CT=3 $0 ssh $n true 2>/dev/null && exit 0; sleep 3; done; exit 1 ;;
stop) kill "$(cat $R/$n.pid)" ;;
esac
