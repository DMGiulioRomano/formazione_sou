#!/usr/bin/env bash
set -euo pipefail

# Guasto della lezione 09. È la soluzione: non leggerlo prima di aver
# trovato il guasto.
#
# Due modifiche, ognuna innocua se l'altra non ci fosse. Il profilo del
# server torna all'MTU automatica, 1500: è ciò che succede a una macchina
# rifatta dal modello. Sul router, in una tabella a parte in fondo a
# /etc/nftables.conf e a /etc/nftables.nuovo, c'è un morsetto sull'MSS con
# un numero scritto a mano, 1400: chi l'ha messo ha scritto l'MTU del
# tunnel al posto dell'MSS. Il server può mandare 1400 byte di dati più
# 40 di intestazioni, 1440, e il tunnel ne porta 1400. La pagina sta in
# un pacchetto piccolo e si apre, il file grande si ferma a zero.
# Un client che è appena entrato con SSH ha scoperto 1400 come MTU del
# percorso: annuncia 1360, e per dieci minuti il file gli arriva.
# Si ripara in più modi: il morsetto a 1360, o «rt mtu»; l'MTU 1400 nel
# profilo del server, o sulla sua rotta verso la lan; o tutte e due.
# Togliere il morsetto non basta, «ip link set» dura fino al riavvio,
# abbassare l'MTU di un client ripara quel client, e tcp_mtu_probing
# nasconde il guasto: i pacchetti troppo grandi il tunnel li scarta
# ancora.
#
# Lo script entra nelle tre macchine dalla rete di gestione, e usa sudo
# nel server e nel router. Il sintomo lo guarda dal client, da dove lo
# vedrà lo studente.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=SCRIPTDIR/../config.sh
source "$SCRIPT_DIR/config.sh"

# I messaggi parlano del banco, non della modifica: il dettaglio sarebbe
# un indizio
nomi="$(VBoxManage list vms | cut -d'"' -f2)"
for vm in "${SOLITE[@]}"; do
  if ! grep -Fqx -- "$vm" <<< "$nomi"; then
    echo "Il banco non c'è ancora: prima make rete-crea, poi make rete-ripristina." >&2
    exit 1
  fi
  stato="$(VBoxManage showvminfo "$vm" --machinereadable \
           | sed -n 's/^VMState="\(.*\)"$/\1/p')"
  if [[ "$stato" != "running" ]]; then
    echo "Il banco deve essere acceso: make rete-avvia, poi rilancia." >&2
    exit 1
  fi
done

# ─────────────────────────────────────────────────────────────
# Prima di toccare qualcosa: lo stato delle tre macchine, senza root.
# Le macchine si riconoscono dagli indirizzi, non dal nome. Ogni testo
# stampa una parola: «bene», o che cosa non va.
#
# Sul router il segno /var/lib/misc/rete09 dice che questo script è già
# passato: allora non si sa che cos'abbia fatto chi riparava, e lo stato
# noto lo rimettono i due programmi che girano da root.
# ─────────────────────────────────────────────────────────────
# shellcheck disable=SC2016  # le $ si espandono nelle VM
guarda_router='export LC_ALL=C
fine() { echo "$1"; exit; }
ip -4 -br addr show enp0s9 2> /dev/null | grep -qw "192\.168\.10\.1/24" || fine reti
ip -4 -br addr show enp0s10 2> /dev/null | grep -qw "192\.168\.20\.1/24" || fine reti
[ "$(cat /proc/sys/net/ipv4/ip_forward)" = 1 ] || fine reti
systemctl cat strettoia > /dev/null 2>&1 || fine tunnel
[ ! -e /var/lib/misc/rete09 ] || fine rilancio
systemctl is-active --quiet strettoia || fine tunnel
[ "$(cat /sys/class/net/enp0s10/mtu)" = 1400 ] || fine tunnel
fine bene'
# shellcheck disable=SC2016
guarda_server='export LC_ALL=C
fine() { echo "$1"; exit; }
ip -4 -br addr show enp0s9 2> /dev/null | grep -qw "192\.168\.20\.20/24" || fine reti
[ "$(cat /proc/sys/net/ipv4/tcp_mtu_probing)" = 0 ] || fine prove
fine bene'
# La prova dal client si fa due volte: prima del guasto, e solo al primo
# lancio, il file grande deve arrivare (la lezione è finita, con qualunque
# rimedio); dopo, si deve fermare. Le righe di prove.sh devono essere
# sempre quelle della lezione 08: cambia solo il file. Se il kernel del
# client ricorda già la misura del percorso, il file arriverebbe anche con
# il guasto: lo può vuotare solo root, cioè lo studente.
# shellcheck disable=SC2016
guarda_client='export LC_ALL=C
fine() { echo "$1"; exit; }
porta() {
  case "$(ncat -z -v -w 5 "$1" "$2" 2>&1 < /dev/null)" in
    *Connected*) echo si ;; *"No route"*) echo no ;; *) echo altro ;;
  esac
}
eco() { ping -c 1 -W 3 "$1" > /dev/null 2>&1; }
memoria() { ip route get 192.168.20.20 2> /dev/null | grep -qw mtu; }
nome=sito.filiale.internal
ip -4 -br addr show enp0s9 2> /dev/null | grep -qw "192\.168\.10\.10/24" || fine indirizzo
[ "$(cat /sys/class/net/enp0s9/mtu)" = 1500 ] || fine scheda
if memoria; then fine memoria; fi
for come in +notcp +tcp; do
  dig @192.168.10.1 "$come" +short +tries=2 +time=3 "$nome" | grep -qx 192.168.20.20 || fine nome
