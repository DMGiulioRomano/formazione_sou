#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=SCRIPTDIR/config.sh
source "$SCRIPT_DIR/config.sh"

# ─────────────────────────────────────────────────────────────
# Funzioni comuni
# ─────────────────────────────────────────────────────────────

vm_esiste() {
  local vms
  vms="$(VBoxManage list vms)"
  grep -q "^\"$1\" " <<< "$vms"
}

stato_vm() {
  VBoxManage showvminfo "$1" --machinereadable \
    | sed -n 's/^VMState="\(.*\)"$/\1/p'
}

# Il valore di una chiave nell'uscita di showvminfo --machinereadable
campo() {
  sed -n "s/^$1=\"\(.*\)\"\$/\1/p" <<< "$2"
}

istantanea_esiste() {
  local snaps
  # Senza istantanee "snapshot list" esce con un errore: vuol dire "no"
  snaps="$(VBoxManage snapshot "$1" list --machinereadable 2>/dev/null || true)"
  grep -qE "^SnapshotName(-[0-9]+)*=\"$2\"\$" <<< "$snaps"
}

# Le VM su cui agire: QUALI, oppure tutto il banco. Il risultato va
# nell'array "scelte"; ogni VM deve esistere.
scegli() {
  if [[ -z "$QUALI" ]]; then
    scelte=("${BANCO[@]}")
  elif [[ "$QUALI" =~ [^[:space:]] ]]; then
    read -r -a scelte <<< "$QUALI"
  else
    echo "QUALI ha solo spazi: indica almeno una VM, o lasciala vuota per tutto il banco" >&2
    return 1
  fi
  local v
  for v in "${scelte[@]}"; do
    if ! vm_esiste "$v"; then
      echo "VM '$v' non registrata: prima make rete-crea" >&2
      return 1
    fi
  done
}

# Tutte le VM scelte devono essere spente
tutte_spente() {
  local v stato ok=0
  for v in "${scelte[@]}"; do
    stato="$(stato_vm "$v")"
    if [[ "$stato" == "running" || "$stato" == "paused" ]]; then
      echo "'$v' è '$stato': prima make rete-spegni" >&2
      ok=1
    fi
  done
  return "$ok"
}

# ─────────────────────────────────────────────────────────────
# Stato del banco: stato di ogni VM, schede e istantanea corrente
# ─────────────────────────────────────────────────────────────
cmd_stato() {
  local v info n tipo rete snap
  for v in "${BANCO[@]}"; do
    if ! info="$(VBoxManage showvminfo "$v" --machinereadable 2>/dev/null)"; then
      printf '%-12s non creata\n' "$v"
      continue
    fi
    snap="$(campo CurrentSnapshotName "$info")"
    printf '%-12s %-10s istantanea: %s\n' "$v" "$(campo VMState "$info")" "${snap:-—}"
    # Una riga per scheda: tipo, rete, cavo, MAC
    for n in 1 2 3 4; do
      tipo="$(campo "nic$n" "$info")"
      [[ -n "$tipo" && "$tipo" != "none" ]] || continue
      rete="$(sed -n -E "s/^(intnet|hostonly[a-z-]*)$n=\"(.*)\"\$/\2/p" <<< "$info")"
      printf '    scheda %s  %-15s %-10s cavo %-4s %s\n' "$n" "$tipo" "${rete:--}" \
        "$(campo "cableconnected$n" "$info")" "$(campo "macaddress$n" "$info")"
    done
  done
  echo
  echo "Reti host-only:"
  VBoxManage list hostonlynets | sed 's/^/    /'
}

