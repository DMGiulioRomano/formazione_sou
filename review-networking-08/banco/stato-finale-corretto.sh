#!/usr/bin/env bash
# stato-finale-corretto.sh: su un banco portato allo stato finale senza fare i passi, prove.sh prima e dopo la correzione proposta
cd "$(dirname "$0")"; . ./amb.sh; L=${L:-$KIT/studio/lezioni/networking/08-firewall.md}
n=$(./blocchi.py "$L" | awk -F' [|] ' 'index($2,"Prima di")==1 && index($3,"Sulla Arch e sulla Rocky")==1 {print $1+0}' | head -1); b=$(./blocchi.py "$L" "$n"); echo "riquadro $n: $(head -1 <<< "$b")"
for h in 10 20; do echo "== 192.168.56.$h, prima"; $S remoto@192.168.56.$h 'bash ~/prove.sh; echo "codice $?"'; $S remoto@192.168.56.$h "$b" > /dev/null; echo "== 192.168.56.$h, creato prove.sh con il riquadro"; $S remoto@192.168.56.$h 'bash ~/prove.sh'; done