done
[ "$(getent ahostsv4 "$nome" | awk "NR == 1 { print \$1 }")" = 192.168.20.20 ] || fine nome
curl -s -m 8 -o /dev/null -f "http://$nome/" || fine sito
[ "$QUANDO" = prima ] || {
  eco 192.168.10.1 || fine prove08
  eco 192.168.20.20 || fine prove08
  [ "$(porta 192.168.20.20 22)" = si ] || fine prove08
  [ "$(porta 192.168.20.20 8080)" = no ] || fine prove08
  [ "$(porta 192.168.10.1 22)" = no ] || fine prove08
}
b="$(curl -s -f -m 20 -o /dev/null -w "%{size_download}" "http://$nome/grande")" && c=0 || c=$?
if memoria; then fine memoria; fi
case "$c/$b" in 0/*) fine arriva ;; 28/0) fine fermo ;; 22/*) fine manca ;; *) fine altro ;; esac'

# ─────────────────────────────────────────────────────────────
# Il programma del server, da root. Gira come servizio di passaggio di
# systemd, non nel terminale: chi lo lancia è collegato con SSH, e se la
# connessione cade, o si preme Ctrl+C, il server deve tornare com'era da
# solo. Aspetta la sentenza in /run/rete09: «tieni» o «indietro». Il file
# «vivo» lo tocca ogni pochi secondi lo script sul Mac: se smette, è come
# «indietro». Il codice va in «fatto»:
#    3: la scheda non ha un profilo di NetworkManager
#    4: una modifica non è riuscita
# ─────────────────────────────────────────────────────────────
IFS= read -r -d '' programma_server << 'FINE' || true
export LC_ALL=C
d=/run/rete09
file=/srv/sito/grande
p="$(nmcli -g GENERAL.CONNECTION device show enp0s9 2> /dev/null)"
[ -n "$p" ] || { echo 3 > "$d/fatto"; exit; }
mtu="$(nmcli -g 802-3-ethernet.mtu connection show "$p")"
rotte="$(nmcli -g ipv4.routes connection show "$p")"
adesso="$(cat /sys/class/net/enp0s9/mtu)"
indietro() {
  nmcli connection modify "$p" 802-3-ethernet.mtu "$mtu" ipv4.routes "$rotte"
  nmcli connection up "$p"
  ip link set enp0s9 mtu "$adesso"
}
cambia() {
  nmcli connection modify "$p" 802-3-ethernet.mtu 0 || return 1
  # Una misura si può scrivere anche su una rotta
  case "$rotte" in
    *mtu=* | *advmss=*) nmcli connection modify "$p" ipv4.routes "" || return 1 ;;
  esac
  nmcli connection up "$p" || return 1
  ip link set enp0s9 mtu 1500 || return 1
  ip route flush cache
  [ "$(cat /sys/class/net/enp0s9/mtu)" = 1500 ] || return 1
  ! ip route get 192.168.10.10 | grep -Eqw 'mtu|advmss' || return 1
  if [ "$(stat -c %s "$file" 2> /dev/null)" != 5000000 ]; then
    head -c 5000000 /dev/urandom > "$file" || return 1
  fi
  chmod 644 "$file"
}
if ! cambia > /dev/null 2>&1; then
  indietro > /dev/null 2>&1
  echo 4 > "$d/fatto"
  exit
fi
echo 0 > "$d/fatto"
while [ ! -e "$d/tieni" ]; do
  if [ -e "$d/indietro" ] || [ "$(($(date +%s) - $(stat -c %Y "$d/vivo")))" -gt 60 ]; then
    indietro > /dev/null 2>&1
    break
  fi
  sleep 1
done
FINE

# Chi lo fa partire, con sudo; $1 è il programma, in base64, $2 il numero
# di questo lancio. Il lucchetto è sulla cartella stessa: di due lanci
# insieme ne passa uno, e l'altro non tocca i suoi file
# shellcheck disable=SC2016
avvia_server='d=/run/rete09
mkdir -p -m 755 "$d" && exec 9< "$d" || exit 4
flock -n 9 || exit 8
systemctl is-active --quiet rete09 && exit 8
rm -f "$d"/*; echo "$2" > "$d/numero" && : > "$d/vivo" && chown -R "$SUDO_UID" "$d" || exit 4
systemd-run --quiet --collect --unit=rete09 --description="Kit di rete" /bin/bash -c "eval \"\$(base64 -d <<< \"\$0\")\"" "$1" || exit 8
i=0
until [ -s "$d/fatto" ]; do i=$((i + 1)); [ "$i" -lt 90 ] || exit 4; sleep 1; done
exit "$(cat "$d/fatto")"'

# ─────────────────────────────────────────────────────────────
# Il programma del router, da root; $1 è il numero di questo lancio.
# Le regole dello studente restano le sue, al primo lancio. Dopo, o se nel
# file salvato c'è già un morsetto, i due file si riscrivono con lo «Stato
# finale» della lezione 08: il nostro morsetto accanto a uno giusto non
# farebbe niente, perché il numero si può solo abbassare.
# Poi mette il guasto, provato prima in una rete a parte, e chiede al
# client che cosa vede. «Chiedere» vuol dire creare $d/domanda e aspettare
# $d/risposta, che scrive lo script dal Mac. Se la risposta non è quella
# giusta, o non arriva, o si preme Ctrl+C, tornano i file e le regole di
# prima. I codici:
#    3: il file delle regole manca, o non si carica
#    5: il tunnel non c'è
#    6: c'è una prova in corso, o il file di lavoro non è quello salvato
#    7: il router non ha le sue reti
#    8: un altro lancio è in corso
#   10: il client non ha il suo indirizzo, o la sua scheda è cambiata
#   11: il client ricorda la misura del percorso
#   12: un esito di prove.sh non è quello della lezione 08
#   14: dalla rete di gestione non si entra più nel router
# ─────────────────────────────────────────────────────────────
IFS= read -r -d '' programma_router << 'FINE' || true
export LC_ALL=C
trap 'exit 130' INT TERM HUP
d=/run/guasto09.$1
conf=/etc/nftables.conf
nuovo=/etc/nftables.nuovo
segno=/var/lib/misc/rete09
# Il lucchetto sparisce con il processo, comunque finisca
exec 9> /run/guasto09.lock || exit 4
flock -n 9 || exit 8

ip -4 -br addr show enp0s9 2> /dev/null | grep -qw '192\.168\.10\.1/24' || exit 7
ip -4 -br addr show enp0s10 2> /dev/null | grep -qw '192\.168\.20\.1/24' || exit 7
[ "$(cat /proc/sys/net/ipv4/ip_forward)" = 1 ] || exit 7
# Chi riparava può averlo tolto: con il segno si riscrive comunque
[ -f "$conf" ] || [ -e "$segno" ] || exit 3

# in_prova <file>: carica un file di regole in una rete a parte, con
# schede finte che hanno i nomi di quelle vere, e stampa ciò che ne viene
in_prova() {
  unshare -n sh -c 'ip link add enp0s3 type veth peer name enp0s8 || exit 1
  ip link add enp0s9 type veth peer name enp0s10 || exit 1
  nft -f "$1" && nft -s list ruleset' sh "$1" 9>&-
}
in_corso() { systemctl is-active --quiet ritorno.timer || systemctl is-active --quiet ritorno.service; }
# Il tunnel: la misura della scheda, e il filtro che scarta in entrata
tunnel() {
  [ "$(cat /sys/class/net/enp0s10/mtu)" = 1400 ] \
    && tc filter show dev enp0s10 ingress | grep -qi 'mtu 1414b\{0,1\} .*action drop'
}
t="$(mktemp -d)" || exit 4
trap 'rm -rf "$t"' EXIT

riscrivi=0
if [ -e "$segno" ]; then
  riscrivi=1
  if ! tunnel; then
    systemctl unmask strettoia > /dev/null 2>&1
    systemctl enable strettoia > /dev/null 2>&1
    systemctl restart strettoia > /dev/null 2>&1 9>&-
  fi
else
  in_prova "$conf" > "$t/salvate" 2> /dev/null || exit 3
  if in_corso; then exit 6; fi
  if [ -e "$nuovo" ]; then
    in_prova "$nuovo" > "$t/lavoro" 2> /dev/null || exit 6
    cmp -s "$t/salvate" "$t/lavoro" || exit 6
  fi
  ! grep -q 'maxseg' "$t/salvate" || riscrivi=1
fi
tunnel || exit 5

# Lo «Stato finale» della lezione 08, riga per riga
finale='#!/usr/sbin/nft -f

flush ruleset

table inet filter {
	# Pacchetti per il router
	chain input {
		type filter hook input priority filter; policy drop;

		# La gestione, prima di qualunque scarto: qui non si aggiunge niente sopra
		iifname "enp0s8" tcp dport 22 counter accept

		ct state established,related counter accept
		ct state invalid counter drop
		iifname "lo" counter accept

		# Servizi del router
		icmp type echo-request counter accept
		iifname { "enp0s9", "enp0s10" } udp dport 53 counter accept
		iifname { "enp0s9", "enp0s10" } tcp dport 53 counter accept
		iifname "enp0s9" udp dport 67 counter accept

		# Dentro si risponde di no, verso internet si tace
		iifname { "enp0s9", "enp0s10" } counter reject with icmpx admin-prohibited
		counter
	}

	# Pacchetti che attraversano il router
	chain forward {
		type filter hook forward priority filter; policy drop;

		ct state established,related counter accept
		ct state invalid counter drop
		iifname { "enp0s9", "enp0s10" } icmp type echo-request counter accept
		iifname { "enp0s9", "enp0s10" } oifname "enp0s3" counter accept

		# Dalla lan al server: il sito e SSH
		iifname "enp0s9" ip daddr 192.168.20.20 tcp dport 80 counter accept
		iifname "enp0s9" ip daddr 192.168.20.20 tcp dport 22 counter accept

		iifname { "enp0s9", "enp0s10" } counter reject with icmpx admin-prohibited
		counter
	}

	# Pacchetti del router
	chain output {
		type filter hook output priority filter; policy accept;
	}
}

# Il NAT della lezione 04
table ip nat {
	chain postrouting {
		type nat hook postrouting priority srcnat; policy accept;
		oifname "enp0s3" masquerade
	}
}'
morsetto='
# Tunnel verso srv, MTU 1400
table inet tunnel {
	chain forward {
		type filter hook forward priority mangle; policy accept;
		tcp flags syn tcp option maxseg size set 1400
	}
}'

finito=0
mkdir "$t/file" || exit 4
for f in "$conf" "$nuovo"; do
  if [ -e "$f" ]; then cp -a "$f" "$t/file/" || exit 4; fi
done
{ echo 'flush ruleset'; nft -s list ruleset; } > "$t/regole" || exit 4
prima() {
  local f
  for f in "$conf" "$nuovo"; do
    if [ -e "$t/file/${f##*/}" ]; then cp -a "$t/file/${f##*/}" "$f"; else rm -f "$f"; fi
  done
  nft -f "$t/regole"
}
esci() {
  trap '' INT TERM HUP
  [ "$finito" = 1 ] || prima
  rm -rf "$t" "$d" /etc/.guasto09.*
}
trap esci EXIT

