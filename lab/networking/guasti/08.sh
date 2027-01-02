#!/usr/bin/env bash
set -euo pipefail

# Guasto della lezione 08. È la soluzione: non leggerlo prima di aver
# trovato il guasto.
#
# Sul router c'è una seconda tabella di nftables, inet quarantena, con una
# catena sullo stesso hook della catena forward dello studente e una
# priorità più alta: viene letta dopo, e scarta le connessioni alla porta
# 80 del server. La catena dello studente fa «accept», e il suo contatore
# sale: ma accept chiude solo quella catena, e il pacchetto passa a quella
# dopo. La tabella sta in /etc/nftables.d/quarantena.nft, richiamato da una
# riga include in fondo a /etc/nftables.conf e a /etc/nftables.nuovo.
# Dal client il sito scade, invece di essere irraggiungibile come ciò che
# ferma il «reject» dello studente; SSH verso lo stesso server passa.
# Si ripara togliendo l'include, o la regola dal pezzo incluso, o tutti e
# due, e ricaricando il file; va bene anche riscrivere lo «Stato finale».
# Una regola accept in più in inet filter non cambia niente; «nft delete
# table» da solo dura fino al riavvio; svuotare tutto, o fermare nftables,
# riapre il sito e apre anche il resto, senza più NAT.
#
# Come nelle altre lezioni, lo script entra nel router dalla rete di
# gestione e usa sudo, che chiede la password dell'utente. Il sintomo lo
# guarda dal client, da dove lo vedrà lo studente.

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

