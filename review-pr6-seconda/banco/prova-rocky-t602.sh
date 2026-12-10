#!/usr/bin/env bash
# T602 — Rocky 9.8: il clone net-rocky e la preparazione del percorso
# (00-percorso.md, «Preparare le macchine», punto 3, riquadro della Rocky).
#
# Prerequisito: lab-rocky.qcow2 prodotto da prova-rocky-t601.sh, spento.
# net-rocky.qcow2 è un disco differenziale sopra lab-rocky.qcow2, come il
# clone collegato di rete-crea sopra l'istantanea base-rete. Le schede del
# clone hanno i MAC del kit (08:00:27:00:14:0N) e stanno negli slot 3, 8, 9.
#
# Rete di gestione: il ponte vb-gestione con 192.168.56.1 fa da Mac; dnsmasq
# distribuisce .2-.9 SENZA gateway (VARIANTE=router lo aggiunge, per vedere
# cosa cambierebbe se il DHCP del Mac lo desse).
#
# Differenze dal Mac, dichiarate: dnf passa dal proxy del container
# (10.0.2.2) e usa dl.rockylinux.org al posto della lista dei mirror; il
# certificato del proxy è aggiunto alle CA della VM. Nient'altro cambia.
set -uo pipefail
B="$(cd "$(dirname "$0")" && pwd)"
R=/var/tmp/review-pr6-v2/rocky
Q="$B/rocky-qemu.sh"
P=2220
VARIANTE=${VARIANTE:-senza-router}
OUT=$R/t602-$VARIANTE; rm -rf "$OUT"; mkdir -p "$OUT"
ok=0; ko=0
esito() { if [ "$1" = 0 ]; then echo "ok   $2"; ok=$((ok+1)); else echo "FALLITO $2"; ko=$((ko+1)); fi; }
vm() { "$Q" ssh "$P" "$@"; }
root() { "$Q" root "$P" "$1"; }

[ -f "$R/lab-rocky.qcow2" ] || { echo "manca lab-rocky.qcow2 (prova-rocky-t601.sh)" >&2; exit 2; }
"$Q" spegni "$R/net-rocky.qcow2" >/dev/null 2>&1 || true
rm -f "$R/net-rocky.qcow2"
qemu-img create -q -f qcow2 -F qcow2 -b "$R/lab-rocky.qcow2" "$R/net-rocky.qcow2"

# DHCP sulla rete di gestione
ip link show vb-gestione >/dev/null 2>&1 || { ip link add vb-gestione type bridge; }
ip link set vb-gestione up
ip -br addr show vb-gestione | grep -q 192.168.56.1/ || ip addr add 192.168.56.1/24 dev vb-gestione
pkill -f 'dnsmasq.*vb-gestione' 2>/dev/null || true
opz=(--dhcp-option=3)            # opzione 3 (router) vuota: nessun gateway
[ "$VARIANTE" = router ] && opz=("--dhcp-option=3,192.168.56.1")
dnsmasq --interface=vb-gestione --bind-interfaces --port=0 --no-resolv \
    --dhcp-range=192.168.56.2,192.168.56.9,255.255.255.0,10m "${opz[@]}" \
    --dhcp-leasefile="$OUT/leases" --log-dhcp --log-facility="$OUT/dnsmasq.log" \
    --pid-file="$OUT/dnsmasq.pid"

# 1. Primo avvio del clone, con il cavo NAT attaccato (come dopo rete-crea)
"$Q" avvia "$R/net-rocky.qcow2" clone "$P" >/dev/null
"$Q" aspetta "$P" 900 > "$OUT/attesa1.txt"; esito $? "ssh dal NAT sulla porta del server ($(cat "$OUT/attesa1.txt"))"
vm 'hostname; ip -br link; echo ---; nmcli -t -f NAME,UUID,DEVICE,TYPE,AUTOCONNECT-PRIORITY connection show; echo ---; ip -br addr; echo ---; ip route' > "$OUT/clone-prima.txt" 2>&1
grep -q '^lab-rocky$' "$OUT/clone-prima.txt"; esito $? "il clone si chiama ancora lab-rocky"
awk 'NR>1 && /^---/{exit} /^enp/{print $1}' "$OUT/clone-prima.txt" | paste -sd' ' > "$OUT/nomi.txt"
[ "$(cat "$OUT/nomi.txt")" = "enp0s3 enp0s8 enp0s9" ]; esito $? "schede: $(cat "$OUT/nomi.txt")"
grep -q '^labnet:.*:enp0s8:' "$OUT/clone-prima.txt"; esito $? "labnet attivo su enp0s8 (la scheda di gestione)"
grep -E '^[^:]+:[^:]+:enp0s9:' "$OUT/clone-prima.txt" | cut -d: -f1 > "$OUT/profilo-enp0s9.txt"
[ -s "$OUT/profilo-enp0s9.txt" ]; esito $? "profilo creato da NetworkManager su enp0s9: «$(cat "$OUT/profilo-enp0s9.txt")»"
vm 'journalctl -b -o short-monotonic -u NetworkManager --no-pager' > "$OUT/nm-avvio1.txt" 2>&1