# metti <testo> <file>: con un mv, che è intero o non è avvenuto
metti() {
  local q
  q="$(mktemp /etc/.guasto09.XXXXXX)" || return 1
  printf '%s\n' "$1" > "$q" && chmod 755 "$q" && mv -f "$q" "$2"
}
mkdir -m 700 "$d" || exit 4
chown "$SUDO_UID" "$d" || exit 4

if [ "$riscrivi" = 1 ]; then
  systemctl stop ritorno.timer ritorno.service 2> /dev/null
  chattr -i "$conf" "$nuovo" 2> /dev/null
  metti "$finale" "$conf" || exit 4
  metti "$finale" "$nuovo" || exit 4
fi
metti "$(cat "$conf")
$morsetto" "$t/conf" || exit 4
in_prova "$t/conf" > /dev/null 2>&1 || exit 4
nft -c -f "$t/conf" 2> /dev/null || exit 4
[ ! -e "$nuovo" ] || metti "$(cat "$t/conf")" "$nuovo" || exit 4
metti "$(cat "$t/conf")" "$conf" || exit 4
systemctl unmask nftables > /dev/null 2>&1
systemctl enable --now nftables > /dev/null 2>&1 9>&- || exit 4
nft -f "$conf" || exit 4

: > "$d/domanda"
i=0
until [ -s "$d/risposta" ]; do
  i=$((i + 1)); [ "$i" -lt 120 ] || exit 4
  sleep 1
