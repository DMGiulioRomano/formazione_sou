#!/usr/bin/env bash
# T604 — Rocky 9.8: riavvio e attesa della rete.
#
# Prerequisito: net-rocky.qcow2 con l'istantanea «pronto» (prova-rocky-t603.sh).
# Due avvii, entrambi con il cavo NAT staccato come dopo rete-pronto:
#   1. dall'istantanea pronto (enp0s9 ha solo il profilo automatico): quanto
#      aspetta la rete, cosa dice systemctl is-system-running, e come resta
#      enp0s9 nei minuti seguenti (il passo 2 della lezione lo guarda);
#   2. dopo il passo 4 della lezione (profilo lan su enp0s9) e un riavvio:
#      il degraded sparisce? quali metriche hanno le rotte (R22)?
# Controlla anche «dopo un riavvio vince gestione, e nessuna rotta default
# arriva da enp0s8» (00-percorso.md:138).
set -uo pipefail
B="$(cd "$(dirname "$0")" && pwd)"
R=/var/tmp/review-pr6-v2/rocky
Q="$B/rocky-qemu.sh"
D=$R/net-rocky.qcow2
OUT=$R/t604; rm -rf "$OUT"; mkdir -p "$OUT"
ok=0; ko=0
esito() { if [ "$1" = 0 ]; then echo "ok   $2"; ok=$((ok+1)); else echo "FALLITO $2"; ko=$((ko+1)); fi; }
SSHOPT=(-i "$R/id_t6" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null
        -o LogLevel=ERROR -o ConnectTimeout=5 -o BatchMode=yes)
# shellcheck disable=SC2029
vm() { ssh "${SSHOPT[@]}" remoto@192.168.56.20 "$@"; }
# shellcheck disable=SC2029
root() { printf 'remoto\n' | ssh "${SSHOPT[@]}" remoto@192.168.56.20 "sudo -S -p '' bash -c $(printf %q "$1")"; }

accendi() {   # accendi <etichetta>: avvio con NAT staccato, attesa di ssh e della fine dell'avvio
    local e=$1 t=0
    "$Q" avvia "$D" clone 2220 >/dev/null
    "$Q" mon "$D" 'set_link nat off' >/dev/null
    until vm true 2>/dev/null; do sleep 5; t=$((t+5)); [ $t -lt 900 ] || break; done
    echo "$t" > "$OUT/$e-ssh-secondi.txt"
    # fine dell'avvio: nessun job di systemd in coda
    t=0; until [ "$(vm 'systemctl list-jobs --no-legend | wc -l' 2>/dev/null)" = 0 ]; do sleep 5; t=$((t+5)); [ $t -lt 600 ] || break; done
    vm 'systemctl is-system-running; echo ---; systemctl --failed --no-legend; echo ---;
        systemd-analyze 2>&1 | head -2; echo ---; systemd-analyze blame 2>/dev/null | head -5; echo ---;
        journalctl -b -u NetworkManager-wait-online --no-pager -o short-monotonic; echo ---;
        nmcli -t -f NAME,DEVICE,AUTOCONNECT-PRIORITY connection show --active; echo ---;
        nmcli -t device; echo ---; ip route' > "$OUT/$e-stato.txt" 2>&1
}

"$Q" spegni "$D" >/dev/null 2>&1 || true
qemu-img snapshot -a pronto "$D"; esito $? "ripristino dell'istantanea «pronto»"

# 1. Avvio dall'istantanea pronto
accendi pronto
head -1 "$OUT/pronto-stato.txt" > "$OUT/pronto-is-system-running.txt"
grep -qx degraded "$OUT/pronto-is-system-running.txt"; esito $? "avvio da pronto: is-system-running = $(cat "$OUT/pronto-is-system-running.txt")"
grep -q 'NetworkManager-wait-online.service' "$OUT/pronto-stato.txt"; esito $? "avvio da pronto: l'unità fallita è NetworkManager-wait-online"
grep -q '^gestione:enp0s8:10$' "$OUT/pronto-stato.txt"; esito $? "avvio da pronto: gestione attivo su enp0s8"
! grep -q '^default' "$OUT/pronto-stato.txt"; esito $? "avvio da pronto: nessuna rotta default"
# enp0s9 nei minuti dopo l'avvio: ogni 30 s per 8 minuti
for i in $(seq 0 16); do
    printf '%3ss %s\n' $((i*30)) "$(vm 'nmcli -t device | grep ^enp0s9' 2>&1)"
    [ "$i" = 16 ] || sleep 30
