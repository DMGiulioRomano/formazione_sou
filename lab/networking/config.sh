# shellcheck shell=bash
# Le variabili sono usate dagli script che fanno source di questo file
# shellcheck disable=SC2034
# ─────────────────────────────────────────────────────────────
# Configurazione del banco di networking
# Sorgente: viene caricato dagli altri script con `source`.
# Ogni variabile è sovrascrivibile da ambiente, come in lab/vm:
#   NODO=net-arch CAVO=on make rete-nat
# La topologia è descritta in studio/lezioni/networking/00-percorso.md
# ─────────────────────────────────────────────────────────────

# ─────────────────────────────────────────────────────────────
# Le VM del banco
# Per ognuna: nome del clone, VM di partenza, RAM in MB, porta del Mac
# per SSH attraverso il NAT (serve solo per la preparazione) e numero
# della macchina. Il numero è l'ultimo byte dell'indirizzo di gestione
# e, in esadecimale, il penultimo byte dei MAC.
# ─────────────────────────────────────────────────────────────

CLIENT="${CLIENT:-net-arch}"
CLIENT_BASE="${CLIENT_BASE:-lab-arch}"
CLIENT_RAM="${CLIENT_RAM:-512}"
CLIENT_PORTA="${CLIENT_PORTA:-2210}"
CLIENT_ID="${CLIENT_ID:-10}"

SERVER="${SERVER:-net-rocky}"
SERVER_BASE="${SERVER_BASE:-lab-rocky}"
SERVER_RAM="${SERVER_RAM:-1024}"
SERVER_PORTA="${SERVER_PORTA:-2220}"
SERVER_ID="${SERVER_ID:-20}"

ROUTER="${ROUTER:-net-debian}"
ROUTER_BASE="${ROUTER_BASE:-deb-base}"
ROUTER_RAM="${ROUTER_RAM:-512}"
ROUTER_PORTA="${ROUTER_PORTA:-2230}"
ROUTER_ID="${ROUTER_ID:-30}"

# Il secondo clone della VM di partenza del client, dalla stessa
# istantanea: porta quindi lo stesso machine-id. Serve alla lezione 05;
# nelle altre resta spento, e fino ad allora può anche non esserci.
CLIENT2="${CLIENT2:-net-arch2}"
CLIENT2_RAM="${CLIENT2_RAM:-512}"
CLIENT2_PORTA="${CLIENT2_PORTA:-2240}"
CLIENT2_ID="${CLIENT2_ID:-40}"

# Le tre VM di sempre, in ordine di accensione: prima il router.
# "make rete-avvia" senza QUALI accende queste.
SOLITE=("$ROUTER" "$CLIENT" "$SERVER")
# Tutto il banco: le VM su cui il kit può agire, e nessun'altra
BANCO=("${SOLITE[@]}" "$CLIENT2")

# L'utente con cui si entra nelle VM dalla rete di gestione: quello delle
# VM di partenza (lab/vm/config.sh). Serve ai guasti che cambiano una
# configurazione dentro una VM.
UTENTE="${UTENTE:-remoto}"

# Istantanea delle VM di partenza da cui nascono i cloni
ISTANTANEA_BASE="${ISTANTANEA_BASE:-base-rete}"
# Istantanea dei cloni preparati: il punto di partenza delle lezioni
ISTANTANEA_PRONTO="${ISTANTANEA_PRONTO:-pronto}"

# Avvio delle VM del banco: senza finestra
RETE_VMSTART="${RETE_VMSTART:-headless}"
# VM accese insieme al massimo, contando anche quelle fuori dal banco.
# Il Mac ha 8 GB di RAM: con macOS acceso, tre VM sono il limite.
MAX_ACCESE="${MAX_ACCESE:-3}"

# ─────────────────────────────────────────────────────────────
# Le reti
# ─────────────────────────────────────────────────────────────

# Rete host-only di gestione: Mac e VM, solo per entrare con SSH.
# Su macOS VirtualBox usa le "host-only network" (hostonlynet), non le
# vecchie "host-only adapter". Il Mac prende l'indirizzo più basso
# dell'intervallo; il servizio DHCP del framework vmnet di macOS (non
# VirtualBox) dà gli altri, fino al più alto compreso. L'intervallo si
# cambia solo con "VBoxManage hostonlynet modify", non con
# "VBoxManage dhcpserver". Gli indirizzi fissi delle VM (da .10 a .40)
# stanno fuori dall'intervallo del DHCP. Tutto resta dentro
# 192.168.56.0/21: VirtualBox lo impone alle host-only adapter, senza
# /etc/vbox/networks.conf, non alle host-only network; restarci dentro
# evita la domanda (00-percorso.md, «Da sapere sulle fonti»).
GESTIONE="${GESTIONE:-gestione}"
GESTIONE_RETE="${GESTIONE_RETE:-192.168.56}"
GESTIONE_MASCHERA="${GESTIONE_MASCHERA:-255.255.255.0}"
GESTIONE_MAC_IP="${GESTIONE_MAC_IP:-$GESTIONE_RETE.1}"
GESTIONE_DHCP_FINE="${GESTIONE_DHCP_FINE:-$GESTIONE_RETE.9}"

# Reti interne (intnet): esistono solo fra le VM che ne usano il nome
LAN="${LAN:-lan}"
SRV="${SRV:-srv}"

# Prefisso dei MAC: 08:00:27 è il blocco che VirtualBox usa per le sue
# schede (nel registro IEEE è intestato a PCS Systemtechnik GmbH).
# Un MAC del banco è 08:00:27:00:<numero della VM>:<numero della scheda>,
# per esempio 08:00:27:00:0a:03 per la scheda 3 di net-arch.
MAC_PREFISSO="${MAC_PREFISSO:-080027}"

# ─────────────────────────────────────────────────────────────
# Parametri dei comandi di rete.sh, passati da make
# ─────────────────────────────────────────────────────────────

# VM su cui agire (avvia, spegni, pronto, istantanea, ripristina,
# distruggi). Solo VM del banco: ogni altro nome viene rifiutato.
# Vuoto = tutto il banco; per avvia e pronto, le tre VM di sempre.
QUALI="${QUALI:-}"
# rete.sh nat: la VM e lo stato del cavo NAT, on oppure off
NODO="${NODO:-}"
CAVO="${CAVO:-}"
# rete.sh istantanea e ripristina: il nome dell'istantanea
NOME="${NOME:-}"
# rete.sh guasto: il numero della lezione, a due cifre
LEZIONE="${LEZIONE:-}"

# ─────────────────────────────────────────────────────────────
# Controllo dei nomi. Gli script cancellano e ripristinano VM scelte per
# nome: con un nome cambiato da ambiente il banco non deve arrivare a
# comprendere una VM di partenza, né lo stesso nome due volte. Uno
# spazio dentro un nome lo farebbe leggere come due.
# ─────────────────────────────────────────────────────────────
controlla_nomi() {
  local v base visti=" "
  for v in "${BANCO[@]}"; do
    if [[ -z "$v" || "$v" =~ [[:space:]] ]]; then
      echo "Nome di VM non valido nel banco: '$v' (vuoto o con spazi)" >&2
      return 1
    fi
    for base in "$CLIENT_BASE" "$SERVER_BASE" "$ROUTER_BASE"; do
      if [[ "$v" == "$base" ]]; then
        echo "'$v' è una VM di partenza: non può far parte del banco" >&2
        return 1
      fi
    done
    if [[ "$visti" == *" $v "* ]]; then
      echo "'$v' compare due volte nel banco" >&2
      return 1
    fi
    visti="$visti$v "
  done
}
controlla_nomi || exit 1