done
case "$(cat "$d/risposta")" in
  fermo) ;;
  indirizzo | scheda) exit 10 ;;
  memoria) exit 11 ;;
  nome | sito | prove08) exit 12 ;;
  gestione) exit 14 ;;
  *) exit 4 ;;
esac
# Dal router, che la misura la sa, il file arriva: a fermare il client è
# solo il guasto
n="$(timeout 40 bash -c 'exec 3<> /dev/tcp/192.168.20.20/80
  printf "GET /grande HTTP/1.0\r\n\r\n" >&3; wc -c <&3' 2> /dev/null)" || exit 4
[ "$n" -gt 5000000 ] || exit 4
: > "$segno" || exit 4
finito=1
FINE

# ─────────────────────────────────────────────────────────────
# Le tre connessioni restano aperte sui socket di $tmp: la password di
# ogni macchina si chiede una volta, e un Ctrl+C, che chiude il comando
# nella VM, si distingue da una connessione mai nata: ssh esce con 255 in
# tutti e due i casi.
# ─────────────────────────────────────────────────────────────
tmp="$(mktemp -d /tmp/rete09.XXXXXX)"
comuni=(-q -o ConnectTimeout=5 -o ControlMaster=auto -o ControlPersist=300)
client=("${comuni[@]}" -o "ControlPath=$tmp/c" "$UTENTE@$GESTIONE_RETE.$CLIENT_ID")
server=("${comuni[@]}" -o "ControlPath=$tmp/s" "$UTENTE@$GESTIONE_RETE.$SERVER_ID")
router=("${comuni[@]}" -o "ControlPath=$tmp/r" "$UTENTE@$GESTIONE_RETE.$ROUTER_ID")
spie=()
cambiato=0
# Il numero di questo lancio: un altro terminale può averne uno suo
numero="$$$RANDOM"
# sentenza <tieni|indietro>: la dice al programma del server, se è quello di
# questo lancio, e aspetta che abbia finito
# shellcheck disable=SC2029  # si espande qui: è già il testo per il server
sentenza() {
  ssh "${server[@]}" "grep -qx $numero /run/rete09/numero || exit 2; touch /run/rete09/$1 || exit 1
    i=0; while systemctl is-active --quiet rete09; do
    i=\$((i + 1)); [ \$i -lt 60 ] || exit 1; sleep 1; done" < /dev/null > /dev/null 2>&1
}
pulisci() {
  trap '' INT TERM HUP
  local p
  for p in ${spie[@]+"${spie[@]}"}; do kill "$p" 2> /dev/null || true; done
  if (( cambiato )); then sentenza indietro || true; fi
  ssh -O exit "${client[@]}" > /dev/null 2>&1 || true
  ssh -O exit "${server[@]}" > /dev/null 2>&1 || true
  ssh -O exit "${router[@]}" > /dev/null 2>&1 || true
  rm -rf "$tmp"
}
interrotto() {
  echo "Interrotto: il guasto non è pronto, rilancia." >&2
  exit 130
}
trap pulisci EXIT
trap interrotto INT TERM HUP
ferma() {
  echo "Il guasto non è pronto: $*" >&2
  exit 1
}
chiusa() {
  echo "SSH non entra in $1 dalla rete di gestione: controlla con make rete-stato e con ssh $UTENTE@$GESTIONE_RETE.$2, poi rilancia." >&2
  exit 1
}
da_capo="riparti dall'inizio della lezione 09, con NOME=inizio-09 make rete-ripristina a VM spente"