# Il programma che gira da root nel router, riconosciuto dalle schede e
# dagli indirizzi; $1 è il numero di questo lancio.
#
# Le regole dello studente restano le sue, se la lezione è finita: input e
# forward del file salvato scartano ciò che non è permesso, comunque siano
# scritte, e non c'è una prova di regole in corso. Dopo un lancio di
# questo script, invece, non si sa cos'abbia fatto chi riparava: il segno
# /var/lib/misc/rete08 dice che è già passato di qui, e i due file si
# riscrivono con lo «Stato finale» della lezione.
#
# Poi, in ordine: carica le regole salvate e chiede al client se il sito
# si apre; mette il guasto, provato prima in una rete a parte; chiede al
# client se il sito scade. «Chiedere» vuol dire creare il file
# $d/domanda.N e aspettare $d/risposta.N, che scrive lo script dal Mac.
# Se una risposta non è quella giusta, o non arriva, o si preme Ctrl+C,
# tornano i file e le regole di prima. I codici:
#    3: input non scarta ancora: il passo 4 non è finito
#    5: forward non scarta ancora: il passo 5 non è finito
#    6: c'è una prova in corso, o il file di lavoro non è quello salvato
#    7: il router non ha le sue reti
#    8: un altro lancio è in corso
#   10: il client non ha il suo indirizzo
#   11: il client non risolve il nome del sito
#   12: il sito non si apre già prima del guasto
#   13: SSH dal client al server è chiuso
#   14: dalla rete di gestione non si entra più nel router
#   24, 25, 27, 29: un esito dal client non è quello che la lezione dà alla
#       fine: resta da finire il passo 4, 5, 7 o 9
IFS= read -r -d '' programma << 'FINE' || true
export LC_ALL=C
trap 'exit 130' INT TERM HUP
d=/run/guasto08.$1
conf=/etc/nftables.conf
nuovo=/etc/nftables.nuovo
pezzo=/etc/nftables.d/quarantena.nft
segno=/var/lib/misc/rete08
# Il lucchetto sparisce con il processo, comunque finisca
exec 9> /run/guasto08.lock || exit 4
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
# chiude <hook>: legge un elenco di regole; riesce se una catena su quello
# hook scarta ciò che non è permesso, con la policy o con l'ultima regola
chiude() {
  awk -v h="$1" '
    /^\tchain / { qui = 0; ultima = "" }
    index($0, " hook " h " ") { qui = 1; if ($0 ~ /policy drop;/) ok = 1; next }
    /^\t}/ { if (qui && ultima ~ /^\t\t(counter )?(log .*)?(drop|reject)( with [^"]*)?( comment ".*")?$/) ok = 1; qui = 0 }
    { ultima = $0 }
    END { exit !ok }'
}
t="$(mktemp -d)" || exit 4
trap 'rm -rf "$t"' EXIT
in_corso() { systemctl is-active --quiet ritorno.timer || systemctl is-active --quiet ritorno.service; }

if [ ! -e "$segno" ]; then
  in_prova "$conf" > "$t/salvate" 2> /dev/null || exit 3
  chiude input < "$t/salvate" || exit 3
  chiude forward < "$t/salvate" || exit 5
  if in_corso; then exit 6; fi
  if [ -e "$nuovo" ]; then
    in_prova "$nuovo" > "$t/lavoro" 2> /dev/null || exit 6
    cmp -s "$t/salvate" "$t/lavoro" || exit 6
  fi
fi

# Lo «Stato finale» della lezione, riga per riga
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
quarantena='# Controllo di sicurezza: server isolato fino alla fine dei lavori
table inet quarantena {
	chain forward {
		type filter hook forward priority filter + 10; policy accept;
		ip daddr 192.168.20.20 tcp dport 80 drop
	}
}'

finito=0
mkdir "$t/file" || exit 4
for f in "$conf" "$nuovo" "$pezzo"; do
  if [ -e "$f" ]; then cp -a "$f" "$t/file/" || exit 4; fi
done
[ -d "${pezzo%/*}" ] && cartella=1 || cartella=0
{ echo 'flush ruleset'; nft -s list ruleset; } > "$t/regole" || exit 4
prima() {
  local f
  for f in "$conf" "$nuovo" "$pezzo"; do
    if [ -e "$t/file/${f##*/}" ]; then cp -a "$t/file/${f##*/}" "$f"; else rm -f "$f"; fi
  done
  [ "$cartella" = 1 ] || rmdir "${pezzo%/*}" 2> /dev/null
  nft -f "$t/regole"
}
esci() {
  trap '' INT TERM HUP
  [ "$finito" = 1 ] || prima
  rm -rf "$t" "$d" /etc/.guasto08.*
}
trap esci EXIT

# metti <testo> <file>: con un mv, che è intero o non è avvenuto
metti() {
  local q
  q="$(mktemp /etc/.guasto08.XXXXXX)" || return 1
  printf '%s\n' "$1" > "$q" && chmod "$3" "$q" && mv -f "$q" "$2"
}
# chiedi <N>: la risposta del client, in $risposta
chiedi() {
  local i=0
  : > "$d/domanda.$1"
  until [ -s "$d/risposta.$1" ]; do
    i=$((i + 1)); [ "$i" -lt 90 ] || return 1
    sleep 1
  done
  risposta="$(cat "$d/risposta.$1")"
}
mkdir -m 700 "$d" || exit 4
chown "$SUDO_UID" "$d" || exit 4

if [ -e "$segno" ]; then
  systemctl stop ritorno.timer ritorno.service 2> /dev/null
  chattr -i "$conf" "$nuovo" 2> /dev/null
  metti "$finale" "$conf" 755 || exit 4
  metti "$finale" "$nuovo" 755 || exit 4
  rm -f "$pezzo"
fi
systemctl unmask nftables > /dev/null 2>&1
systemctl enable --now nftables > /dev/null 2>&1 9>&- || exit 4
nft -c -f "$conf" 2> /dev/null || exit 3
nft -f "$conf" || exit 4

chiedi 1 || exit 4
# «senza internet» conta solo se il router ci arriva: altrimenti non c'è
# internet nemmeno per lui, e le regole non c'entrano
case "$risposta" in
  *' senza internet')
    if timeout 5 bash -c ': < /dev/tcp/1.1.1.1/80' 2> /dev/null; then exit 25; fi
    risposta="${risposta%% *}" ;;
esac
case "$risposta" in
  aperto) ;;
  passo[4579]) exit "2${risposta#passo}" ;;
  indirizzo) exit 10 ;;
  nome) exit 11 ;;
  ssh) exit 13 ;;
  gestione) exit 14 ;;
  *) exit 12 ;;
esac

mkdir -p "${pezzo%/*}" || exit 4
metti "$quarantena" "$pezzo" 644 || exit 4
aggiunta="$(printf '\ninclude "%s"' "$pezzo")"
metti "$(cat "$conf")
$aggiunta" "$t/conf" 755 || exit 4
in_prova "$t/conf" > /dev/null 2>&1 || exit 4
nft -c -f "$t/conf" 2> /dev/null || exit 4
[ ! -e "$nuovo" ] || metti "$(cat "$t/conf")" "$nuovo" 755 || exit 4
metti "$(cat "$t/conf")" "$conf" 755 || exit 4
systemctl reload nftables || exit 4
chiedi 2 || exit 4
[ "${risposta%% *}" = scaduta ] || exit 4
# Dal router il server risponde: a fermare il client è solo il guasto
timeout 5 bash -c ': < /dev/tcp/192.168.20.20/80' 2> /dev/null || exit 4
: > "$segno" || exit 4
finito=1
FINE

