#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=SCRIPTDIR/config.sh
source "$SCRIPT_DIR/config.sh"

# ─────────────────────────────────────────────────────────────
# Stato rapido della VM del lab (una riga)
# ─────────────────────────────────────────────────────────────

cmd_stato() {
  local state
  if state="$(VBoxManage showvminfo "$VM" --machinereadable 2>/dev/null \
              | grep '^VMState=')"; then
    printf '%s\n' "$state"
  else
    echo "VM '$VM' non registrata"
  fi
}

# ─────────────────────────────────────────────────────────────
# Avvio della VM scelta con VM=<nome>
# ─────────────────────────────────────────────────────────────
cmd_avvia() {
  local state
  if ! state="$(VBoxManage showvminfo "$VM" --machinereadable 2>/dev/null \
                | grep '^VMState=' | cut -d'"' -f2)"; then
    echo "VM '$VM' non registrata. Quelle disponibili:" >&2
    VBoxManage list vms | cut -d'"' -f2 | sed 's/^/  /' >&2
    return 1
  fi

  if [[ "$state" == "running" ]]; then
    echo "VM '$VM' già accesa"
    return 0
  fi

  VBoxManage startvm "$VM" --type "$VMSTART"
}

# ─────────────────────────────────────────────────────────────
# Verifica completa: file .vdi, stato VM, attach al controller
# ─────────────────────────────────────────────────────────────
cmd_verifica() {
  echo "== File .vdi =="
  if compgen -G "$DISCHI_DIR/${DISCO_PREFIX}*.vdi" > /dev/null; then
    ls -lh "$DISCHI_DIR"/"${DISCO_PREFIX}"*.vdi
  else
    echo "  (nessuno in $DISCHI_DIR)"
  fi

  echo
  echo "== Stato VM =="
  if VBoxManage showvminfo "$VM" --machinereadable 2>/dev/null \
       | grep -q '^VMState='; then
    VBoxManage showvminfo "$VM" --machinereadable | grep '^VMState='
  else
    echo "  VM '$VM' non registrata"
  fi

  echo
  echo "== Attach $CTL =="
  if VBoxManage showvminfo "$VM" 2>/dev/null \
       | grep -qE "^$CTL \\([0-9]+, [0-9]+\\):"; then
    VBoxManage showvminfo "$VM" \
      | grep -E "^$CTL \\([0-9]+, [0-9]+\\):"
  else
    echo "  (nessun disco attaccato)"
  fi
}
# ─────────────────────────────────────────────────────────────
# Elenco di tutte le VM registrate, con il loro stato
# ─────────────────────────────────────────────────────────────
cmd_vms() {
  local v state
  printf "%-28s %s\n" "NOME" "STATO"
  printf "%-28s %s\n" "────────────────────────────" "─────"

  # Se non ci sono VM, evita che il while non entri e sembri "bloccato"
  local vms
  vms="$(VBoxManage list vms)"
  if [[ -z "$vms" ]]; then
    echo "(nessuna VM registrata)"
    return 0
  fi

  while IFS= read -r v; do
    state="$(VBoxManage showvminfo "$v" --machinereadable \
             | grep '^VMState=' | cut -d'"' -f2)"
    printf "%-28s %s\n" "$v" "$state"
  done < <(printf '%s\n' "$vms" | cut -d'"' -f2)
}

# ─────────────────────────────────────────────────────────────
# Solo le VM accese in questo momento
# ─────────────────────────────────────────────────────────────
cmd_running() {
  local running
  running="$(VBoxManage list runningvms | cut -d'"' -f2)"

  if [[ -z "$running" ]]; then
    echo "(nessuna VM accesa)"
  else
    printf '%s\n' "$running"
  fi
}

