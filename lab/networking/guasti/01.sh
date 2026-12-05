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

stato="$(VBoxManage showvminfo "$SERVER" --machinereadable \
         | sed -n 's/^VMState="\(.*\)"$/\1/p')"

# A VM accesa si cambia la scheda al volo; a VM spenta la configurazione
if [[ "$stato" == "running" ]]; then
  VBoxManage controlvm "$SERVER" nic3 intnet "$SRV"
else
  VBoxManage modifyvm "$SERVER" --intnet3 "$SRV"
fi
echo "Lezione 01: guasto pronto."
