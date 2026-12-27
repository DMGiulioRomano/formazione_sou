#!/usr/bin/env bash
set -euo pipefail

# Guasto della lezione 02. È la soluzione: non leggerlo prima di aver
# trovato il guasto.
#
# Il profilo di rete del server rifatto da un modello di un'altra
# filiale: l'indirizzo è giusto, il prefisso no (/25 invece di /24).
# Per il server la sua rete va da .0 a .127: risponde a 192.168.10.10 e
# non a 192.168.10.150, perché per tornare a .150 non ha nessuna rotta.
# Si ripara rimettendo /24 nel profilo lan di NetworkManager e
# riattivandolo.
#
# A differenza della lezione 01 il guasto sta dentro una VM: lo script
# entra nel server dalla rete di gestione e usa sudo, che chiede la
# password dell'utente.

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
  echo "Il banco deve essere acceso: QUALI=\"$CLIENT $SERVER\" make rete-avvia, poi rilancia." >&2
  exit 1
fi

# Il comando che gira nel server. Le virgolette singole lo passano
# intatto: lo legge la shell del server, non quella del Mac.
# Il profilo si cerca dalla scheda, non dal nome: chi ripara può averlo
# rifatto con un altro. 3: il server non è come alla fine della lezione 01.
# Rotte e gateway si azzerano: una riparazione che li usa, lasciata lì,
# nasconderebbe il guasto rifatto per i «Dopo».
# Le $ si espandono nel server, non qui
# shellcheck disable=SC2016
remoto='p="$(nmcli -g GENERAL.CONNECTION device show enp0s9 2> /dev/null)"
[ -n "$p" ] || exit 3
nmcli -g ipv4.addresses connection show "$p" | grep -q "192\.168\.10\.20/" || exit 3
sudo -p "Password di %p per sudo: " true || exit 4
sudo nmcli connection modify "$p" ipv4.addresses 192.168.10.20/25 ipv4.gateway "" ipv4.routes "" || exit 4
sudo nmcli connection up "$p" > /dev/null || exit 4'

# -t: un terminale per la password di sudo; -q: niente «Connection closed»
rc=0
ssh -q -t -o ConnectTimeout=5 "$UTENTE@$GESTIONE_RETE.$SERVER_ID" "$remoto" || rc=$?
case "$rc" in
  0)
    echo "Lezione 02: guasto pronto." ;;
  3)
    echo "Il banco non è come alla fine della lezione 01: rifai il passo 4 della lezione 01, poi rilancia." >&2
    exit 1 ;;
  255)
    echo "SSH non entra dalla rete di gestione: controlla con make rete-stato e con ssh $UTENTE@$GESTIONE_RETE.$SERVER_ID, poi rilancia." >&2
    exit 1 ;;
  *)
    echo "Il guasto non è pronto (codice $rc): se la password era sbagliata, rilancia." >&2
    exit 1 ;;
esac
