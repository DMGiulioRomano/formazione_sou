#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=SCRIPTDIR/config.sh
source "$SCRIPT_DIR/config.sh"

# ─────────────────────────────────────────────────────────────
# Funzioni comuni
# ─────────────────────────────────────────────────────────────

# I nomi si confrontano alla lettera (grep -F -x): un punto nel nome non
# deve valere «un carattere qualsiasi».
vm_esiste() {
  local nomi
  nomi="$(VBoxManage list vms | cut -d'"' -f2)"
  grep -Fqx -- "$1" <<< "$nomi"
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
  local nomi
  # Senza istantanee "snapshot list" esce con un errore: vuol dire "no"
  nomi="$(VBoxManage snapshot "$1" list --machinereadable 2>/dev/null \
          | sed -n 's/^SnapshotName\(-[0-9]*\)*="\(.*\)"$/\2/p' || true)"
  grep -Fqx -- "$2" <<< "$nomi"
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

# Lo stato salvato ("Salva lo stato" quando si chiude la finestra) non
# è uno spegnimento: la VM ripartirebbe con la RAM di quel momento, e
# un'istantanea lo conserverebbe.
salvata() {
  [[ "$1" == "saved" || "$1" == "aborted-saved" ]]
}

avviso_salvata() {
  echo "'$1' ha lo stato salvato: ripartirebbe da lì, non da un avvio pulito." >&2
  echo "  Per spegnerla davvero: VBoxManage discardstate $1" >&2
}

# Tutte le VM scelte devono essere spente. Con l'argomento "salvate"
# va bene anche lo stato salvato: il ripristino di un'istantanea lo
# butta via.
tutte_spente() {
  local ammesse="${1:-}" v stato ok=0
  for v in "${scelte[@]}"; do
    stato="$(stato_vm "$v")"
    if [[ "$stato" == "poweroff" || "$stato" == "aborted" ]]; then
      continue
    elif salvata "$stato"; then
      [[ "$ammesse" == "salvate" ]] && continue
      avviso_salvata "$v"
    else
      echo "'$v' è '$stato': prima make rete-spegni, poi controlla con make rete-stato" >&2
    fi
    ok=1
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
  local v accese da_accendere=() rc=0
  scegli
  for v in "${scelte[@]}"; do
    case "$(stato_vm "$v")" in
      running) ;;
      paused)
        # Già contata fra le accese: basta riprenderla
        VBoxManage controlvm "$v" resume
        echo "$v: era in pausa, ripresa" ;;
      saved|aborted-saved)
        # Ripartirebbe dalla RAM salvata, non da un avvio pulito
        avviso_salvata "$v"
        rc=1 ;;
      *) da_accendere+=("$v") ;;
    esac
  done
  if (( ${#da_accendere[@]} == 0 )); then
    (( rc == 0 )) && echo "Già accese: ${scelte[*]}"
    return "$rc"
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
  return "$rc"
}

# ─────────────────────────────────────────────────────────────
# Spegnimento ordinato: il pulsante ACPI, come in lab/vm
# ─────────────────────────────────────────────────────────────
cmd_spegni() {
  local v stato rc=0
  scegli
  for v in "${scelte[@]}"; do
    stato="$(stato_vm "$v")"
    case "$stato" in
      running)
        VBoxManage controlvm "$v" acpipowerbutton
        echo "$v: spegnimento chiesto" ;;
      paused)
        # In pausa il sistema della VM non vede il pulsante: prima riprenderla
        VBoxManage controlvm "$v" resume
        VBoxManage controlvm "$v" acpipowerbutton
        echo "$v: era in pausa, ripresa e spegnimento chiesto" ;;
      poweroff|aborted) ;;
      saved|aborted-saved)
        avviso_salvata "$v"
        rc=1 ;;
      gurumeditation)
        echo "'$v' è bloccata (gurumeditation): spegnila con VBoxManage controlvm $v poweroff" >&2
        rc=1 ;;
      *)
        echo "'$v' è '$stato': riprova fra qualche secondo, poi controlla con make rete-stato" >&2
        rc=1 ;;
    esac
  done
  return "$rc"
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
  # Solo le VM del banco: un nome sbagliato non deve toccare altre VM
  if [[ " ${BANCO[*]} " != *" $NODO "* ]]; then
    echo "'$NODO' non è una VM del banco: ${BANCO[*]}" >&2
    return 1
  fi
  if ! vm_esiste "$NODO"; then
    echo "VM '$NODO' non registrata: prima make rete-crea" >&2
    return 1
  fi
  # A VM accesa si stacca il cavo; a VM spenta si cambia la configurazione
  local stato
  stato="$(stato_vm "$NODO")"
  if [[ "$stato" == "running" || "$stato" == "paused" ]]; then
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
# Se c'è già, dice su quali VM e come toglierla (per esempio dopo un
# tentativo fallito a metà).
nome_libero() {
  local v con=""
  for v in "${scelte[@]}"; do
    istantanea_esiste "$v" "$1" && con="$con $v"
  done
  [[ -z "$con" ]] && return 0
  echo "Un'istantanea '$1' c'è già su:$con." >&2
  echo "Se è di un tentativo fallito, toglila e rilancia:" >&2
  for v in $con; do
    echo "  VBoxManage snapshot $v delete $1" >&2
  done
  return 1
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
    echo "Uso: NOME=<nome> make rete-istantanea   (per esempio NOME=inizio-01)" >&2
    return 1
  fi
  local v ok=0
  scegli
  for v in "${scelte[@]}"; do
    if salvata "$(stato_vm "$v")"; then
      avviso_salvata "$v"
      ok=1
    fi
  done
  (( ok == 0 )) || return 1
  fai_istantanea "$NOME"
}

