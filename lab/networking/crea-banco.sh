#!/usr/bin/env bash
set -euo pipefail

# Crea il banco di networking: la rete host-only di gestione e tre cloni
# collegati, con le schede di rete come nel percorso. Si può rilanciare:
# ciò che esiste già non viene ricreato, e le schede dei cloni spenti
# vengono rimesse com'erano previste.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=SCRIPTDIR/config.sh
source "$SCRIPT_DIR/config.sh"

# Il clone lo fa lab/vm, non questo script
LAB="$SCRIPT_DIR/../vm/lab.sh"

vm_esiste() {
  local vms
  vms="$(VBoxManage list vms)"
  grep -q "^\"$1\" " <<< "$vms"
}

stato_vm() {
  VBoxManage showvminfo "$1" --machinereadable \
    | sed -n 's/^VMState="\(.*\)"$/\1/p'
}

# MAC della scheda $2 della VM numero $1, senza i due punti
mac() {
  printf '%s00%02X%02X' "$MAC_PREFISSO" "$1" "$2"
}

# ─────────────────────────────────────────────────────────────
# 1. Le VM di partenza devono esistere
# ─────────────────────────────────────────────────────────────
mancanti=0
for base in "$CLIENT_BASE" "$SERVER_BASE" "$ROUTER_BASE"; do
  if ! vm_esiste "$base"; then
    echo "Manca la VM di partenza '$base'." >&2
    mancanti=1
  fi
done
if (( mancanti )); then
  echo "Debian si installa con: VM=$ROUTER_BASE make lab-crea" >&2
  exit 1
fi

# ─────────────────────────────────────────────────────────────
# 2. La rete host-only di gestione
# ─────────────────────────────────────────────────────────────
echo "== Rete di gestione =="
reti="$(VBoxManage list hostonlynets)"
if grep -qE "^Name: +$GESTIONE\$" <<< "$reti"; then
  echo "  '$GESTIONE' esiste già"
elif grep -qE "^LowerIP: +${GESTIONE_MAC_IP//./\\.}\$" <<< "$reti"; then
  echo "Un'altra rete host-only usa già $GESTIONE_MAC_IP:" >&2
  echo "  VBoxManage list hostonlynets" >&2
  exit 1
else
  VBoxManage hostonlynet add --name="$GESTIONE" --netmask="$GESTIONE_MASCHERA" \
    --lower-ip="$GESTIONE_MAC_IP" --upper-ip="$GESTIONE_DHCP_FINE" --enable
  echo "  '$GESTIONE' creata: il Mac sarà $GESTIONE_MAC_IP"
fi

# ─────────────────────────────────────────────────────────────
# 3. I cloni e le loro schede
# ─────────────────────────────────────────────────────────────

# Le funzioni qui sotto non si chiamano mai dentro la condizione di un
# if: lì set -e non interviene, e un VBoxManage fallito passerebbe in
# silenzio. Dentro la condizione va solo spento, che non cambia niente.

clona_se_manca() {
  local vm="$1" base="$2"
  echo
  echo "== $vm, clone di $base =="
  if vm_esiste "$vm"; then
    echo "  esiste già"
  else
    VM="$vm" SORGENTE="$base" ISTANTANEA="$ISTANTANEA_BASE" "$LAB" clona
  fi
}

# Le schede si cambiano solo a VM spenta
spento() {
  local stato
  stato="$(stato_vm "$1")"
  if [[ "$stato" == "poweroff" || "$stato" == "aborted" ]]; then
    return 0
  fi
  echo "  '$1' è '$stato': la salto. Spegnila e rilancia." >&2
  return 1
}

