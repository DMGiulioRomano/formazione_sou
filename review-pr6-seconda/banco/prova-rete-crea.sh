#!/usr/bin/env bash
# T303 — make rete-crea sul simulatore: primo giro, rilanci, casi di rifiuto.
# Uso: banco/prova-rete-crea.sh   (stampa una riga per prova e ok=N fail=M)
# Niente pipefail: i controlli fanno «VBoxManage … | grep -q», e grep -q chiude
# la pipe alla prima riga; sotto carico VBoxManage prende SIGPIPE e la pipe
# fallirebbe anche con la riga trovata (T806b).
set -u
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-t303 VBOXSIM_NETNS=0
PR="${PR:-/home/user/pr6}"
OUT=/var/tmp/review-pr6-v2/t303
mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }
crea() { (cd "$PR" && make rete-crea) >"$OUT/$1.txt" 2>&1; echo $? >"$OUT/$1.rc"; }
rc() { cat "$OUT/$1.rc"; }
info() { VBoxManage showvminfo "$1" --machinereadable; }
k() { info "$1" | grep -qx "$2"; }
nuovo() { VBoxManage _sim reset; VBoxManage _sim seed; }

# ── S1 primo giro ────────────────────────────────────────────────────
nuovo; crea s1
t "S1 rc=0" '[[ $(rc s1) == 0 ]]'
for b in lab-arch lab-rocky deb-base; do
  t "S1 $b ha l'istantanea base-rete" "VBoxManage snapshot $b list --machinereadable | grep -qx 'SnapshotName=\"base-rete\"'"
done
t "S1 gestione: .1-.9, /24, attiva" 'o=$(VBoxManage list hostonlynets); grep -qx "Name:            gestione" <<<"$o" && grep -qx "LowerIP:         192.168.56.1" <<<"$o" && grep -qx "UpperIP:         192.168.56.9" <<<"$o" && grep -qx "NetworkMask:     255.255.255.0" <<<"$o" && grep -qx "State:           Enabled" <<<"$o"'
# vm id porta ram rete3 rete4
while read -r vm id porta ram r3 r4; do
  hid=$(printf '%02X' "$id")
  t "S1 $vm RAM $ram, 1 CPU" "k $vm 'memory=$ram' && k $vm 'cpus=1'"
  t "S1 $vm scheda 1 NAT, cavo on, MAC 08002700${hid}01" "k $vm 'nic1=\"nat\"' && k $vm 'cableconnected1=\"on\"' && k $vm 'macaddress1=\"08002700${hid}01\"'"
  t "S1 $vm un solo inoltro: ssh 127.0.0.1:$porta -> 22" "[[ \$(info $vm | grep -c '^Forwarding(') == 1 ]] && k $vm 'Forwarding(0)=\"ssh,tcp,127.0.0.1,$porta,,22\"'"
  t "S1 $vm scheda 2 gestione, MAC 08002700${hid}02" "k $vm 'nic2=\"hostonlynetwork\"' && k $vm 'hostonly-network2=\"gestione\"' && k $vm 'macaddress2=\"08002700${hid}02\"'"
  t "S1 $vm scheda 3 $r3, MAC 08002700${hid}03" "k $vm 'nic3=\"intnet\"' && k $vm 'intnet3=\"$r3\"' && k $vm 'macaddress3=\"08002700${hid}03\"'"
  if [[ "$r4" == "-" ]]; then
    t "S1 $vm scheda 4 spenta" "k $vm 'nic4=\"none\"'"
  else
    t "S1 $vm scheda 4 $r4, MAC 08002700${hid}04" "k $vm 'nic4=\"intnet\"' && k $vm 'intnet4=\"$r4\"' && k $vm 'macaddress4=\"08002700${hid}04\"'"
  fi
  t "S1 $vm lettore DVD vuoto" "k $vm '\"SATA-1-0\"=\"emptydrive\"'"
done <<'EOF'
net-debian 30 2230 512 lan srv
net-arch 10 2210 512 lan -
net-rocky 20 2220 1024 lan -
EOF
for v in net-debian net-arch net-rocky; do info "$v" | grep -v '^VMStateChangeTime\|^UUID\|Snapshot' >"$OUT/s1-$v.info"; done

# ── S2 rilancio subito dopo: nulla cambia ────────────────────────────
crea s2
t "S2 rc=0" '[[ $(rc s2) == 0 ]]'
t "S2 tre volte «esiste già» per i cloni" '[[ $(grep -c "^  esiste già$" "$OUT/s2.txt") == 3 ]]'
t "S2 «'\''gestione'\'' esiste già»" 'grep -q "'\''gestione'\'' esiste già" "$OUT/s2.txt"'
for v in net-debian net-arch net-rocky; do
  t "S2 $v identica a S1" "diff <(info $v | grep -v '^VMStateChangeTime\|^UUID\|Snapshot') '$OUT/s1-$v.info'"