# ─────────────────────────────────────────────────────────────
# Clone collegato (linked clone) di SORGENTE, chiamato VM.
# Nasce dall'istantanea ISTANTANEA, che si crea se manca: il clone
# registra solo le differenze da lì, quindi occupa poco disco.
# ─────────────────────────────────────────────────────────────
cmd_clona() {
  local info vms snaps state

  if [[ -z "$SORGENTE" ]]; then
    echo "Manca SORGENTE, la VM da clonare: SORGENTE=<nome> make lab-clona" >&2
    return 1
  fi
  if [[ "$VM_INDICATA" != "si" ]]; then
    echo "Manca VM, il nome del clone: VM=<nome> SORGENTE=<vm> make lab-clona" >&2
    return 1
  fi
  if ! info="$(VBoxManage showvminfo "$SORGENTE" --machinereadable 2>/dev/null)"; then
    echo "VM sorgente '$SORGENTE' non registrata." >&2
    return 1
  fi

  # I nomi si confrontano alla lettera: un punto non vale «un carattere qualsiasi»
  vms="$(VBoxManage list vms | cut -d'"' -f2)"
  if grep -Fqx -- "$VM" <<< "$vms"; then
    echo "Esiste già una VM '$VM', salto."
    return 0
  fi

  # Senza istantanee "snapshot list" esce con un errore: non è un guasto.
  # L'uscita si legge da una variabile e non da una pipe, così un grep
  # che si ferma alla prima riga non fa fallire VBoxManage con pipefail.
  snaps="$(VBoxManage snapshot "$SORGENTE" list --machinereadable 2>/dev/null \
           | sed -n 's/^SnapshotName\(-[0-9]*\)*="\(.*\)"$/\2/p' || true)"
  if ! grep -Fqx -- "$ISTANTANEA" <<< "$snaps"; then
    # A VM accesa l'istantanea salverebbe anche la RAM
    state="$(sed -n 's/^VMState="\(.*\)"$/\1/p' <<< "$info")"
    if [[ "$state" != "poweroff" && "$state" != "aborted" ]]; then
      echo "'$SORGENTE' è '$state': spegnila prima dell'istantanea." >&2
      return 1
    fi
    VBoxManage snapshot "$SORGENTE" take "$ISTANTANEA" \
      --description "Punto di partenza dei cloni collegati"
  fi

  VBoxManage clonevm "$SORGENTE" --snapshot="$ISTANTANEA" --options=link \
    --name="$VM" --register
}

# ─────────────────────────────────────────────────────────────
# Usage
# ─────────────────────────────────────────────────────────────
usage() {
  cat <<EOF
Uso: $(basename "$0") <comando>

Comandi:
  crea       Crea la VM del lab       (crea-lab.sh)
  distruggi  Distrugge la VM del lab  (distruggi-lab.sh)
  dischi     Crea e attacca i dischi alla VM (aggiungi-dischi.sh)
  clona      Clone collegato di SORGENTE, chiamato VM, dall'istantanea ISTANTANEA
  avvia      Avvia la VM (VM=<nome>, VMSTART=gui|headless|separate)
  stato      Stato rapido della VM (una riga)
  verifica   Verifica completa: file .vdi, stato VM, attach SATA
  vms        Elenca tutte le VM registrate con il loro stato
  running    Elenca solo le VM accese
EOF
}

# ─────────────────────────────────────────────────────────────
# Dispatch
# ─────────────────────────────────────────────────────────────
case "${1:-}" in
  crea)      exec "$SCRIPT_DIR/crea-lab.sh" ;;
  distruggi) exec "$SCRIPT_DIR/distruggi-lab.sh" ;;
  dischi)    exec "$SCRIPT_DIR/aggiungi-dischi.sh" ;;
  clona)     cmd_clona ;;
  avvia)     cmd_avvia ;;
  stato)     cmd_stato ;;
  verifica)  cmd_verifica ;;
  vms)       cmd_vms ;;
  running)   cmd_running ;;
  ""|help|-h|--help) usage ;;
  *)
    echo "Comando sconosciuto: $1" >&2
    usage >&2
    exit 1
    ;;
esac
