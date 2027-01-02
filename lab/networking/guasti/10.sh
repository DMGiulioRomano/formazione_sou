#!/usr/bin/env bash
set -euo pipefail

# Guasto della lezione 10. È la soluzione: non leggerlo prima di aver
# trovato il guasto.
#
# Il router continua ad annunciarsi sulla lan con il suo prefisso, ma con
# «router lifetime 0»: dà gli indirizzi e non si offre più come uscita.
# L'ha deciso una riga di dnsmasq, ra-param=enp0s9,0,0, in un file nuovo,
# /etc/dnsmasq.d/linea.conf: un collega l'ha messa perché la linea IPv6
# del gestore non c'è ancora, ed è ciò che la RFC 7084 (ULA-5, L-4) chiede
# a un router di casa in quel caso. Ma quella rotta era anche la strada
# per srv. I client tengono l'indirizzo, perdono la rotta predefinita
# appena arriva l'annuncio, e in IPv6 parlano solo con la loro rete. In
# IPv4 non cambia niente, e sulla Rocky nemmeno: l'annuncio su srv è
# quello di prima.
# Si ripara sul router, togliendo la riga o scrivendo una durata diversa
# da zero, e riavviando dnsmasq. Una rotta messa a mano sul client dura
# fino al riavvio; scritta nel suo file resta, ma ripara una macchina
# sola: gli altri PC della lan restano senza.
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
# La configurazione di dnsmasq torna prima a uno stato noto: la lezione
# non scrive mai ra-param, quindi si toglie ovunque, riparazioni comprese,
# insieme al file del guasto. Il resto è dello studente e resta com'è:
# prefisso, nomi dei file e forma delle righe non contano, contano gli
# esiti visti dal client. Poi, in ordine: chiede al client se il sito si
# apre in IPv6 e se la sua rotta predefinita viene da un annuncio; mette
# il guasto, controllato prima su una copia; chiede al client se il
# sintomo è quello. «Chiedere» vuol dire creare il file $d/domanda.N e
# aspettare $d/risposta.N, che scrive lo script dal Mac. Se una risposta
# non è quella giusta, o non arriva, o si preme Ctrl+C, tornano i file di
# prima. I codici:
#    3: il router non ha le sue reti, o dnsmasq non gira
#    5: manca un pezzo del passo 5: gli indirizzi, l'inoltro o gli annunci
#    6: c'è una prova di regole in corso
#    8: un altro lancio è in corso
#   10: il client non ha il suo indirizzo IPv4
#   14: il client non scambia messaggi con il router in IPv6: passo 4
#   15: il client non ha l'indirizzo o la rotta dall'annuncio: passo 5
#   16: il nome del sito non ha un indirizzo IPv6, o il server non
#       risponde al ping: passo 6
#   17: il sito non si apre in IPv6: passo 7
#   18: in IPv4 il sito non si apre
#   19: la rotta predefinita IPv6 del client non viene dall'annuncio
#   20: il router è aperto a chi sta nella lan: le regole non sono quelle
#       della fine della lezione
IFS= read -r -d '' programma << 'FINE' || true
export LC_ALL=C
trap 'exit 130' INT TERM HUP
d=/run/guasto10.$1
pezzo=/etc/dnsmasq.d/linea.conf
# Il lucchetto sparisce con il processo, comunque finisca
exec 9> /run/guasto10.lock || exit 4
flock -n 9 || exit 8

ip -4 -br addr show enp0s9 2> /dev/null | grep -qw '192\.168\.10\.1/24' || exit 3
ip -4 -br addr show enp0s10 2> /dev/null | grep -qw '192\.168\.20\.1/24' || exit 3
if systemctl is-active --quiet ritorno.timer || systemctl is-active --quiet ritorno.service; then exit 6; fi
for s in enp0s9 enp0s10; do
  ip -6 -br addr show "$s" scope global 2> /dev/null | grep -qi ' f[cd]' || exit 5
done
[ "$(cat /proc/sys/net/ipv6/conf/all/forwarding)" = 1 ] || exit 5