cmd_ripristina() {
  local nome="${NOME:-$ISTANTANEA_PRONTO}" v
  scegli
  tutte_spente salvate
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
  local v con=() senza=()
  QUALI=""
  scegli
  tutte_spente
  # Prima il controllo, poi i cavi: un rifiuto non deve lasciare mezze modifiche
  for v in "${scelte[@]}"; do
    if istantanea_esiste "$v" "$ISTANTANEA_PRONTO"; then
      con+=("$v")
    else
      senza+=("$v")
    fi
  done
  if (( ${#con[@]} )); then
    if (( ${#senza[@]} )); then
      # Un'istantanea fallita a metà, per esempio con il disco pieno
      echo "La preparazione si è fermata a metà: '$ISTANTANEA_PRONTO' c'è su ${con[*]}, manca su ${senza[*]}." >&2
      echo "Togli l'istantanea dove c'è, poi rilancia make rete-pronto:" >&2
    else
      echo "La preparazione è già chiusa. Per rifarla, togli l'istantanea da ogni VM:" >&2
    fi
    for v in "${con[@]}"; do
      echo "  VBoxManage snapshot $v delete $ISTANTANEA_PRONTO" >&2
    done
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
# controlvm poweroff torna quando la VM è spenta, ma il processo della VM
# chiude la sessione un po' dopo, e fino ad allora unregistervm la rifiuta.
# showvminfo stampa SessionName finché la sessione è aperta.
attendi_sblocco() {
  local secondi=0 info
  while (( secondi < 10 )); do
    info="$(VBoxManage showvminfo "$1" --machinereadable)"
    grep -q '^SessionName=' <<< "$info" || return 0
    sleep 1
    secondi=$(( secondi + 1 ))
  done
  echo "'$1' è ancora in uso dopo 10 secondi: rilancia make rete-distruggi" >&2
  return 1
}

cmd_distruggi() {
  local v ans
  # Senza QUALI tutto il banco, anche se un clone manca già; con QUALI
  # solo le VM indicate, che devono esistere
  if [[ -n "$QUALI" ]]; then
    scegli
    for v in "${scelte[@]}"; do
      if [[ " ${BANCO[*]} " != *" $v "* ]]; then
        echo "'$v' non è una VM del banco: ${BANCO[*]}" >&2
        return 1
      fi
    done
  else
    scelte=("${BANCO[@]}")
  fi
  read -r -p "Cancellare ${scelte[*]} e i loro dischi? [y/N] " ans
  [[ "$ans" == "y" || "$ans" == "Y" ]] || { echo "Annullato."; return 0; }
  for v in "${scelte[@]}"; do
    if vm_esiste "$v"; then
      VBoxManage controlvm "$v" poweroff 2>/dev/null || true
      attendi_sblocco "$v"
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
  ripristina  Torna all'istantanea NOME (predefinita '$ISTANTANEA_PRONTO'), a VM spente (QUALI come sopra)
  guasto      Prepara il guasto della lezione LEZIONE=<NN>
  distruggi   Cancella i cloni del banco (QUALI come sopra)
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
