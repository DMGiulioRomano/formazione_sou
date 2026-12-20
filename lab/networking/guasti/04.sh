#!/usr/bin/env bash
set -euo pipefail

# Guasto della lezione 04. È la soluzione: non leggerlo prima di aver
# trovato il guasto.
#
# Le regole del router rifatte dalla documentazione della filiale,
# scritta quando c'era solo la rete dei PC: la regola di masquerade
# vale solo per 192.168.10.0/24 (ip saddr 192.168.10.0/24 oifname
# "enp0s3" masquerade). I PC escono su internet; il server, da
# 192.168.20.0/24, esce con il suo indirizzo privato e le risposte non
# tornano. In conntrack la sua voce ha la risposta indirizzata a
# 192.168.20.20, non a 10.0.2.15. Si ripara togliendo la condizione
# dalla riga di /etc/nftables.conf e ricaricando il servizio nftables.
#
# Come nelle lezioni 02 e 03, lo script entra in una VM dalla rete di
# gestione e usa sudo, che chiede la password dell'utente. Qui la VM è
# il router.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=SCRIPTDIR/../config.sh
source "$SCRIPT_DIR/config.sh"

# I messaggi parlano del banco, non della modifica: il dettaglio sarebbe
# un indizio
nomi="$(VBoxManage list vms | cut -d'"' -f2)"
if ! grep -Fqx -- "$ROUTER" <<< "$nomi"; then
  echo "Il banco non c'è ancora: prima make rete-crea, poi make rete-ripristina." >&2
  exit 1
fi
stato="$(VBoxManage showvminfo "$ROUTER" --machinereadable \
         | sed -n 's/^VMState="\(.*\)"$/\1/p')"
if [[ "$stato" != "running" ]]; then
  echo "Il banco deve essere acceso: make rete-avvia, poi rilancia." >&2
  exit 1
fi

# Il comando che gira nel router. Le virgolette singole lo passano
# intatto: lo legge la shell del router, non quella del Mac.
# 3: il router non è come alla fine del passo 5 (servizio nftables
# acceso all'avvio, la regola nel file così come la scrive il passo).
# Se la regola è già quella del guasto (guasto rifatto per i «Dopo»)
# il file non cambia, ma il servizio si ricarica lo stesso.
# conntrack -F: le traduzioni già fatte resterebbero valide per le
# connessioni in corso; si svuota la tabella, così vale subito la regola
# nuova. Su Debian conntrack sta in /usr/sbin: lo trova sudo.
# Le $ e le \ restano per la shell del router, non per questa
# shellcheck disable=SC2016
remoto='f=/etc/nftables.conf
giusta="oifname \"enp0s3\" masquerade"
guasta="ip saddr 192.168.10.0/24 oifname \"enp0s3\" masquerade"
[ -r "$f" ] || exit 3
systemctl is-enabled --quiet nftables || exit 3
n_giusta="$(grep -c "^[[:space:]]*$giusta\$" "$f" || true)"
n_guasta="$(grep -c "^[[:space:]]*$guasta\$" "$f" || true)"
[ "$((n_giusta + n_guasta))" -eq 1 ] || exit 3
sudo -p "Password di %p per sudo: " true || exit 4
if [ "$n_giusta" -eq 1 ]; then
  sudo sed -i "s|^\([[:space:]]*\)$giusta\$|\1$guasta|" "$f" || exit 4
fi
sudo systemctl restart nftables || exit 4
sudo conntrack -F > /dev/null 2>&1 || true'

# -t: un terminale per la password di sudo; -q: niente «Connection closed»
rc=0
ssh -q -t -o ConnectTimeout=5 "$UTENTE@$GESTIONE_RETE.$ROUTER_ID" "$remoto" || rc=$?
case "$rc" in
  0)
    echo "Lezione 04: guasto pronto." ;;
  3)
    echo "Il router non è come alla fine del passo 5 della lezione 04: rifai il passo 5, poi rilancia." >&2
    exit 1 ;;
  255)
    echo "SSH non entra dalla rete di gestione: controlla con make rete-stato e con ssh $UTENTE@$GESTIONE_RETE.$ROUTER_ID, poi rilancia." >&2
    exit 1 ;;
  *)
    echo "Il guasto non è pronto (codice $rc): se la password era sbagliata, rilancia." >&2
    exit 1 ;;
esac