t="$(mktemp -d)" || exit 4
finito=0
mkdir "$t/prima" "$t/dopo" || exit 4
cp -a /etc/dnsmasq.conf /etc/dnsmasq.d "$t/prima/" || exit 4
cp -a "$t/prima/." "$t/dopo/" || exit 4
# metti <prima|dopo>: solo i file diversi, ognuno con un mv, che è
# intero o non è avvenuto; quelli che lì non ci sono si tolgono
metti() {
  local n vero p
  for n in /etc/dnsmasq.d/*; do
    [ -e "$t/$1/dnsmasq.d/${n##*/}" ] || rm -f "$n"
  done
  (cd "$t/$1" && find dnsmasq.conf dnsmasq.d -type f) | while IFS= read -r n; do
    vero="$(readlink -f "/etc/$n")" || return 1
    if cmp -s "$t/$1/$n" "$vero"; then continue; fi
    p="$(mktemp /etc/.guasto10.XXXXXX)" \
      && { [ ! -e "$vero" ] || cp -p "$vero" "$p"; } \
      && cat "$t/$1/$n" > "$p" && chmod 644 "$p" && mv -f "$p" "$vero" || return 1
  done
}
esci() {
  trap '' INT TERM HUP
  if [ "$finito" != 1 ]; then
    metti prima
    systemctl restart dnsmasq 2> /dev/null 9>&-
  fi
  rm -rf "$t" "$d" /etc/.guasto10.*
}
trap esci EXIT
# chiedi <N>: la risposta del client, in $risposta
chiedi() {
  local i=0
  : > "$d/domanda.$1"
  until [ -s "$d/risposta.$1" ]; do
    i=$((i + 1)); [ "$i" -lt 120 ] || return 1
    sleep 1
  done
  risposta="$(cat "$d/risposta.$1")"
}
# prova_file <prima|dopo>: dnsmasq legge la copia, non i file veri
prova_file() {
  dnsmasq --test -C "$t/$1/dnsmasq.conf" \
    -7 "$t/$1/dnsmasq.d,.dpkg-dist,.dpkg-old,.dpkg-new" > /dev/null 2>&1
}
mkdir -m 700 "$d" || exit 4
chown "$SUDO_UID" "$d" || exit 4

rm -f "$t/dopo/dnsmasq.d/${pezzo##*/}"
for f in "$t"/dopo/dnsmasq.d/* "$t/dopo/dnsmasq.conf"; do
  if [ -f "$f" ]; then sed -i -E '/^[[:space:]]*ra-param[[:space:]]*=/d' "$f" || exit 4; fi
done
prova_file dopo || exit 5
metti dopo || exit 4
systemctl enable dnsmasq > /dev/null 2>&1 9>&-
systemctl restart dnsmasq 2> /dev/null 9>&- || exit 3

chiedi 1 || exit 4
case "$risposta" in
  aperto) ;;
  passo[4567]) exit "1${risposta#passo}" ;;
  indirizzo) exit 10 ;;
  ipv4) exit 18 ;;
  rotta) exit 19 ;;
  regole) exit 20 ;;
  *) exit 4 ;;
esac

printf '%s\n' "# Linea IPv6 del gestore: non ancora attiva" \
  "ra-param=enp0s9,0,0" > "$t/dopo/dnsmasq.d/${pezzo##*/}" || exit 4
prova_file dopo || exit 4
metti dopo || exit 4
systemctl restart dnsmasq 2> /dev/null 9>&- || exit 4
chiedi 2 || exit 4
[ "$risposta" = guasto ] || exit 5
finito=1
FINE

# La prova dal client, senza root. Alla prima domanda dice «aperto», o il
# passo da finire; alla seconda «guasto» se il sintomo è quello della
# lezione: l'indirizzo c'è ancora, il router risponde, in IPv4 il sito si
# apre e in IPv6 no, e subito. I nomi li chiede al router, che non ha
# cache. L'annuncio arriva quando dnsmasq riparte: gli si dà un minuto.
# shellcheck disable=SC2016
prova='export LC_ALL=C
fine() { echo "$1"; exit; }
nome=sito.filiale.internal
ula() { ip -6 -o addr show dev enp0s9 scope global | grep -q " f[cd].* dynamic"; }
rotta() { ip -6 route show default | grep -q "proto ra"; }
aspetta() { i=0; until "$@"; do i=$((i + 1)); [ "$i" -lt 45 ] || return 1; sleep 1; done; }
eco() { ping -6 -c 2 -W 3 "$1" > /dev/null 2>&1; }
senza() { ! ip -6 route show default | grep -q .; }
ip -4 -br addr show enp0s9 2> /dev/null | grep -qw "192\.168\.10\.10/24" || fine indirizzo
curl -4 -s -m 5 -o /dev/null "http://$nome/" || fine ipv4
if [ "$1" = 1 ]; then
  aspetta ula || fine passo5
  aspetta rotta || fine passo5
  [ "$(ip -6 route show default | grep -vc "proto ra\|^[[:space:]]")" = 0 ] || fine rotta
  r="$(ip -6 route show default | sed -n "s/.*via \(fe80[^ ]*\).*/\1/p" | head -n 1)%enp0s9"
  eco "$r" || fine passo4
  a="$(dig @192.168.10.1 +short +tries=2 +time=3 AAAA "$nome" | grep : | head -n 1)"
  [ -n "$a" ] || fine passo6
  eco "$a" || fine passo6
  curl -6 -s -m 5 -o /dev/null "http://$nome/" || fine passo7
  if ncat -z -w 3 "$r" 22 < /dev/null 2> /dev/null; then fine regole; fi
  fine aperto