# Proxy per dnf (differenza dichiarata)
"$Q" ssh "$P" 'cat > /tmp/ca.crt' < /root/.ccr/ca-bundle.crt
# shellcheck disable=SC2016  # $contentdir è dei file .repo, non della shell
root 'cp /tmp/ca.crt /etc/pki/ca-trust/source/anchors/proxy-container.crt && update-ca-trust &&
      grep -q "^proxy=" /etc/dnf/dnf.conf || echo "proxy=http://10.0.2.2:'"${HTTPS_PROXY##*:}"'" >> /etc/dnf/dnf.conf;
      sed -i -e "s/^mirrorlist=/#mirrorlist=/" -e "s|^#baseurl=http://dl.rockylinux.org/\$contentdir|baseurl=https://dl.rockylinux.org/pub/rocky|" /etc/yum.repos.d/rocky*.repo' > "$OUT/proxy.txt" 2>&1
esito $? "dnf passa dal proxy del container"

# 2. Il riquadro della Rocky, comando per comando, come remoto con sudo
root 'hostnamectl hostname net-rocky'; esito $? "sudo hostnamectl hostname net-rocky"
root 'rpm -qa --qf "%{NAME}-%{VERSION}-%{RELEASE}\n" | LC_ALL=C sort' > "$OUT/rpm-prima.txt"
root 'dnf install -y tcpdump traceroute bind-utils nmap-ncat nftables' > "$OUT/dnf.txt" 2>&1
esito $? "sudo dnf install -y tcpdump traceroute bind-utils nmap-ncat nftables"
root 'rpm -qa --qf "%{NAME}-%{VERSION}-%{RELEASE}\n" | LC_ALL=C sort' > "$OUT/rpm-dopo.txt"
LC_ALL=C comm -13 "$OUT/rpm-prima.txt" "$OUT/rpm-dopo.txt" > "$OUT/rpm-nuovi.txt"
LC_ALL=C comm -23 "$OUT/rpm-prima.txt" "$OUT/rpm-dopo.txt" > "$OUT/rpm-tolti.txt"
sed -n '/^Installing:/,/^Transaction Summary/p;/^Upgrading:/,/^Transaction Summary/p' "$OUT/dnf.txt" > "$OUT/dnf-transazione.txt"
root 'command -v tcpdump traceroute dig ncat nft' > "$OUT/comandi.txt" 2>&1
[ "$(wc -l < "$OUT/comandi.txt")" -eq 5 ]; esito $? "tcpdump, traceroute, dig, ncat, nft presenti"
root 'nmcli connection delete labnet' > "$OUT/delete-labnet.txt" 2>&1; esito $? "sudo nmcli connection delete labnet: $(head -1 "$OUT/delete-labnet.txt")"
sleep 3
vm 'nmcli -t -f NAME,DEVICE,TYPE connection show' > "$OUT/profili-dopo-delete.txt" 2>&1
root 'nmcli connection add type ethernet ifname enp0s8 con-name gestione ipv4.method manual ipv4.addresses 192.168.56.20/24 connection.autoconnect-priority 10' > "$OUT/add-gestione.txt" 2>&1
esito $? "sudo nmcli connection add … gestione"
root 'nmcli connection up gestione' > "$OUT/up-gestione.txt" 2>&1; esito $? "sudo nmcli connection up gestione"
vm 'ip -br addr show enp0s8' > "$OUT/enp0s8.txt"
grep -q '192.168.56.20/24' "$OUT/enp0s8.txt"; esito $? "enp0s8: $(cat "$OUT/enp0s8.txt")"
vm 'nmcli -t -f NAME,DEVICE,TYPE,AUTOCONNECT-PRIORITY connection show; echo ---; ip route; echo ---; systemctl is-system-running; echo ---; nmcli -f GENERAL.STATE,IP4.ADDRESS device show enp0s9' > "$OUT/clone-dopo.txt" 2>&1

# 3. Dal «Mac»: la Rocky risponde sulla rete di gestione
ping -c 2 -W 2 192.168.56.20 > "$OUT/ping-gestione.txt" 2>&1; esito $? "dal ponte di gestione ping 192.168.56.20"
ssh -i "$R/id_t6" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes remoto@192.168.56.20 hostname > "$OUT/ssh-gestione.txt" 2>&1
grep -qx net-rocky "$OUT/ssh-gestione.txt"; esito $? "ssh remoto@192.168.56.20 risponde net-rocky"
grep -q '^Upgrading:' "$OUT/dnf.txt" && echo "nota: dnf aggiorna anche: $(sed -n '/^Upgrading:/,/^[A-Z]/p' "$OUT/dnf.txt" | awk 'NF>3 && $1!="Upgrading:"{print $1}' | paste -sd' ')"
echo "ok=$ok fail=$ko   (uscite in $OUT; la VM resta accesa)"
[ "$ko" -eq 0 ]
