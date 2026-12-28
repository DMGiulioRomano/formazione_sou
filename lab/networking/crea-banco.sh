#!/usr/bin/env bash
set -euo pipefail

# Crea il banco di networking: la rete host-only di gestione e quattro
# cloni collegati, con le schede di rete come nel percorso. Si può
# rilanciare: ciò che esiste già non viene ricreato. Le schede dei cloni
# spenti si rimettono come previste solo finché il clone non ha
# istantanee. La prima è ISTANTANEA_PRONTO: da lì in poi il clone è nelle
# lezioni (cavo NAT staccato, server su srv dalla 03) e un rilancio non
# lo tocca, neanche se quell'istantanea è stata tolta e restano le altre.
# Così, su un banco nato con tre VM, un rilancio aggiunge solo CLIENT2.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=SCRIPTDIR/config.sh
source "$SCRIPT_DIR/config.sh"

# Il clone lo fa lab/vm, non questo script
LAB="$SCRIPT_DIR/../vm/lab.sh"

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

ha_istantanee() {
  local nomi
  # Senza istantanee "snapshot list" esce con un errore: vuol dire "no"
  nomi="$(VBoxManage snapshot "$1" list --machinereadable 2>/dev/null \
          | sed -n 's/^SnapshotName\(-[0-9]*\)*="\(.*\)"$/\2/p' || true)"
  [[ -n "$nomi" ]]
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
    if [[ "$base" == "$ROUTER_BASE" ]]; then
      echo "  si installa con: VM=$base make lab-crea" >&2
    else
      case "$base" in
        "$CLIENT_BASE") echo "  si crea con studio/lezioni/laboratorio-installazione-arch.md" >&2 ;;
        "$SERVER_BASE") echo "  si crea con studio/lezioni/laboratorio-installazione-rocky.md" >&2 ;;
      esac
    fi
    mancanti=1
  fi
done
(( mancanti == 0 )) || exit 1

# ─────────────────────────────────────────────────────────────
# 2. La rete host-only di gestione
# ─────────────────────────────────────────────────────────────
echo "== Rete di gestione =="

# Un indirizzo IPv4 come numero, per confrontare reti e maschere
ip_num() {
  local a b c d
  IFS=. read -r a b c d <<< "$1"
  echo $(( (a << 24) | (b << 16) | (c << 8) | d ))
}

# Una riga per rete host-only: nome|maschera|LowerIP|UpperIP
reti="$(VBoxManage list hostonlynets | awk '
  /^Name:/        { sub(/^Name: +/, "");        n = $0 }
  /^NetworkMask:/ { sub(/^NetworkMask: +/, ""); m = $0 }
  /^LowerIP:/     { sub(/^LowerIP: +/, "");     l = $0 }
  /^UpperIP:/     { sub(/^UpperIP: +/, "");     print n "|" m "|" l "|" $0 }')"

mia_maschera="$(ip_num "$GESTIONE_MASCHERA")"
mia_rete=$(( $(ip_num "$GESTIONE_MAC_IP") & mia_maschera ))
esiste=0
diversa=""
conflitti=()
while IFS='|' read -r nome maschera basso alto; do
  [[ -n "$nome" ]] || continue
  if [[ "$nome" == "$GESTIONE" ]]; then
    esiste=1
    # Con un altro intervallo il DHCP potrebbe dare a un'altra VM gli
    # indirizzi fissi del banco
    if [[ "$maschera" != "$GESTIONE_MASCHERA" || "$basso" != "$GESTIONE_MAC_IP" \
          || "$alto" != "$GESTIONE_DHCP_FINE" ]]; then
      diversa="maschera $maschera, intervallo $basso-$alto"
    fi
    continue
  fi
  # Due reti si sovrappongono se coincidono sui bit della maschera più corta
  comune=$(( mia_maschera & $(ip_num "$maschera") ))
  if (( ($(ip_num "$basso") & comune) == (mia_rete & comune) )); then
    conflitti+=("$nome ($basso, maschera $maschera)")
  fi
done <<< "$reti"

