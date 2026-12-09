#!/usr/bin/env bash
# T403b — I programmi awk del kit con l'awk di Kernighan (original-awk, lo
# stesso autore e la stessa base dell'awk di macOS) contro mawk:
#  1. il programma di crea-banco.sh che legge `list hostonlynets`;
#  2. `make help`, che con le righe della PR elenca anche lab-clona e rete-*.
# Richiede original-awk (apt). Uso: banco/prova-awk.sh
set -uo pipefail
PR="${PR:-/home/user/pr6}"
OUT=/var/tmp/review-pr6-v2/t403b
mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }

command -v original-awk >/dev/null || { echo "manca original-awk"; exit 2; }

# Il programma, preso così com'è da crea-banco.sh (fra `awk '` e `')"`)
sed -n "/^reti=\"\$(VBoxManage list hostonlynets | awk '\$/,/')\"\$/p" \
  "$PR/lab/networking/crea-banco.sh" | sed '1d;$s/'"'"')"$//' > "$OUT/prog.awk"
t "programma estratto (4 regole)" '[[ $(grep -c "^  /\\^" "$OUT/prog.awk") == 4 ]]'

# Ingressi nel formato di listHostOnlyNetworks (banco/formati.md)
rete() { printf 'Name:            %s\nGUID:            00000000-0000-0000-0000-00000000000%s\n\nState:           Enabled\nNetworkMask:     %s\nLowerIP:         %s\nUpperIP:         %s\nVBoxNetworkName: hostonly-%s\n\n' "$1" "$2" "$3" "$4" "$5" "$1"; }
: > "$OUT/in-vuoto.txt"
rete gestione 1 255.255.255.0 192.168.56.1 192.168.56.9 > "$OUT/in-una.txt"
{ rete gestione 1 255.255.255.0 192.168.56.1 192.168.56.9
  rete "Rete di casa" 2 255.255.0.0 192.168.0.1 192.168.0.200
  rete altra 3 255.255.255.128 10.0.2.1 10.0.2.100; } > "$OUT/in-tre.txt"

printf '' > "$OUT/att-vuoto.txt"
printf 'gestione|255.255.255.0|192.168.56.1|192.168.56.9\n' > "$OUT/att-una.txt"
printf '%s\n' 'gestione|255.255.255.0|192.168.56.1|192.168.56.9' \
  'Rete di casa|255.255.0.0|192.168.0.1|192.168.0.200' \
  'altra|255.255.255.128|10.0.2.1|10.0.2.100' > "$OUT/att-tre.txt"

for c in vuoto una tre; do
  for a in mawk original-awk; do
    "$a" -f "$OUT/prog.awk" < "$OUT/in-$c.txt" > "$OUT/out-$c.$a.txt" 2>&1
    echo $? > "$OUT/out-$c.$a.rc"
  done
  t "hostonlynets, $c: original-awk rc=0 e uscita attesa" '[[ $(cat "$OUT/out-$c.original-awk.rc") == 0 ]] && cmp -s "$OUT/out-$c.original-awk.txt" "$OUT/att-$c.txt"'
  t "hostonlynets, $c: mawk uguale a original-awk" 'cmp -s "$OUT/out-$c.mawk.txt" "$OUT/out-$c.original-awk.txt"'
done

# make help con awk = original-awk (grep resta quello di GNU: T403c)
mkdir -p "$OUT/bin"; ln -sf "$(command -v original-awk)" "$OUT/bin/awk"
(cd "$PR" && make help) > "$OUT/help.mawk.txt" 2>&1; echo $? > "$OUT/help.mawk.rc"
(cd "$PR" && PATH="$OUT/bin:$PATH" make help) > "$OUT/help.oawk.txt" 2>&1; echo $? > "$OUT/help.oawk.rc"
t "make help con original-awk: rc=0" '[[ $(cat "$OUT/help.oawk.rc") == 0 ]]'
t "make help: uscita uguale con i due awk" 'cmp -s "$OUT/help.mawk.txt" "$OUT/help.oawk.txt"'
t "make help: lab-clona con la descrizione intera (contiene «:»)" 'grep -q "lab-clona.*Clone collegato: VM=<nuova> SORGENTE=<vm> \[ISTANTANEA=<nome>\]" "$OUT/help.oawk.txt"'
t "make help: rete-nat con la descrizione intera (contiene «:» e «|»)" 'grep -q "rete-nat.*Cavo NAT di una VM: NODO=<vm> CAVO=on|off" "$OUT/help.oawk.txt"'
t "make help: le 11 ricette rete-*" '[[ $(grep -c "rete-[a-z]*" "$OUT/help.oawk.txt") == 11 ]]'

echo "ok=$ok fail=$ko"
(( ko == 0 ))
