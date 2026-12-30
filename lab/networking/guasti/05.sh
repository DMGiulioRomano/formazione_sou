#!/usr/bin/env bash
set -euo pipefail

# Guasto della lezione 05. È la soluzione: non leggerlo prima di aver
# trovato il guasto.
#
# Il server DHCP distribuisce un gateway sbagliato: un collega ha
# riscritto l'opzione router (la 3) copiandola dalla configurazione di
# un'altra sede, 192.168.1.1. Il client prende il suo indirizzo e parla
# con la sua rete, router compreso, ma non esce: la rotta predefinita
# punta a un indirizzo che sulla lan non risponde all'ARP. Si ripara sul
# server, correggendo dhcp-option (o togliendola: dnsmasq mette da solo
# il proprio indirizzo) e riavviando dnsmasq. Non basta: il client tiene
# il gateway ricevuto fino al rinnovo del lease, e va fatto rinnovare
# (networkctl renew, un riavvio, il cavo). Correggere la rotta a mano sul
# client dura fino al rinnovo e lascia guasti tutti gli altri.
#
# Lo script entra nel router dalla rete di gestione e usa sudo, che
# chiede la password dell'utente. Il client non lo tocca: gli stacca e
# riattacca il cavo della lan, e lui da solo chiede di nuovo la
# configurazione.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=SCRIPTDIR/../config.sh
source "$SCRIPT_DIR/config.sh"

# I messaggi parlano del banco, non della modifica: il dettaglio sarebbe
# un indizio
nomi="$(VBoxManage list vms | cut -d'"' -f2)"
for vm in "$ROUTER" "$CLIENT"; do
  if ! grep -Fqx -- "$vm" <<< "$nomi"; then
    echo "Il banco non c'è ancora: prima make rete-crea, poi make rete-ripristina." >&2
    exit 1
  fi
  stato="$(VBoxManage showvminfo "$vm" --machinereadable \
           | sed -n 's/^VMState="\(.*\)"$/\1/p')"
  if [[ "$stato" != "running" ]]; then
    echo "Il banco deve essere acceso: make rete-avvia, poi rilancia." >&2
    exit 1
  fi
done

# Una sola connessione SSH per i due comandi, così la password si chiede
# una volta: la prima resta aperta come «master» sul socket $tmp/s.
# All'uscita, anche dopo Ctrl+C, il cavo torna attaccato e il socket
# sparisce.
tmp="$(mktemp -d /tmp/rete05.XXXXXX)"
staccato=0
connessione=(-q -o ConnectTimeout=5 -o ControlMaster=auto -o "ControlPath=$tmp/s"
  -o ControlPersist=120 "$UTENTE@$GESTIONE_RETE.$ROUTER_ID")
pulisci() {
  if (( staccato )); then
    VBoxManage controlvm "$CLIENT" setlinkstate3 on || true
  fi
  ssh -O exit "${connessione[@]}" > /dev/null 2>&1 || true
  rm -rf "$tmp"
}
trap pulisci EXIT
trap 'exit 130' INT TERM HUP