# La prova dal client, senza root: tutte le righe di prove.sh, perché lo
# studente ne deve vedere cambiare una sola. Risponde con una parola; alla
# prima riga che non è quella della lezione, dice il passo da finire. I
# nomi li chiede al router, e non solo a getent, che ha una cache. Alla
# porta 67 il server DHCP non risponde: un errore vuol dire che la regola
# manca. «scaduta» è il codice 28 di curl senza essersi collegato.
# shellcheck disable=SC2016
prova='export LC_ALL=C
fine() { echo "$1"; exit; }
porta() {
  case "$(ncat -z -v -w 5 "$1" "$2" 2>&1 < /dev/null)" in
    *Connected*) echo si ;; *"No route"* | *refused*) echo no ;; *) echo altro ;;
  esac
}
eco() { ping -c 1 -W 3 "$1" > /dev/null 2>&1; }
nome=sito.filiale.internal
ip -4 -br addr show enp0s9 2> /dev/null | grep -qw "192\.168\.10\.10/24" || fine indirizzo
for come in +notcp +tcp; do
  dig @192.168.10.1 "$come" +short +tries=2 +time=3 "$nome" | grep -qx 192.168.20.20 || fine nome
done
[ "$(getent ahostsv4 "$nome" | awk "NR == 1 { print \$1 }")" = 192.168.20.20 ] || fine nome
for i in 1 2; do
  case "$({ echo; sleep 2; } | ncat -v -u 192.168.10.1 67 2>&1)" in
    *"No route"* | *refused*) fine passo4 ;;
  esac
done
eco 192.168.10.1 || fine passo4
[ "$(porta 192.168.20.20 22)" = si ] || fine ssh
eco 192.168.20.20 || fine passo5
[ "$(porta 192.168.20.20 8080)" = no ] || fine passo7
[ "$(porta 192.168.10.1 22)" = no ] || fine passo7
[ "$(porta 192.168.56.20 80)" != si ] || fine passo9
if eco 1.1.1.1 && [ "$(porta 1.1.1.1 80)" = si ]; then rete=; else rete=" senza internet"; fi
c="$(curl -s -m 5 -o /dev/null -w "%{time_connect}" "http://$nome/")" && fine "aperto$rete"
case "$?/$c" in 28/0.000000) fine "scaduta$rete" ;; *) fine altro ;; esac'

# Due connessioni, che restano aperte sui socket $tmp/r e $tmp/c: la
# password di ogni macchina si chiede una volta, e un Ctrl+C, che chiude il
# comando nel router, si distingue da una connessione mai nata: ssh esce
# con 255 in tutti e due i casi.
tmp="$(mktemp -d /tmp/rete08.XXXXXX)"
comuni=(-q -o ConnectTimeout=5 -o ControlMaster=auto -o ControlPersist=300)
router=("${comuni[@]}" -o "ControlPath=$tmp/r" "$UTENTE@$GESTIONE_RETE.$ROUTER_ID")
client=("${comuni[@]}" -o "ControlPath=$tmp/c" "$UTENTE@$GESTIONE_RETE.$CLIENT_ID")
spia=
pulisci() {
  if [[ -n "$spia" ]]; then kill "$spia" 2> /dev/null || true; fi
  ssh -O exit "${router[@]}" > /dev/null 2>&1 || true
  ssh -O exit "${client[@]}" > /dev/null 2>&1 || true
  rm -rf "$tmp"
}
interrotto() {
  echo "Interrotto: il guasto non è pronto, rilancia." >&2
  exit 130
}
trap pulisci EXIT
trap interrotto INT TERM HUP

if ! ssh "${client[@]}" true; then
  echo "SSH non entra in $CLIENT dalla rete di gestione: controlla con make rete-stato e con ssh $UTENTE@$GESTIONE_RETE.$CLIENT_ID, poi rilancia." >&2
  exit 1
fi

# Chi risponde alle domande del router, mentre il programma gira: aspetta
# la domanda, prova dal client, e controlla che nel router si entri ancora
# dalla rete di gestione con una connessione nuova.
numero="$$$RANDOM"
rispondi() {
  local n r
  until ssh -O check "${router[@]}"; do sleep 1; done
  for n in 1 2; do
    # shellcheck disable=SC2029  # si espande qui: è già il testo per il router
    ssh "${router[@]}" "i=0; until [ -e /run/guasto08.$numero/domanda.$n ]; do
      i=\$((i + 1)); [ \$i -lt 300 ] || exit 1; sleep 1; done" || return
    # shellcheck disable=SC2029
    r="$(ssh "${client[@]}" "$prova")" || r=altro
    [[ -n "$(ssh-keyscan -T 5 -t ed25519 "$GESTIONE_RETE.$ROUTER_ID" 2> /dev/null)" ]] || r=gestione
    # shellcheck disable=SC2029
    ssh "${router[@]}" "echo ${r:-altro} > /run/guasto08.$numero/risposta.$n" || return
  done
}
rispondi < /dev/null > /dev/null 2>&1 &
spia=$!