ssh "${client[@]}" true || chiusa "$CLIENT" "$CLIENT_ID"
ssh "${server[@]}" true || chiusa "$SERVER" "$SERVER_ID"
ssh "${router[@]}" true || chiusa "$ROUTER" "$ROUTER_ID"

# I tre sguardi. Il file grande si prova solo al primo lancio.
primo=1
# shellcheck disable=SC2029  # i testi partono da qui interi
case "$(ssh "${router[@]}" "$guarda_router" < /dev/null)" in
  bene) ;;
  rilancio) primo=0 ;;
  tunnel)
    ferma "il tunnel non c'è. Rifai il riquadro «Sulla Debian: la strettoia» di «Prima di cominciare», poi rilancia." ;;
  *)
    ferma "$ROUTER non ha gli indirizzi o l'inoltro delle lezioni 03 e 04. Se si sta avviando aspetta un minuto e rilancia; altrimenti $da_capo." ;;
esac
# shellcheck disable=SC2029
case "$(ssh "${server[@]}" "$guarda_server" < /dev/null)" in
  bene) ;;
  prove)
    ferma "su $SERVER tcp_mtu_probing non è 0. Rimettilo com'era alla fine del passo 6, e togli la riga anche dai file di /etc/sysctl.d se ce l'hai scritta, poi rilancia." ;;
  *)
    ferma "$SERVER non ha l'indirizzo 192.168.20.20. Se si sta avviando aspetta un minuto e rilancia; altrimenti $da_capo." ;;
