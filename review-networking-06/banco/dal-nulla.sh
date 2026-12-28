#!/usr/bin/env bash
# dal-nulla.sh: aspetta la fine di installa-deb.sh e di prep-rocky.sh, poi prep-deb.sh nel chroot e prepara-banco.sh
cd "$(dirname "$0")"; . ./amb.sh; set -e
while pgrep -f 'qemu-system.*deb-inst.qcow2' >/dev/null || pgrep -f 'qemu-system.*base-rocky.qcow2,if' >/dev/null; do sleep 3; done
echo "immagini pronte [$(date +%T)]"
[ -f "$LAV/vm/base-deb.qcow2" ] || cp "$LAV/vm/deb-inst.qcow2" "$LAV/vm/base-deb.qcow2"
./prep-disco.sh "$LAV/vm/base-deb.qcow2" ./prep-deb.sh "$(cat "$LAV/vm/key.pub")" > "$LAV/log/prep-deb-chroot.log" 2>&1
echo "deb-base pronta [$(date +%T)]"
./prepara-banco.sh > ../log/prepara-banco.log 2>&1; echo "banco: codice $? [$(date +%T)]"