# RAM, lettore DVD e schede 1 e 2, uguali per tutti i cloni
schede_comuni() {
  local vm="$1" ram="$2" porta="$3" id="$4"
  local inoltri regola

  VBoxManage modifyvm "$vm" --memory "$ram" --cpus 1

  # Il lettore DVD resta, vuoto: con una ISO dentro la VM partirebbe
  # dall'installer, che viene prima del disco nell'ordine di avvio
  VBoxManage storageattach "$vm" --storagectl "$CTL" --port "$PORTA_DVD" \
    --device 0 --type dvddrive --medium emptydrive

  # Scheda 1, NAT: le regole di inoltro ereditate dalla VM di partenza
  # userebbero le sue porte sul Mac. Si tolgono e si mette quella del clone.
  inoltri="$(VBoxManage showvminfo "$vm" --machinereadable \
             | sed -n 's/^Forwarding([0-9]*)="\([^,]*\),.*$/\1/p')"
  while IFS= read -r regola; do
    [[ -n "$regola" ]] || continue
    VBoxManage modifyvm "$vm" --natpf1 delete "$regola" < /dev/null
  done <<< "$inoltri"
  VBoxManage modifyvm "$vm" --nic1 nat --cable-connected1 on \
    --mac-address1 "$(mac "$id" 1)" \
    --natpf1 "ssh,tcp,127.0.0.1,$porta,,22"

  # Scheda 2: la rete di gestione
  VBoxManage modifyvm "$vm" --nic2 hostonlynet --host-only-net2 "$GESTIONE" \
    --cable-connected2 on --mac-address2 "$(mac "$id" 2)"
}

# Scheda 3 su una rete interna; scheda 4 su un'altra, oppure assente
reti_interne() {
  local vm="$1" id="$2" rete3="$3" rete4="${4:-}"

  VBoxManage modifyvm "$vm" --nic3 intnet --intnet3 "$rete3" \
    --cable-connected3 on --mac-address3 "$(mac "$id" 3)"
  if [[ -n "$rete4" ]]; then
    VBoxManage modifyvm "$vm" --nic4 intnet --intnet4 "$rete4" \
      --cable-connected4 on --mac-address4 "$(mac "$id" 4)"
  else
    VBoxManage modifyvm "$vm" --nic4 none
  fi
}

saltate=0

# Il router sta su lan e srv
clona_se_manca "$ROUTER" "$ROUTER_BASE"
if spento "$ROUTER"; then
  schede_comuni "$ROUTER" "$ROUTER_RAM" "$ROUTER_PORTA" "$ROUTER_ID"
  reti_interne "$ROUTER" "$ROUTER_ID" "$LAN" "$SRV"
else
  saltate=1
fi

# Il client sta su lan
clona_se_manca "$CLIENT" "$CLIENT_BASE"
if spento "$CLIENT"; then
  schede_comuni "$CLIENT" "$CLIENT_RAM" "$CLIENT_PORTA" "$CLIENT_ID"
  reti_interne "$CLIENT" "$CLIENT_ID" "$LAN"
else
  saltate=1
fi

# Il server parte su lan: le lezioni 01 e 02 non hanno router.
# Dalla 03 la sua scheda 3 passa su srv.
clona_se_manca "$SERVER" "$SERVER_BASE"
if spento "$SERVER"; then
  schede_comuni "$SERVER" "$SERVER_RAM" "$SERVER_PORTA" "$SERVER_ID"
  reti_interne "$SERVER" "$SERVER_ID" "$LAN"
else
  saltate=1
fi

# ─────────────────────────────────────────────────────────────
# 4. Cosa fare adesso
# ─────────────────────────────────────────────────────────────
echo
echo "== Il banco =="
printf '  %-12s %-10s %-25s %s\n' "VM" "RAM (MB)" "SSH per la preparazione" "gestione"
printf '  %-12s %-10s %-25s %s\n' \
  "$ROUTER" "$ROUTER_RAM" "127.0.0.1:$ROUTER_PORTA" "$GESTIONE_RETE.$ROUTER_ID" \
  "$CLIENT" "$CLIENT_RAM" "127.0.0.1:$CLIENT_PORTA" "$GESTIONE_RETE.$CLIENT_ID" \
  "$SERVER" "$SERVER_RAM" "127.0.0.1:$SERVER_PORTA" "$GESTIONE_RETE.$SERVER_ID"
echo
if (( saltate )); then
  echo "Alcuni cloni erano accesi e non sono stati toccati: spegnili e rilancia." >&2
  exit 1
fi
echo "Prossimo passo: make rete-avvia, poi la preparazione dentro ogni clone"
echo "(studio/lezioni/networking/00-percorso.md, «Preparare le macchine»)."