# Il programma che gira da root nel router; $1 è il MAC del client sulla
# lan. Il router si riconosce dalla scheda, non dal nome.
# 3: il server DHCP non è come alla fine della lezione: spento, o senza
# intervallo sulla lan. 7: il client non usa la prenotazione (nel file dei
# lease il suo MAC deve avere 192.168.10.10): si sta avviando, oppure
# qualcuno gli ha scritto l'indirizzo a mano, e allora il passo 7 da solo
# non basta.
# Chi ha riparato può aver scritto l'opzione in un altro modo giusto, in
# un altro file, più volte, o averla tolta: si toglie ovunque, e quella
# del guasto va subito dopo il primo dhcp-range. Si lavora su una copia
# di tutta la configurazione; dnsmasq --test la controlla prima che i
# file veri cambino. Se il servizio non riparte, tornano quelli di prima.
IFS= read -r -d '' programma << 'FINE' || true
ip -4 -br addr show enp0s9 2> /dev/null | grep -qw "192.168.10.1/24" || exit 3
systemctl is-active --quiet dnsmasq || exit 3
grep -qiE "^[0-9]+ $1 192\.168\.10\.10 " /var/lib/misc/dnsmasq.leases || exit 7
t="$(mktemp -d)" || exit 4
trap 'rm -rf "$t" /etc/.guasto05.*' EXIT
trap 'exit 130' INT TERM HUP
mkdir "$t/prima" "$t/dopo" || exit 4
cp -a /etc/dnsmasq.conf /etc/dnsmasq.d "$t/prima/" || exit 4
cp -a "$t/prima/." "$t/dopo/" || exit 4
messo=0
for f in "$t"/dopo/dnsmasq.d/* "$t/dopo/dnsmasq.conf"; do
  case "$f" in *.dpkg-dist | *.dpkg-old | *.dpkg-new | *~) continue ;; esac
  [ -f "$f" ] || continue
  awk -v messo="$messo" '
    /^[[:space:]]*dhcp-option(-force)?[[:space:]]*=[[:space:]]*((tag|net):[^,]*,[[:space:]]*)*(option:router|3)[[:space:]]*(,|#|$)/ { next }
    { print }
    /^[[:space:]]*dhcp-range[[:space:]]*=.*192\.168\.10\./ && !messo++ { print "dhcp-option=option:router,192.168.1.1" }
  ' "$f" > "$t/nuovo" || exit 4
  cat "$t/nuovo" > "$f" || exit 4
  if grep -q '^dhcp-option=option:router,192\.168\.1\.1$' "$f"; then messo=1; fi
done
[ "$messo" = 1 ] || exit 3
dnsmasq --test -C "$t/dopo/dnsmasq.conf" \
  -7 "$t/dopo/dnsmasq.d,.dpkg-dist,.dpkg-old,.dpkg-new" > /dev/null 2>&1 || exit 3
# metti <prima|dopo>: solo i file diversi, ognuno con un mv, che è
# intero o non è avvenuto
metti() {
  (cd "$t/$1" && find dnsmasq.conf dnsmasq.d -type f) | while IFS= read -r n; do
    vero="$(readlink -f "/etc/$n")" || return 1
    if cmp -s "$t/$1/$n" "$vero"; then continue; fi
    p="$(mktemp /etc/.guasto05.XXXXXX)" && cp -p "$vero" "$p" \
      && cat "$t/$1/$n" > "$p" && mv "$p" "$vero" || return 1
  done
}
metti dopo || exit 4
if ! systemctl restart dnsmasq 2> /dev/null; then
  metti prima
  systemctl restart dnsmasq 2> /dev/null
  exit 4
fi
FINE

# La verifica, dal router e senza root: il client risponde sulla lan, ma
# non a chi gli parla dall'altra rete, perché la risposta prende la rotta
# predefinita.
# shellcheck disable=SC2016
verifica='i=0
while ! ping -c 1 -W 1 192.168.10.10 > /dev/null 2>&1; do
  i=$((i + 1)); [ "$i" -lt 60 ] || exit 5
done
sleep 1
ping -c 1 -W 1 192.168.10.10 > /dev/null 2>&1 || exit 5
! ping -c 2 -W 1 -I 192.168.20.1 192.168.10.10 > /dev/null 2>&1 || exit 6'

mac="$(printf '%s00%02X03' "$MAC_PREFISSO" "$CLIENT_ID" | sed 's/../&:/g; s/:$//')"
# -t: un terminale per la password di sudo; -q: niente «Connection closed»
# sudo scrive nel registro del router il comando che lancia, per intero: il
# programma ci va in base64, o «journalctl» lo mostrerebbe con i commenti
rc=0
ssh -t "${connessione[@]}" \
  "sudo -p 'Password di %p per sudo: ' sh -c 'eval \"\$(echo \"\$2\" | base64 -d)\"' sh $mac $(printf '%s' "$programma" | base64 | tr -d '\n')" || rc=$?
if (( rc == 0 )); then
  staccato=1
  VBoxManage controlvm "$CLIENT" setlinkstate3 off
  sleep 3
  VBoxManage controlvm "$CLIENT" setlinkstate3 on
  staccato=0
  # shellcheck disable=SC2029  # si espande qui: è già il testo per il router
  ssh "${connessione[@]}" "$verifica" || rc=$?
fi
# Con -t il Ctrl+C arriva al router, che chiude il comando: ssh esce con 255
# come quando non entra, ma la connessione c'è
if (( rc == 255 )) && ssh -O check "${connessione[@]}" > /dev/null 2>&1; then
  rc=130
fi
case "$rc" in
  0)
    echo "Lezione 05: guasto pronto." ;;
  130)
    echo "Interrotto: il guasto non è pronto, rilancia." >&2
    exit 130 ;;
  3)
    echo "Il banco non è come alla fine del passo 7 della lezione 05: rifai il passo 7, poi rilancia." >&2
    exit 1 ;;
  5)
    echo "Il guasto non è pronto: $CLIENT non risponde sulla lan. Se si sta avviando aspetta che finisca, poi rilancia." >&2
    exit 1 ;;
  6)
    echo "Il guasto non è pronto: la configurazione di enp0s9 su $CLIENT non è quella della lezione 05. Riscrivi il suo file come al passo 2, rifai il passo 7, poi rilancia." >&2
    exit 1 ;;
  7)
    echo "Il guasto non è pronto: $CLIENT non ha 192.168.10.10 dal DHCP. Se si sta avviando aspetta un minuto e rilancia. Altrimenti riscrivi il file di enp0s9 come al passo 2, rifai il passo 7, poi rilancia." >&2
    exit 1 ;;
  255)
    echo "SSH non entra dalla rete di gestione: controlla con make rete-stato e con ssh $UTENTE@$GESTIONE_RETE.$ROUTER_ID, poi rilancia." >&2
    exit 1 ;;
  *)
    echo "Il guasto non è pronto (codice $rc): se la password era sbagliata, rilancia." >&2
    exit 1 ;;
esac
