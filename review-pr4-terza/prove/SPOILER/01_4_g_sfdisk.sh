# giusta: sfdisk --dump ripulito, wipefs -n per la destinazione, conti su --json
f=/home/pino/formazione_sou/lab/linux/palestra/l01/clona-schema.sh; cat >$f <<'S'
#!/bin/bash
set -u
u() { echo "$1" >&2; exit "$2"; }
(($# == 2)) || u "uso: $0 SORGENTE DESTINAZIONE" 2
s=$1 d=$2
[[ -b $s && -b $d ]] || u "non è un dispositivo" 2
[[ $(stat -Lc %t:%T "$s") != $(stat -Lc %t:%T "$d") ]] || u "stesso disco" 2
j=$(sfdisk -J "$s" 2>/dev/null) || u "sorgente senza tabella" 2
grep -q "$(stat -Lc '%t' "$d")" /dev/null
mm=$((0x$(stat -Lc %t "$d"))):$((0x$(stat -Lc %T "$d")))
while read -r a b; do [[ $a == "$mm" ]] && u "in uso" 3; done < <(awk '{print $3, $5}' /proc/self/mountinfo)
for p in "$d" "$d"p* "$d"[0-9]*; do [[ -b $p ]] || continue
  m=$((0x$(stat -Lc %t "$p"))):$((0x$(stat -Lc %T "$p"))); awk -v m="$m" '$3 == m {e=1} END {exit !e}' /proc/self/mountinfo && u "montata" 3
  [[ -z $(wipefs -n "$p" 2>/dev/null) ]] || u "$p contiene qualcosa" 3; done
[[ -z $(wipefs -n "$d") ]] || u "contiene qualcosa" 3
fine=$(jq '[.partitiontable.partitions[]? | .start + .size] | max // 0' <<<"$j")
tot=$(($(blockdev --getsize64 "$d") / 512)); [[ $(jq -r .partitiontable.label <<<"$j") == gpt ]] && tot=$((tot - 33))
((fine <= tot)) || u "troppo piccola" 4
sfdisk -d "$s" | sed -E '/^(label-id|last-lba|first-lba|table-length):/d; s/, uuid=[0-9A-F-]+//' | sfdisk -q "$d" || exit 1
S
chmod +x $f
