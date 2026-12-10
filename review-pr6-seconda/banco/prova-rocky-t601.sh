#!/usr/bin/env bash
# T601 — Rocky 9.8 dalla ISO minimal: la VM di partenza lab-rocky in QEMU.
#
# Prerequisito: rocky98-vbox.qcow2 = rocky98-installata.qcow2 (kickstart
# /var/tmp/review-pr6-v2/rocky/oemdrv/ks.cfg) con il profilo dell'installer
# riportato al nome che ha su VirtualBox (log/T601.log, sez. B; D-06).
# Questa prova crea sopra di essa lab-rocky.qcow2 e rifà sulla VM ciò che
# l'utente ha fatto nei laboratori prima della PR:
#   - laboratorio-installazione-rocky, passo 8: hostnamectl hostname lab-rocky
#   - laboratorio-port-scanner: scheda 2 su labnet, profilo labnet
# Poi controlla nomi delle schede e profili. Stampa ok/FALLITO per ogni punto.
set -uo pipefail
B="$(cd "$(dirname "$0")" && pwd)"
R=/var/tmp/review-pr6-v2/rocky
Q="$B/rocky-qemu.sh"
P=2222
OUT=$R/t601; mkdir -p "$OUT"
ok=0; ko=0
esito() { if [ "$1" = 0 ]; then echo "ok   $2"; ok=$((ok+1)); else echo "FALLITO $2"; ko=$((ko+1)); fi; }
vm() { "$Q" ssh "$P" "$@"; }
root() { "$Q" root "$P" "$1"; }

[ -f "$R/rocky98-vbox.qcow2" ] || { echo "manca rocky98-vbox.qcow2" >&2; exit 2; }
"$Q" spegni "$R/lab-rocky.qcow2" >/dev/null 2>&1 || true
rm -f "$R/lab-rocky.qcow2"
qemu-img create -q -f qcow2 -F qcow2 -b "$R/rocky98-vbox.qcow2" "$R/lab-rocky.qcow2"

# 1. Avvio con la scheda 2 su labnet già aggiunta (laboratorio port scanner)
"$Q" avvia "$R/lab-rocky.qcow2" base "$P" >/dev/null
"$Q" aspetta "$P" 900 > "$OUT/attesa1.txt"; esito $? "ssh entra come remoto dal NAT ($(cat "$OUT/attesa1.txt"))"
vm 'cat /etc/rocky-release; uname -r' > "$OUT/release.txt"
grep -q 'release 9.8' "$OUT/release.txt"; esito $? "Rocky 9.8: $(head -1 "$OUT/release.txt")"
vm 'ip -br link' > "$OUT/link-base.txt"
awk '$1!="lo"{print $1}' "$OUT/link-base.txt" | paste -sd' ' > "$OUT/nomi-base.txt"
[ "$(cat "$OUT/nomi-base.txt")" = "enp0s3 enp0s8" ]; esito $? "schede negli slot 3 e 8: $(cat "$OUT/nomi-base.txt")"
vm 'nmcli -t -f NAME,DEVICE,TYPE connection show' > "$OUT/profili-prima.txt"
grep -q '^enp0s3:enp0s3:' "$OUT/profili-prima.txt"; esito $? "l'installer ha creato il profilo «enp0s3»"
vm 'ls /etc/NetworkManager/system-connections/' > "$OUT/file-profili-prima.txt" 2>&1 || true

# 2. Laboratorio installazione, passo 8; laboratorio port scanner
root 'hostnamectl hostname lab-rocky' ; esito $? "hostnamectl hostname lab-rocky"
root 'nmcli connection add type ethernet ifname enp0s8 con-name labnet ipv4.method manual ipv4.addresses 192.168.77.10/24 && nmcli connection up labnet' > "$OUT/labnet.txt" 2>&1
esito $? "profilo labnet su enp0s8 (laboratorio port scanner)"
vm 'nmcli -t -f NAME,DEVICE,TYPE connection show; echo ---; ls /etc/NetworkManager/system-connections/ /run/NetworkManager/system-connections/ 2>&1; echo ---; ip -br addr' > "$OUT/profili-dopo.txt" 2>&1
grep -q '^labnet:enp0s8:' "$OUT/profili-dopo.txt"; esito $? "labnet attivo su enp0s8"

# 3. Riavvio: lo stato che rete-crea troverà nell'istantanea base-rete
root 'systemctl poweroff' >/dev/null 2>&1 || true
for _ in $(seq 1 120); do kill -0 "$(cat "$R/lab-rocky.pid" 2>/dev/null)" 2>/dev/null || break; sleep 2; done
! kill -0 "$(cat "$R/lab-rocky.pid" 2>/dev/null)" 2>/dev/null; esito $? "lab-rocky spenta"
echo "ok=$ok fail=$ko"
[ "$ko" -eq 0 ]