fi
aspetta senza || fine altro
ula || fine altro
curl -6 -s -m 5 -o /dev/null "http://$nome/" && fine altro
[ "$?" = 7 ] || fine altro
fine guasto'

# Due connessioni, che restano aperte sui socket $tmp/r e $tmp/c: la
# password di ogni macchina si chiede una volta, e un Ctrl+C, che chiude il
# comando nel router, si distingue da una connessione mai nata: ssh esce
# con 255 in tutti e due i casi.
tmp="$(mktemp -d /tmp/rete10.XXXXXX)"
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
  echo "SSH non entra in $CLIENT dalla rete di gestione. Se si sta avviando aspetta un minuto e rilancia; altrimenti controlla con make rete-stato e con ssh $UTENTE@$GESTIONE_RETE.$CLIENT_ID, poi rilancia." >&2
  exit 1
fi

# Chi risponde alle domande del router, mentre il programma gira: aspetta
# la domanda e prova dal client
numero="$$$RANDOM"
rispondi() {
  local n r
  until ssh -O check "${router[@]}"; do sleep 1; done
  for n in 1 2; do
    # shellcheck disable=SC2029  # si espande qui: è già il testo per il router
    ssh "${router[@]}" "i=0; until [ -e /run/guasto10.$numero/domanda.$n ]; do
      i=\$((i + 1)); [ \$i -lt 300 ] || exit 1; sleep 1; done" || return
    # shellcheck disable=SC2029
    r="$(ssh "${client[@]}" "set -- $n; $prova")" || r=altro
    # shellcheck disable=SC2029
    ssh "${router[@]}" "echo ${r:-altro} > /run/guasto10.$numero/risposta.$n" || return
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
da_capo="riparti dall'inizio della lezione 10, con NOME=inizio-10 make rete-ripristina a VM spente"
case "$rc" in
  0)
    echo "Lezione 10: guasto pronto." ;;
  130)
    interrotto ;;
  3)
    echo "Il guasto non è pronto: $ROUTER non ha gli indirizzi o i servizi delle lezioni 03-06. Se si sta avviando aspetta un minuto e rilancia; altrimenti $da_capo." >&2
    exit 1 ;;
  5 | 15)
    echo "Il guasto non è pronto: il passo 5 non è finito. Se una macchina si sta avviando aspetta un minuto e rilancia; altrimenti rifai il passo 5, poi rilancia." >&2
    exit 1 ;;
  6)
    echo "Il guasto non è pronto: su $ROUTER c'è una prova di regole in corso. Chiudila con sudo regole tieni, o aspetta che scada, poi rilancia." >&2
    exit 1 ;;
  8)
    echo "Un altro lancio è ancora in corso: aspetta che finisca. Se non ha detto «guasto pronto», rilancia." >&2
    exit 1 ;;
  10 | 18)
    echo "Il guasto non è pronto: da $CLIENT il sito non si apre nemmeno in IPv4. Se una macchina si sta avviando aspetta un minuto e rilancia; altrimenti $da_capo." >&2
    exit 1 ;;
  14 | 16 | 17)
    echo "Il guasto non è pronto: da $CLIENT un esito non è ancora quello della fine della lezione. Se una macchina si sta avviando aspetta un minuto e rilancia; altrimenti rifai le prove del passo $((rc - 10)), finiscilo, poi rilancia." >&2
    exit 1 ;;
  19)
    echo "Il guasto non è pronto: $CLIENT ha in IPv6 una configurazione che la lezione non ha scritto. Riscrivi il file di enp0s9 come nella lezione 05, riavvia $CLIENT, poi rilancia." >&2
    exit 1 ;;
  20)
    echo "Il guasto non è pronto: le regole di $ROUTER non sono quelle della fine della lezione. Rimetti in /etc/nftables.nuovo lo «Stato finale» della 08 con le righe dei passi 4 e 6, salvale con regole prova e regole tieni, poi rilancia." >&2
    exit 1 ;;
  255)
    echo "SSH non entra in $ROUTER dalla rete di gestione. Se si sta avviando aspetta un minuto e rilancia; altrimenti controlla con make rete-stato e con ssh $UTENTE@$GESTIONE_RETE.$ROUTER_ID, poi rilancia." >&2
    exit 1 ;;
  *)
    echo "Il guasto non è pronto (codice $rc): se la password era sbagliata, rilancia." >&2
    exit 1 ;;
esac
