#!/usr/bin/env bash
set -euo pipefail

# Guasto della lezione 03. È la soluzione: non leggerlo prima di aver
# trovato il guasto.
#
# Il profilo del server ritrova una rotta statica di quando la lan
# arrivava ai server da un altro router, 192.168.20.254, che non c'è
# più: 192.168.10.0/24 via 192.168.20.254. Il gateway predefinito resta
# giusto, ma per tornare alla lan vince la rotta più precisa (prefisso
# più lungo). Le risposte ai client della lan aspettano l'ARP di .254,
# che nessuno dà, e vanno perse; il router, che parla al server dalla
# sua stessa rete, ha risposta. Si ripara togliendo la rotta dal
# profilo di NetworkManager (nmcli connection modify <profilo>
# -ipv4.routes ...) e riattivandolo.
#
# Come nella lezione 02, lo script entra nel server dalla rete di
# gestione e usa sudo, che chiede la password dell'utente.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=SCRIPTDIR/../config.sh
source "$SCRIPT_DIR/config.sh"

# I messaggi parlano del banco, non della modifica: il dettaglio sarebbe
# un indizio
nomi="$(VBoxManage list vms | cut -d'"' -f2)"
if ! grep -Fqx -- "$SERVER" <<< "$nomi"; then
  echo "Il banco non c'è ancora: prima make rete-crea, poi make rete-ripristina." >&2
  exit 1
fi
stato="$(VBoxManage showvminfo "$SERVER" --machinereadable \
         | sed -n 's/^VMState="\(.*\)"$/\1/p')"
if [[ "$stato" != "running" ]]; then
  echo "Il banco deve essere acceso: make rete-avvia, poi rilancia." >&2
  exit 1
fi

# Il comando che gira nel server. Le virgolette singole lo passano
# intatto: lo legge la shell del server, non quella del Mac.
# Il profilo si cerca dalla scheda, non dal nome: nella lezione lo
# rinomini tu. 3: il server non è come alla fine del passo 5.
# Se la rotta c'è già (guasto rifatto per i «Dopo») non si aggiunge due
# volte, ma il profilo si riattiva lo stesso.
# Le $ si espandono nel server, non qui
# shellcheck disable=SC2016
remoto='p="$(nmcli -g GENERAL.CONNECTION device show enp0s9 2> /dev/null)"
[ -n "$p" ] || exit 3
[ "$(nmcli -g ipv4.addresses connection show "$p")" = 192.168.20.20/24 ] || exit 3
[ "$(nmcli -g ipv4.gateway connection show "$p")" = 192.168.20.1 ] || exit 3
r="192.168.10.0/24 192.168.20.254"
if nmcli -g ipv4.routes connection show "$p" | grep -q "192.168.10.0/24 192.168.20.254"; then r=""; fi
sudo -p "Password di %p per sudo: " true || exit 4
if [ -n "$r" ]; then sudo nmcli connection modify "$p" +ipv4.routes "$r" || exit 4; fi
sudo nmcli connection up "$p" > /dev/null || exit 4'

# -t: un terminale per la password di sudo; -q: niente «Connection closed»
rc=0
ssh -q -t -o ConnectTimeout=5 "$UTENTE@$GESTIONE_RETE.$SERVER_ID" "$remoto" || rc=$?
case "$rc" in
  0)
    echo "Lezione 03: guasto pronto." ;;
  3)
    echo "Il server non è come alla fine del passo 5 della lezione 03: rifai i passi 2 e 5, poi rilancia." >&2
    exit 1 ;;
  255)
    echo "SSH non entra dalla rete di gestione: controlla con make rete-stato e con ssh $UTENTE@$GESTIONE_RETE.$SERVER_ID, poi rilancia." >&2
    exit 1 ;;
  *)
    echo "Il guasto non è pronto (codice $rc): se la password era sbagliata, rilancia." >&2
    exit 1 ;;
esac