done

# ── S3 rilancio con un clone acceso ──────────────────────────────────
VBoxManage modifyvm net-arch --cable-connected3 off
VBoxManage _sim state net-arch running
VBoxManage modifyvm net-rocky --cable-connected3 off >/dev/null
crea s3
t "S3 make esce con 2 (script con 1)" '[[ $(rc s3) == 2 ]]'
t "S3 messaggio per il clone acceso" "grep -q \"'net-arch' è 'running': la salto. Spegnila e rilancia.\" '$OUT/s3.txt'"
t "S3 gli altri cloni sono stati sistemati" "k net-rocky 'cableconnected3=\"on\"'"
t "S3 riga finale «erano accesi»" "grep -q 'Alcuni cloni erano accesi e non sono stati toccati: spegnili e rilancia.' '$OUT/s3.txt'"

# ── S4 rilancio con un clone salvato ─────────────────────────────────
VBoxManage _sim state net-arch saved
crea s4
t "S4 make esce con 2" '[[ $(rc s4) == 2 ]]'
t "S4 consiglio giusto per il clone: discardstate" "grep -q 'VBoxManage discardstate net-arch' '$OUT/s4.txt'"
t "S4 riga finale uguale a S3: «erano accesi ... spegnili»" "grep -q 'Alcuni cloni erano accesi e non sono stati toccati: spegnili e rilancia.' '$OUT/s4.txt'"
(cd "$PR" && make rete-spegni) >"$OUT/s4-spegni.txt" 2>&1; echo $? >"$OUT/s4-spegni.rc"
t "S4 seguendo la riga finale: rete-spegni esce 0 e non dice nulla del clone salvato" "[[ \$(cat '$OUT/s4-spegni.rc') == 0 ]] && ! grep -q net-arch '$OUT/s4-spegni.txt'"
crea s4bis
t "S4 e il rilancio si ferma di nuovo (make 2)" '[[ $(rc s4bis) == 2 ]]'
VBoxManage discardstate net-arch >/dev/null 2>&1 || VBoxManage _sim state net-arch poweroff

# ── S5 VM di partenza accesa al primo giro ───────────────────────────
nuovo; VBoxManage _sim state lab-rocky running
crea s5
t "S5 rc diverso da 0" '[[ $(rc s5) != 0 ]]'
t "S5 messaggio: spegnila prima dell'istantanea" "grep -q \"'lab-rocky' è 'running': spegnila prima dell'istantanea.\" '$OUT/s5.txt'"
t "S5 nessun net-rocky creato" '! VBoxManage list vms | grep -q "^\"net-rocky\" "'
VBoxManage _sim state lab-rocky poweroff
crea s5bis
t "S5 spenta la VM, il rilancio chiude (rc=0)" '[[ $(rc s5bis) == 0 ]]'

# ── S6 gestione già esistente con un intervallo diverso (D-03) ───────
nuovo
VBoxManage hostonlynet add --name=gestione --netmask=255.255.255.0 --lower-ip=192.168.56.1 --upper-ip=192.168.56.50 --enable
crea s6
t "S6 make esce con 2" '[[ $(rc s6) == 2 ]]'
t "S6 nessun clone creato" '! VBoxManage list vms | grep -q "^\"net-"'
sed -n '/VBoxManage hostonlynet modify/,/--upper-ip/p' "$OUT/s6.txt" | sed 's/\\$//' | tr -s ' \n' ' ' >"$OUT/s6.cmd"
t "S6 il comando stampato, lanciato com'è, funziona" "bash -c \"\$(cat '$OUT/s6.cmd')\""
crea s6bis
t "S6 poi il rilancio chiude (rc=0)" '[[ $(rc s6bis) == 0 ]]'

# ── S7 dopo l'istantanea pronto il rilancio non tocca i cloni ────────
for v in net-debian net-arch net-rocky; do VBoxManage snapshot "$v" take pronto >/dev/null; done
VBoxManage modifyvm net-arch --cable-connected1 off
crea s7
t "S7 rc=0" '[[ $(rc s7) == 0 ]]'
t "S7 tre volte «schede lasciate come sono»" '[[ $(grep -c "schede lasciate come sono" "$OUT/s7.txt") == 3 ]]'
t "S7 il cavo staccato resta staccato" "k net-arch 'cableconnected1=\"off\"'"

echo "ok=$ok fail=$ko"
[[ $ko == 0 ]]