esac

# vedi <prima|dopo>: la parola del client, o «gestione» se nel router non si
# entra più dalla rete di gestione con una connessione nuova
# shellcheck disable=SC2029
vedi() {
  local r
  r="$(ssh "${client[@]}" "QUANDO=$1; $guarda_client" < /dev/null)" || r=altro
  [[ -n "$(ssh-keyscan -T 5 -t ed25519 "$GESTIONE_RETE.$ROUTER_ID" 2> /dev/null)" ]] || r=gestione
  echo "${r:-altro}"
}
# Perché il client non è pronto; le stesse parole prima e dopo
client_no() {
  case "$1" in
    indirizzo)
      ferma "$CLIENT non ha 192.168.10.10 dal DHCP. Se si sta avviando aspetta un minuto e rilancia; altrimenti $da_capo." ;;
    scheda)
      ferma "la scheda enp0s9 di $CLIENT non ha più MTU 1500, e nella lezione non si cambia. Da root: ip link set enp0s9 mtu 1500, e togli la riga dal file in cui l'hai scritta, poi rilancia." ;;
    memoria)
      ferma "$CLIENT ricorda ancora una misura scoperta poco fa, e il sintomo non si vedrebbe. Sulla Arch, da root: ip route flush cache, poi rilancia." ;;
    *)
      ferma "da $CLIENT un esito non è quello della fine della lezione 08. Se una macchina si sta avviando aspetta un minuto e rilancia; altrimenti rimetti lo «Stato finale» della lezione 08, poi rilancia." ;;
  esac
}
if (( primo )); then
  visto="$(vedi prima)"
  case "$visto" in
    arriva) ;;
    fermo)
      ferma "da $CLIENT il file grande si ferma già adesso. Finisci il passo 7, poi rilancia." ;;
    manca)
      ferma "sul sito non c'è il file grande. Rifai il riquadro «Sulla Rocky: lo stesso file anche nel sito» di «Prima di cominciare», poi rilancia." ;;
    *) client_no "$visto" ;;
  esac
fi

# -t: un terminale per la password di sudo; -q: niente «Connection
# closed». sudo scrive nel registro il comando che lancia, per intero: i
# programmi ci vanno in base64, o «journalctl» li mostrerebbe.
in64() { printf '%s' "$1" | base64 | tr -d '\n'; }
# shellcheck disable=SC2016
apri='eval "$(base64 -d <<< "$0")"'

