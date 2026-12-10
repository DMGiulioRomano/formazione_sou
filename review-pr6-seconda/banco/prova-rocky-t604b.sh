#!/usr/bin/env bash
# T604b — Rocky 9.8: i tentativi di NetworkManager su enp0s9 prima del passo 4.
#
# Prerequisito: net-rocky.qcow2 con l'istantanea «pronto».
# Dopo l'avvio da «pronto», NetworkManager chiede l'indirizzo in DHCP su lan,
# dove nessuno risponde. Questa prova:
#   1. registra dal giornale (non persistente: tutto nello stesso avvio) gli
#      stati di enp0s9 per 10 minuti, con i tempi;
#   2. quando enp0s9 è «disconnected», stacca e riattacca il cavo (il passo 3
#      della lezione) e guarda se NetworkManager «riattiva il profilo e
#      ricomincia a chiedere l'indirizzo» (01-un-cavo.md:170).
set -uo pipefail
B="$(cd "$(dirname "$0")" && pwd)"
R=/var/tmp/review-pr6-v2/rocky
Q="$B/rocky-qemu.sh"
D=$R/net-rocky.qcow2
OUT=$R/t604b; rm -rf "$OUT"; mkdir -p "$OUT"
ok=0; ko=0
esito() { if [ "$1" = 0 ]; then echo "ok   $2"; ok=$((ok+1)); else echo "FALLITO $2"; ko=$((ko+1)); fi; }
SSHOPT=(-i "$R/id_t6" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null
        -o LogLevel=ERROR -o ConnectTimeout=5 -o BatchMode=yes)
# shellcheck disable=SC2029
vm() { ssh "${SSHOPT[@]}" remoto@192.168.56.20 "$@"; }
# shellcheck disable=SC2029
root() { printf 'remoto\n' | ssh "${SSHOPT[@]}" remoto@192.168.56.20 "sudo -S -p '' bash -c $(printf %q "$1")"; }
stato9() { vm 'nmcli -t device | grep ^enp0s9' 2>/dev/null; }

"$Q" spegni "$D" >/dev/null 2>&1 || true
qemu-img snapshot -a pronto "$D"; esito $? "ripristino dell'istantanea «pronto»"
"$Q" avvia "$D" clone 2220 >/dev/null
"$Q" mon "$D" 'set_link nat off' >/dev/null
t=0; until vm true 2>/dev/null; do sleep 5; t=$((t+5)); [ $t -lt 900 ] || break; done
vm true; esito $? "ssh da gestione"

# 1. Aspetta il primo «disconnected» (al massimo 10 minuti), campionando ogni 10 s
t=0; : > "$OUT/campioni.txt"
while [ $t -le 600 ]; do
    s=$(stato9); printf '%s %4ss %s\n' "$(vm 'cut -d. -f1 /proc/uptime')" "$t" "$s" >> "$OUT/campioni.txt"
    case $s in *:disconnected:*) break ;; esac
    sleep 10; t=$((t+10))
done
grep -q ':disconnected:' "$OUT/campioni.txt"; esito $? "enp0s9 diventa «disconnected» senza profilo (uptime $(awk '/disconnected/{print $1; exit}' "$OUT/campioni.txt") s)"

# 2. Il passo 3 della lezione a scheda «disconnected»
"$Q" mon "$D" 'set_link n3 off' >/dev/null; sleep 6
stato9 > "$OUT/staccato.txt"
"$Q" mon "$D" 'set_link n3 on' >/dev/null
: > "$OUT/riattacco.txt"; t0=$(date +%s)
for _ in $(seq 1 13); do printf '%3ss %s\n' $(( $(date +%s) - t0 )) "$(stato9)" >> "$OUT/riattacco.txt"; sleep 5; done
grep -q 'unavailable' "$OUT/staccato.txt"; esito $? "a cavo staccato: $(cat "$OUT/staccato.txt")"
grep -q ':connecting' "$OUT/riattacco.txt"; esito $? "dopo il riattacco NetworkManager ricomincia a chiedere l'indirizzo: $(grep -m1 ':connecting' "$OUT/riattacco.txt" || tail -1 "$OUT/riattacco.txt")"

# 3. Il resto dei 10 minuti, poi il giornale di NetworkManager
sleep 240
root 'journalctl -b -o short-monotonic --no-pager -u NetworkManager' > "$OUT/nm-giornale.txt" 2>&1
grep -E 'device \(enp0s9\): state change|enp0s9.*(dhcp4|blocked|retries|autoconnect)|Wired connection 1.*(blocked|retries|autoconnect)|policy: (auto-activating|disabling autoconnect)' "$OUT/nm-giornale.txt" > "$OUT/nm-enp0s9.txt"
grep -c 'state change: disconnected -> prepare' "$OUT/nm-enp0s9.txt" > "$OUT/attivazioni.txt"
echo "nota: attivazioni di enp0s9 nel giornale: $(cat "$OUT/attivazioni.txt")"
root 'nmcli -f connection.autoconnect-retries,ipv4.dhcp-timeout,ipv4.may-fail,ipv6.method connection show "Wired connection 1"; NetworkManager --print-config 2>/dev/null | grep -iE "autoconnect|retries|timeout" ' > "$OUT/impostazioni.txt" 2>&1
echo "ok=$ok fail=$ko   (uscite in $OUT; la VM resta accesa)"
[ "$ko" -eq 0 ]