# -t: un terminale per la password di sudo; -q: niente «Connection closed».
# sudo scrive nel registro del router il comando che lancia, per intero: il
# programma ci va in base64, o «journalctl» lo mostrerebbe con i commenti
rc=0
ssh -t "${router[@]}" \
  "sudo -p 'Password di %p per sudo: ' bash -c 'eval \"\$(base64 -d <<< \"\$0\")\"' $(printf '%s' "$programma" | base64 | tr -d '\n') $numero" || rc=$?
if (( rc == 255 )) && ssh -O check "${router[@]}" > /dev/null 2>&1; then
  rc=130
fi
da_capo="riparti dall'inizio della lezione 08, con NOME=inizio-08 make rete-ripristina a VM spente"
case "$rc" in
  0)
    echo "Lezione 08: guasto pronto." ;;
  130)
    interrotto ;;
  3)
    echo "Il guasto non è pronto: le regole salvate su $ROUTER non chiudono ancora ciò che entra nel router. Finisci il passo 4, poi i passi dopo, e rilancia." >&2
    exit 1 ;;
  5)
    echo "Il guasto non è pronto: le regole salvate su $ROUTER non chiudono ancora ciò che attraversa il router. Finisci il passo 5, poi i passi dopo, e rilancia." >&2
    exit 1 ;;
  6)
    echo "Il guasto non è pronto: su $ROUTER un passo è rimasto a metà. O c'è una prova di regole in corso, e allora chiudila con sudo regole tieni o aspetta che scada; oppure /etc/nftables.nuovo non è uguale a /etc/nftables.conf: finisci il passo, poi rilancia." >&2
    exit 1 ;;
  7)
    echo "Il guasto non è pronto: $ROUTER non ha gli indirizzi o l'inoltro delle lezioni 03 e 04. Se si sta avviando aspetta un minuto e rilancia; altrimenti $da_capo." >&2
    exit 1 ;;
  8)
    echo "Un altro lancio è ancora in corso: aspetta che finisca. Se non ha detto «guasto pronto», rilancia." >&2
    exit 1 ;;
  10)
    echo "Il guasto non è pronto: $CLIENT non ha 192.168.10.10 dal DHCP. Se si sta avviando aspetta un minuto e rilancia; altrimenti ricontrolla l'ultima prova del passo 4, poi rilancia." >&2
    exit 1 ;;
  11)
    echo "Il guasto non è pronto: $CLIENT non risolve sito.filiale.internal in 192.168.20.20. Se $ROUTER si sta avviando aspetta un minuto e rilancia; altrimenti ricontrolla il passo 4, poi rilancia." >&2
    exit 1 ;;
  12)
    echo "Il guasto non è pronto: da $CLIENT il sito non si apre già adesso. Se $SERVER si sta avviando aspetta un minuto e rilancia; altrimenti rifai le prove dei passi 5 e 9, e finisci quello che non torna, poi rilancia." >&2
    exit 1 ;;
  13)
    echo "Il guasto non è pronto: da $CLIENT non si apre la porta 22 di $SERVER. Se $SERVER si sta avviando aspetta un minuto e rilancia; altrimenti finisci il passo 6 o il passo 9, poi rilancia." >&2
    exit 1 ;;
  14)
    echo "Il guasto non è pronto: con le regole salvate non si entrerebbe più in $ROUTER dalla rete di gestione. Ho rimesso tutto com'era: ricontrolla la prima regola del passo 4, poi rilancia." >&2
    exit 1 ;;
  24 | 25 | 27 | 29)
    echo "Il guasto non è pronto: da $CLIENT un esito non è ancora quello della fine della lezione. Se una macchina si sta avviando aspetta un minuto e rilancia; altrimenti rifai le prove del passo $((rc - 20)), finiscilo, poi rilancia." >&2
    exit 1 ;;
  255)
    echo "SSH non entra in $ROUTER dalla rete di gestione: controlla con make rete-stato e con ssh $UTENTE@$GESTIONE_RETE.$ROUTER_ID, poi rilancia." >&2
    exit 1 ;;
  *)
    echo "Il guasto non è pronto (codice $rc): se la password era sbagliata, rilancia." >&2
    exit 1 ;;
esac