cambiato=1
rc=0
ssh -t "${server[@]}" \
  "sudo -p 'Password di %p per sudo, in $SERVER: ' bash -c '$apri' $(in64 "$avvia_server") $(in64 "$programma_server") $numero" || rc=$?
case "$rc" in
  0) ;;
  8)
    # Il programma è di un altro lancio: la sentenza la dà lui
    cambiato=0
    echo "Un altro lancio è ancora in corso: aspetta un minuto che finisca. Se non ha detto «guasto pronto», rilancia." >&2
    exit 1 ;;
  3)
    ferma "la scheda enp0s9 di $SERVER non ha un profilo di NetworkManager: $da_capo." ;;
  130)
    interrotto ;;
  255)
    if ssh -O check "${server[@]}" > /dev/null 2>&1; then interrotto; fi
    chiusa "$SERVER" "$SERVER_ID" ;;
  *)
    ferma "codice $rc su $SERVER. Se la password era sbagliata, rilancia." ;;
esac

# Finché questo script vive, lo dice al server
# shellcheck disable=SC2029
vivo() {
  while kill -0 "$1" 2> /dev/null; do
    ssh "${server[@]}" "touch /run/rete09/vivo" || true
    sleep 5
  done
}
vivo "$$" < /dev/null > /dev/null 2>&1 &
spie+=("$!")
# Chi risponde alla domanda del router, mentre il programma gira
# shellcheck disable=SC2029
rispondi() {
  ssh "${router[@]}" "i=0; until [ -e /run/guasto09.$numero/domanda ]; do
    i=\$((i + 1)); [ \$i -lt 300 ] || exit 1; sleep 1; done" || return
  local r
  r="$(vedi dopo)"
  ssh "${router[@]}" "echo $r > /run/guasto09.$numero/risposta"
}
rispondi < /dev/null > /dev/null 2>&1 &
spie+=("$!")

rc=0
ssh -t "${router[@]}" \
  "sudo -p 'Password di %p per sudo, in $ROUTER: ' bash -c '$apri' $(in64 "$programma_router") $numero" || rc=$?
case "$rc" in
  0)
    sentenza tieni || ferma "la connessione con $SERVER si è chiusa a metà. Rilancia."
    cambiato=0
    echo "Lezione 09: guasto pronto." ;;
  3)
    ferma "su $ROUTER /etc/nftables.conf manca o non si carica. Rimetti lo «Stato finale» della lezione 08, poi rilancia." ;;
  5)
    ferma "il tunnel non c'è, o non è quello della lezione. Rifai il riquadro «Sulla Debian: la strettoia» di «Prima di cominciare», poi sudo systemctl restart strettoia, e rilancia." ;;
  6)
    ferma "su $ROUTER un passo è rimasto a metà. O c'è una prova di regole in corso, e allora chiudila con sudo regole tieni o aspetta che scada; oppure /etc/nftables.nuovo non è uguale a /etc/nftables.conf: rendili uguali, poi rilancia." ;;
  7)
    ferma "$ROUTER non ha gli indirizzi o l'inoltro delle lezioni 03 e 04. Se si sta avviando aspetta un minuto e rilancia; altrimenti $da_capo." ;;
  8)
    echo "Un altro lancio è ancora in corso: aspetta che finisca. Se non ha detto «guasto pronto», rilancia." >&2
    exit 1 ;;
  10)
    if [[ "$(vedi prima)" == scheda ]]; then client_no scheda; fi
    client_no indirizzo ;;
  11)
    client_no memoria ;;
  12)
    client_no prove08 ;;
  14)
    ferma "con le regole salvate non si entrerebbe più in $ROUTER dalla rete di gestione. Ho rimesso tutto com'era: ricontrolla la prima regola del passo 4 della lezione 08, poi rilancia." ;;
  130)
    interrotto ;;
  255)
    if ssh -O check "${router[@]}" > /dev/null 2>&1; then interrotto; fi
    chiusa "$ROUTER" "$ROUTER_ID" ;;
  *)
    ferma "codice $rc su $ROUTER. Se la password era sbagliata, rilancia." ;;
esac