# ─────────────────────────────────────────────────────────────
# Accensione, senza superare MAX_ACCESE VM accese in tutto
# ─────────────────────────────────────────────────────────────
cmd_avvia() {
  local v accese da_accendere=()
  scegli
  for v in "${scelte[@]}"; do
    [[ "$(stato_vm "$v")" == "running" ]] || da_accendere+=("$v")
  done
  if (( ${#da_accendere[@]} == 0 )); then
    echo "Già accese: ${scelte[*]}"
    return 0
  fi

  accese="$(VBoxManage list runningvms | grep -c '^"' || true)"
  if (( accese + ${#da_accendere[@]} > MAX_ACCESE )); then
    echo "Con queste sarebbero $(( accese + ${#da_accendere[@]} )) VM accese, il limite è $MAX_ACCESE." >&2
    echo "Accese ora:" >&2
    VBoxManage list runningvms | cut -d'"' -f2 | sed 's/^/  /' >&2
    return 1
  fi

  for v in "${da_accendere[@]}"; do
    VBoxManage startvm "$v" --type "$RETE_VMSTART"
  done
  echo "startvm torna prima della fine del boot: SSH risponde qualche secondo dopo."
}

# ─────────────────────────────────────────────────────────────
# Spegnimento ordinato: il pulsante ACPI, come in lab/vm
# ─────────────────────────────────────────────────────────────
cmd_spegni() {
  local v
  scegli
  for v in "${scelte[@]}"; do
    if [[ "$(stato_vm "$v")" == "running" ]]; then
      VBoxManage controlvm "$v" acpipowerbutton
      echo "$v: spegnimento chiesto"
    fi
  done
}

# ─────────────────────────────────────────────────────────────
# Il cavo NAT (scheda 1) di una VM: on per installare pacchetti, off
# perché l'unica strada verso internet passi dal router
# ─────────────────────────────────────────────────────────────
cmd_nat() {
  if [[ -z "$NODO" || ( "$CAVO" != "on" && "$CAVO" != "off" ) ]]; then
    echo "Uso: NODO=<vm> CAVO=on|off make rete-nat" >&2
    return 1
  fi
  if ! vm_esiste "$NODO"; then
    echo "VM '$NODO' non registrata." >&2
    return 1
  fi
  # A VM accesa si stacca il cavo; a VM spenta si cambia la configurazione
  if [[ "$(stato_vm "$NODO")" == "running" ]]; then
    VBoxManage controlvm "$NODO" setlinkstate1 "$CAVO"
  else
    VBoxManage modifyvm "$NODO" --cable-connected1 "$CAVO"
  fi
  echo "$NODO: cavo NAT $CAVO"
}

# ─────────────────────────────────────────────────────────────
# Istantanee: all'inizio di ogni lezione, e per ripartire
# ─────────────────────────────────────────────────────────────

# Nessuna VM scelta deve avere già un'istantanea con questo nome
nome_libero() {
  local v
  for v in "${scelte[@]}"; do
    if istantanea_esiste "$v" "$1"; then
      echo "'$v' ha già un'istantanea '$1'." >&2
      return 1
    fi
  done
}

# Un'istantanea di ogni VM scelta. A VM accesa salva anche la RAM:
# ripristinandola, la VM riparte da dove era.
fai_istantanea() {
  local nome="$1" v
  nome_libero "$nome"
  for v in "${scelte[@]}"; do
    VBoxManage snapshot "$v" take "$nome"
  done
  echo "Istantanea '$nome' su: ${scelte[*]}"
}

cmd_istantanea() {
  if [[ -z "$NOME" ]]; then
    echo "Uso: NOME=<nome> make rete-istantanea   (per esempio NOME=prima-di-01)" >&2
    return 1
  fi
  scegli
  fai_istantanea "$NOME"
}

cmd_ripristina() {
  local nome="${NOME:-$ISTANTANEA_PRONTO}" v
  scegli
  tutte_spente
  for v in "${scelte[@]}"; do
    if ! istantanea_esiste "$v" "$nome"; then
      echo "'$v' non ha un'istantanea '$nome'." >&2
      return 1
    fi
  done
  for v in "${scelte[@]}"; do
    VBoxManage snapshot "$v" restore "$nome"
  done
  echo "Ripristinata '$nome' su: ${scelte[*]}"
}

# Fine della preparazione: cavo NAT staccato a client e server,
# poi l'istantanea da cui partono le lezioni
cmd_pronto() {
  QUALI=""
  scegli
  tutte_spente
  # Prima il controllo, poi i cavi: un rifiuto non deve lasciare mezze modifiche
  if ! nome_libero "$ISTANTANEA_PRONTO"; then
    echo "La preparazione è già chiusa. Per rifarla, togli l'istantanea da ogni VM:" >&2
    echo "  VBoxManage snapshot <vm> delete $ISTANTANEA_PRONTO" >&2
    return 1
  fi
  VBoxManage modifyvm "$CLIENT" --cable-connected1 off
  VBoxManage modifyvm "$SERVER" --cable-connected1 off
  fai_istantanea "$ISTANTANEA_PRONTO"
  echo "Cavo NAT staccato a $CLIENT e $SERVER: si esce solo dal router."
}

# ─────────────────────────────────────────────────────────────
# Il guasto di una lezione: lo prepara guasti/<LEZIONE>.sh, senza dire
# cosa cambia. Quegli script sono le soluzioni: non leggerli prima di
# aver trovato il guasto.
# ─────────────────────────────────────────────────────────────
cmd_guasto() {
  local script="$SCRIPT_DIR/guasti/$LEZIONE.sh"
  if [[ ! "$LEZIONE" =~ ^[0-9][0-9]$ ]]; then
    echo "Uso: LEZIONE=<NN> make rete-guasto   (per esempio LEZIONE=01)" >&2
    return 1
  fi
  if [[ ! -x "$script" ]]; then
    echo "La lezione $LEZIONE non ha un guasto nel kit." >&2
    return 1
  fi
  "$script"
}

# ─────────────────────────────────────────────────────────────
# Distruzione dei cloni. Le VM di partenza, la loro istantanea e la
# rete di gestione restano.
# ─────────────────────────────────────────────────────────────
cmd_distruggi() {
  local v ans
  read -r -p "Cancellare ${BANCO[*]} e i loro dischi? [y/N] " ans
  [[ "$ans" == "y" || "$ans" == "Y" ]] || { echo "Annullato."; return 0; }
  for v in "${BANCO[@]}"; do
    if vm_esiste "$v"; then
      VBoxManage controlvm "$v" poweroff 2>/dev/null || true
      sleep 1
      VBoxManage unregistervm "$v" --delete
      echo "$v eliminata."
    fi
  done
}

# ─────────────────────────────────────────────────────────────
# Usage
# ─────────────────────────────────────────────────────────────
usage() {
  cat <<EOF
Uso: $(basename "$0") <comando>

Comandi:
  crea        Rete di gestione e cloni del banco (crea-banco.sh)
  stato       Stato, schede e istantanea corrente delle VM del banco
  avvia       Accende le VM (QUALI="<vm> ...", tutte se vuoto), senza finestra
  spegni      Spegnimento ordinato (QUALI come sopra)
  nat         Cavo NAT di una VM: NODO=<vm> CAVO=on|off
  pronto      Stacca il NAT a client e server e fa l'istantanea '$ISTANTANEA_PRONTO'
  istantanea  Istantanea NOME=<nome> delle VM (QUALI come sopra)
  ripristina  Torna all'istantanea NOME (predefinita '$ISTANTANEA_PRONTO'), a VM spente
  guasto      Prepara il guasto della lezione LEZIONE=<NN>
  distruggi   Cancella i cloni del banco
EOF
}

# ─────────────────────────────────────────────────────────────
# Dispatch
# ─────────────────────────────────────────────────────────────
case "${1:-}" in
  crea)       exec "$SCRIPT_DIR/crea-banco.sh" ;;
  stato)      cmd_stato ;;
  avvia)      cmd_avvia ;;
  spegni)     cmd_spegni ;;
  nat)        cmd_nat ;;
  pronto)     cmd_pronto ;;
  istantanea) cmd_istantanea ;;
  ripristina) cmd_ripristina ;;
  guasto)     cmd_guasto ;;
  distruggi)  cmd_distruggi ;;
  ""|help|-h|--help) usage ;;
  *)
    echo "Comando sconosciuto: $1" >&2
    usage >&2
    exit 1
    ;;
esac