if (( ${#conflitti[@]} )); then
  # Due reti host-only sovrapposte si contenderebbero il Mac: il ping a
  # una VM potrebbe uscire dall'interfaccia sbagliata
  echo "Altre reti host-only coprono già $GESTIONE_RETE.0:" >&2
  printf '  %s\n' "${conflitti[@]}" >&2
  echo "Toglile o cambiale prima di creare il banco: 00-percorso.md," >&2
  echo "«Preparare le macchine», passo 2." >&2
  exit 1
fi
if [[ -n "$diversa" ]]; then
  echo "La rete '$GESTIONE' esiste già, ma con $diversa." >&2
  echo "Il banco vuole maschera $GESTIONE_MASCHERA, intervallo $GESTIONE_MAC_IP-$GESTIONE_DHCP_FINE:" >&2
  echo "  VBoxManage hostonlynet modify --name=$GESTIONE --netmask=$GESTIONE_MASCHERA \\" >&2
  echo "      --lower-ip=$GESTIONE_MAC_IP --upper-ip=$GESTIONE_DHCP_FINE" >&2
  exit 1
fi
if (( esiste )); then
  echo "  '$GESTIONE' esiste già"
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
# silenzio. Dentro una condizione vanno solo spento e ha_istantanee,
# che non cambiano niente.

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
  if [[ "$stato" == "saved" || "$stato" == "aborted-saved" ]]; then
    echo "  '$1' ha lo stato salvato: la salto. Buttalo via e rilancia:" >&2
    echo "    VBoxManage discardstate $1" >&2
  else
    echo "  '$1' è '$stato': la salto. Spegnila e rilancia." >&2
  fi
  return 1
}

# I lettori DVD restano, vuoti: con una ISO dentro la VM partirebbe
# dall'installer, che viene prima del disco nell'ordine di avvio.
# Controller e porta si leggono dalla VM, perché non tutte le VM di
# partenza sono nate da lab.sh: ogni lettore DVD ha in showvminfo una
# riga "<controller>-IsEjected-<porta>-<dispositivo>".
svuota_dvd() {
  local vm="$1" lettori ctl porta disp
  lettori="$(VBoxManage showvminfo "$vm" --machinereadable \
             | sed -n 's/^"\(.*\)-IsEjected-\([0-9]*\)-\([0-9]*\)"=.*$/\1|\2|\3/p')"
  if [[ -z "$lettori" ]]; then
    echo "  nessun lettore DVD"
    return 0
  fi
  while IFS='|' read -r ctl porta disp; do
    VBoxManage storageattach "$vm" --storagectl "$ctl" --port "$porta" \
      --device "$disp" --type dvddrive --medium emptydrive < /dev/null
  done <<< "$lettori"
}

# RAM, lettore DVD e schede 1 e 2, uguali per tutti i cloni
schede_comuni() {
  local vm="$1" ram="$2" porta="$3" id="$4"
  local inoltri regola

  VBoxManage modifyvm "$vm" --memory "$ram" --cpus 1
  svuota_dvd "$vm"

  # Scheda 1, NAT: le regole di inoltro ereditate dalla VM di partenza
  # userebbero le sue porte sul Mac. Si tolgono e si mette quella del clone.
  inoltri="$(VBoxManage showvminfo "$vm" --machinereadable \
             | sed -n 's/^Forwarding([0-9]*)="\([^,]*\),.*$/\1/p')"
  while IFS= read -r regola; do
    [[ -n "$regola" ]] || continue
    # showvminfo non dice su quale scheda NAT sta la regola: se non è
    # sulla 1, lì non c'è niente da togliere
    VBoxManage modifyvm "$vm" --natpf1 delete "$regola" < /dev/null || true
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

# Le schede di un clone: solo se è spento e se non ha ancora istantanee,
# cioè se la sua preparazione non è chiusa
saltate=0
prepara() {
  local vm="$1" ram="$2" porta="$3" id="$4" rete3="$5" rete4="${6:-}"
  if ha_istantanee "$vm"; then
    echo "  ha già istantanee: schede lasciate come sono"
  elif spento "$vm"; then
    schede_comuni "$vm" "$ram" "$porta" "$id"
    reti_interne "$vm" "$id" "$rete3" "$rete4"
  else
    saltate=1
  fi
}

# Il router sta su lan e srv
clona_se_manca "$ROUTER" "$ROUTER_BASE"
prepara "$ROUTER" "$ROUTER_RAM" "$ROUTER_PORTA" "$ROUTER_ID" "$LAN" "$SRV"

# Il client sta su lan
clona_se_manca "$CLIENT" "$CLIENT_BASE"
prepara "$CLIENT" "$CLIENT_RAM" "$CLIENT_PORTA" "$CLIENT_ID" "$LAN"

# Il server parte su lan: le lezioni 01 e 02 non hanno router.
# Dalla 03 la sua scheda 3 passa su srv.
clona_se_manca "$SERVER" "$SERVER_BASE"
prepara "$SERVER" "$SERVER_RAM" "$SERVER_PORTA" "$SERVER_ID" "$LAN"

# Il secondo client, per la lezione 05: stessa VM di partenza e stessa
# istantanea del primo, quindi stesso machine-id
clona_se_manca "$CLIENT2" "$CLIENT_BASE"
prepara "$CLIENT2" "$CLIENT2_RAM" "$CLIENT2_PORTA" "$CLIENT2_ID" "$LAN"

# ─────────────────────────────────────────────────────────────
# 4. Cosa fare adesso
# ─────────────────────────────────────────────────────────────
echo
echo "== Il banco =="
printf '  %-12s %-10s %-25s %s\n' "VM" "RAM (MB)" "SSH per la preparazione" "gestione"
printf '  %-12s %-10s %-25s %s\n' \
  "$ROUTER" "$ROUTER_RAM" "127.0.0.1:$ROUTER_PORTA" "$GESTIONE_RETE.$ROUTER_ID" \
  "$CLIENT" "$CLIENT_RAM" "127.0.0.1:$CLIENT_PORTA" "$GESTIONE_RETE.$CLIENT_ID" \
  "$SERVER" "$SERVER_RAM" "127.0.0.1:$SERVER_PORTA" "$GESTIONE_RETE.$SERVER_ID" \
  "$CLIENT2" "$CLIENT2_RAM" "127.0.0.1:$CLIENT2_PORTA" "$GESTIONE_RETE.$CLIENT2_ID"
echo
if (( saltate )); then
  echo "Alcuni cloni non sono stati toccati: fai quello che è scritto sopra per ciascuno e rilancia." >&2
  exit 1
fi
echo "Prossimo passo: la preparazione dentro i cloni nuovi"
echo "(studio/lezioni/networking/00-percorso.md, «Preparare le macchine»)."
echo "$CLIENT2 serve dalla lezione 05: fino ad allora resta spenta."
