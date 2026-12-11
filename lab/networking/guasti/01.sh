#!/usr/bin/env bash
set -euo pipefail

# Guasto della lezione 01. È la soluzione: non leggerlo prima di aver
# trovato il guasto.
#
# Il cablaggio rifatto: la scheda 3 del server va sullo switch di srv
# invece che su quello di lan. Nelle VM tutto sembra a posto: cavo
# collegato, indirizzi giusti. Si ripara rimettendo la scheda su lan.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=SCRIPTDIR/../config.sh
source "$SCRIPT_DIR/config.sh"

# I messaggi parlano del banco, non della VM: il nome sarebbe un indizio
nomi="$(VBoxManage list vms | cut -d'"' -f2)"
if ! grep -Fqx -- "$SERVER" <<< "$nomi"; then
  echo "Il banco non c'è ancora: prima make rete-crea, poi make rete-ripristina." >&2
  exit 1
fi
stato="$(VBoxManage showvminfo "$SERVER" --machinereadable \
         | sed -n 's/^VMState="\(.*\)"$/\1/p')"

# A VM accesa (anche in pausa) si cambia la scheda al volo; a VM spenta
# la configurazione
case "$stato" in
  running|paused) VBoxManage controlvm "$SERVER" nic3 intnet "$SRV" ;;
  poweroff|aborted) VBoxManage modifyvm "$SERVER" --intnet3 "$SRV" ;;
  *)
    echo "Il banco non è pronto: controlla con make rete-stato, spegni o accendi le VM e rilancia." >&2
    exit 1 ;;
esac
echo "Lezione 01: guasto pronto."