done > "$OUT/pronto-enp0s9-nel-tempo.txt"
# La lezione (passo 2) lo dà sempre in «connecting» con «Wired connection 1»;
# NetworkManager invece smette dopo qualche tentativo e poi riprova (R23, T604b).
grep -q ':connecting (getting IP configuration):Wired connection 1' "$OUT/pronto-enp0s9-nel-tempo.txt" &&
grep -q ':disconnected:$' "$OUT/pronto-enp0s9-nel-tempo.txt"
esito $? "avvio da pronto (R23): in 8 minuti enp0s9 passa da «connecting» a «disconnected» senza profilo, e viceversa"

# 2. Il passo 4 della lezione, poi un riavvio
root 'nmcli connection add type ethernet ifname enp0s9 con-name lan ipv4.method manual ipv4.addresses 192.168.10.20/24 connection.autoconnect-priority 10 && nmcli connection up lan' > "$OUT/passo4.txt" 2>&1
esito $? "passo 4 della lezione: profilo lan"
vm 'ip route' > "$OUT/passo4-route.txt"
root 'systemctl reboot' >/dev/null 2>&1 || true
sleep 20
t=0; until vm true 2>/dev/null; do sleep 5; t=$((t+5)); [ $t -lt 900 ] || break; done
t=0; until [ "$(vm 'systemctl list-jobs --no-legend | wc -l' 2>/dev/null)" = 0 ]; do sleep 5; t=$((t+5)); [ $t -lt 600 ] || break; done
vm 'systemctl is-system-running; echo ---; systemctl --failed --no-legend; echo ---;
    journalctl -b -u NetworkManager-wait-online --no-pager -o short-monotonic; echo ---;
    nmcli -t -f NAME,DEVICE,AUTOCONNECT-PRIORITY connection show --active; echo ---; ip route' > "$OUT/riavvio-stato.txt" 2>&1
head -1 "$OUT/riavvio-stato.txt" > "$OUT/riavvio-is-system-running.txt"
grep -qx running "$OUT/riavvio-is-system-running.txt"; esito $? "dopo il passo 4 e un riavvio: is-system-running = $(cat "$OUT/riavvio-is-system-running.txt")"
grep -q '^lan:enp0s9:10$' "$OUT/riavvio-stato.txt"; esito $? "dopo il riavvio: lan attivo su enp0s9"
grep -q '^gestione:enp0s8:10$' "$OUT/riavvio-stato.txt"; esito $? "dopo il riavvio: vince gestione su enp0s8"
! grep -q '^default' "$OUT/riavvio-stato.txt"; esito $? "dopo il riavvio: nessuna rotta default"
grep -E '^192.168.10.0/24 ' "$OUT/riavvio-stato.txt" > "$OUT/riavvio-rotta-lan.txt"
echo "nota: metriche dopo il passo 4: $(grep -o -E '^[0-9./]+ dev [a-z0-9]+|metric [0-9]+' "$OUT/passo4-route.txt" | paste -sd' ')"
echo "nota: metriche dopo il riavvio: $(grep -A9 '^---' "$OUT/riavvio-stato.txt" | grep -o -E '^[0-9./]+ dev [a-z0-9]+|metric [0-9]+' | paste -sd' ')"
! grep -q 'metric 102 *$' "$OUT/riavvio-rotta-lan.txt"; esito $? "dopo il riavvio la rotta di lan non ha metric 102 (R22): $(cat "$OUT/riavvio-rotta-lan.txt")"
echo "ok=$ok fail=$ko   (uscite in $OUT; la VM resta accesa)"
[ "$ko" -eq 0 ]
