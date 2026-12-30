#!/usr/bin/env bash
set -euo pipefail

# Guasto della lezione 06. È la soluzione: non leggerlo prima di aver
# trovato il guasto.
#
# Sul server NetworkManager ha smesso di scrivere /etc/resolv.conf:
# /etc/NetworkManager/conf.d/90-dns.conf dice dns=none, e un collega ha
# scritto il file a mano con un DNS pubblico, 1.1.1.1. I nomi di internet
# si risolvono, quelli della filiale no: 1.1.1.1 risponde NXDOMAIN. Il
# profilo ha ancora il DNS giusto, e nmcli lo mostra, ma non lo usa
# nessuno: rifare «nmcli connection modify … ipv4.dns» non cambia niente.
# Si ripara togliendo dns=none (o scrivendo dns=default) e facendo
# rileggere la configurazione a NetworkManager: systemctl reload o
# restart NetworkManager, oppure un riavvio. Una riga in /etc/hosts
# ripara un nome solo; correggere a mano /etc/resolv.conf li ripara
# tutti, ma da lì in poi il DNS del profilo resta lettera morta.
#
# Come nelle lezioni 02 e 03, lo script entra nel server dalla rete di
# gestione e usa sudo, che chiede la password dell'utente.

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

# Il programma che gira da root nel server. Il server si riconosce dalla
# scheda e dall'indirizzo, non dal nome del profilo né della macchina.
# Prima toglie ogni traccia di un giro precedente, riparazione compresa:
# dns= e rc-manager= ovunque siano scritti, i nomi della filiale in
# /etc/hosts, un /etc/resolv.conf scritto a mano o bloccato con chattr.
# Da lì i nomi devono risolversi come alla fine della lezione. Se non
# succede tutto torna com'era, e il codice dice cosa manca:
#   3: il server non ha il gateway della lezione, o il suo DNS non è
#      quello del passo 5
#   5: il sito non risponde neanche con l'indirizzo
#   6: il DNS del router non risponde o non ha i nomi
#   7: il server non ha 192.168.20.20: è rimasto a metà del passo 7
#   8: un altro lancio è in corso
# Solo dopo mette il guasto, e guarda che ci sia per intero: il nome non
# si deve risolvere, l'indirizzo sì, e NetworkManager deve aver davvero
# smesso di scrivere il file, o alla prima riattivazione del profilo il
# guasto si riparerebbe da solo. All'uscita con un errore, o con Ctrl+C,
# tornano i file di prima.
IFS= read -r -d '' programma << 'FINE' || true
export LC_ALL=C
# Dalla prima riga: nmcli, interrotto, esce con un errore suo, che
# altrimenti sembrerebbe una configurazione sbagliata
trap 'exit 130' INT TERM HUP
nm=/etc/NetworkManager
sito=sito.filiale.internal
# Il lucchetto sparisce con il processo, comunque finisca
exec 9> /run/guasto06.lock || exit 4
flock -n 9 || exit 8
p="$(nmcli -g GENERAL.CONNECTION device show enp0s9 2> /dev/null)"
[ -n "$p" ] || exit 3
nmcli -g ipv4.addresses connection show "$p" | tr -d ' ' | tr ',' '\n' \
  | grep -qx '192.168.20.20/24' || exit 7
[ "$(nmcli -g ipv4.gateway connection show "$p")" = 192.168.20.1 ] || exit 3
curl -s -m 5 http://192.168.20.20/ > /dev/null || exit 5
dig +short +tries=2 +time=3 @192.168.20.1 "$sito" 2> /dev/null \
  | grep -qx '192.168.20.20' || exit 6

t="$(mktemp -d)" || exit 4
finito=0
# metti <file nuovo> <file vero>: con un mv, che è intero o non è avvenuto.
# Se la scrittura o il mv falliscono lo dice il codice, e solo lui: il
# messaggio di mv farebbe vedere il file
metti() {
  local q
  q="$(mktemp "${2%/*}/.guasto06.XXXXXX" 2> /dev/null)" || return 1
  {
    if [ -e "$2" ]; then cp -p "$2" "$q"; else chmod 644 "$q"; fi \
      && cat "$1" > "$q" && mv -f "$q" "$2" || { rm -f "$q"; return 1; }
    restorecon "$2" || true
  } 2> /dev/null
}
# prima: i file com'erano. Quelli di conf.d nati dopo si tolgono
prima() {
  local f
  chattr -i /etc/resolv.conf 2> /dev/null
  for f in "$nm"/conf.d/*.conf; do
    [ -e "$t/conf.d/${f##*/}" ] || rm -f "$f"
  done
  for f in "$t"/conf.d/*.conf; do
    [ -e "$f" ] && metti "$f" "$nm/conf.d/${f##*/}"
  done
  metti "$t/NetworkManager.conf" "$nm/NetworkManager.conf"
  metti "$t/hosts" /etc/hosts
  systemctl reload NetworkManager 2> /dev/null
  rm -f /etc/resolv.conf
  cp -a "$t/resolv.conf" /etc/resolv.conf
}
esci() {
  trap '' INT TERM HUP
  [ "$finito" = 1 ] || prima
  rm -rf "$t" /etc/.guasto06.* "$nm"/.guasto06.* "$nm"/conf.d/.guasto06.*
}
cp -a "$nm/NetworkManager.conf" "$nm/conf.d" /etc/hosts "$t/" || exit 4
cp -a /etc/resolv.conf "$t/" 2> /dev/null || : > "$t/resolv.conf"
trap esci EXIT

chattr -i /etc/resolv.conf /etc/hosts "$nm/NetworkManager.conf" \
  "$nm"/conf.d/*.conf 2> /dev/null
for f in "$nm/NetworkManager.conf" "$nm"/conf.d/*.conf; do
  [ -f "$f" ] || continue
  grep -qE '^[[:space:]]*(dns|rc-manager)[[:space:]]*=' "$f" || continue
  sed -E '/^[[:space:]]*(dns|rc-manager)[[:space:]]*=/d' "$f" > "$t/n" || exit 4
  metti "$t/n" "$f" || exit 4
done
if grep -q 'filiale\.internal' /etc/hosts; then
  grep -v 'filiale\.internal' /etc/hosts > "$t/n"
  metti "$t/n" /etc/hosts || exit 4
fi
rm -f /etc/resolv.conf
systemctl reload NetworkManager || exit 4
i=0
until grep -q '^nameserver' /etc/resolv.conf 2> /dev/null; do
  i=$((i + 1)); [ "$i" -lt 10 ] || exit 3
  sleep 1
done
getent hosts "$sito" | grep -q '^192\.168\.20\.20 ' || exit 3

printf '[main]\ndns=none\n' > "$t/n"
metti "$t/n" "$nm/conf.d/90-dns.conf" || exit 4
systemctl reload NetworkManager || exit 4
sleep 1
printf 'nameserver 1.1.1.1\n' > "$t/n"
metti "$t/n" /etc/resolv.conf || exit 4
if getent hosts "$sito" > /dev/null; then exit 4; fi
curl -s -m 5 http://192.168.20.20/ > /dev/null || exit 4
grep -qx 'nameserver 1.1.1.1' /etc/resolv.conf || exit 4
busctl get-property org.freedesktop.NetworkManager \
  /org/freedesktop/NetworkManager/DnsManager \
  org.freedesktop.NetworkManager.DnsManager Mode | grep -q '"none"' || exit 4
finito=1
FINE

# -t: un terminale per la password di sudo; -q: niente «Connection closed».
# La connessione resta aperta sul socket $tmp/s, solo per distinguere un
# Ctrl+C, che chiude il comando nel server, da una connessione mai nata:
# ssh esce con 255 in tutti e due i casi.
tmp="$(mktemp -d /tmp/rete06.XXXXXX)"
connessione=(-q -o ConnectTimeout=5 -o ControlMaster=auto -o "ControlPath=$tmp/s"
  -o ControlPersist=60 "$UTENTE@$GESTIONE_RETE.$SERVER_ID")
pulisci() {
  ssh -O exit "${connessione[@]}" > /dev/null 2>&1 || true
  rm -rf "$tmp"
}
trap pulisci EXIT
trap 'exit 130' INT TERM HUP

# sudo scrive nel registro del server il comando che lancia, per intero: il
# programma ci va in base64, o «journalctl» lo mostrerebbe con i commenti
rc=0
ssh -t "${connessione[@]}" \
  "sudo -p 'Password di %p per sudo: ' bash -c 'eval \"\$(base64 -d <<< \"\$0\")\"' $(printf '%s' "$programma" | base64 | tr -d '\n')" || rc=$?
if (( rc == 255 )) && ssh -O check "${connessione[@]}" > /dev/null 2>&1; then
  rc=130
fi
case "$rc" in
  0)
    echo "Lezione 06: guasto pronto." ;;
  130)
    echo "Interrotto: il guasto non è pronto, rilancia." >&2
    exit 130 ;;
  3)
    echo "Il guasto non è pronto: $SERVER non è come alla fine della lezione 06. Rifai il riquadro della Rocky al passo 5, poi rilancia." >&2
    exit 1 ;;
  7)
    echo "Il guasto non è pronto: $SERVER non ha l'indirizzo della fine del passo 7. Rifai «Con metodo», al passo 7, poi rilancia." >&2
    exit 1 ;;
  8)
    echo "Un altro lancio è ancora in corso: aspetta che finisca. Se non ha detto «guasto pronto», rilancia." >&2
    exit 1 ;;
  5)
    echo "Il guasto non è pronto: il sito non risponde neanche con l'indirizzo. Se le VM si stanno avviando aspetta un minuto e rilancia; altrimenti rifai «Il sito», in «Prima di cominciare», poi rilancia." >&2
    exit 1 ;;
  6)
    echo "Il guasto non è pronto: $ROUTER non risponde con i nomi della filiale. Se si sta avviando aspetta un minuto e rilancia; altrimenti rifai i passi 3 e 4, poi rilancia." >&2
    exit 1 ;;
  255)
    echo "SSH non entra dalla rete di gestione: controlla con make rete-stato e con ssh $UTENTE@$GESTIONE_RETE.$SERVER_ID, poi rilancia." >&2
    exit 1 ;;
  *)
    echo "Il guasto non è pronto (codice $rc): se la password era sbagliata, rilancia." >&2
    exit 1 ;;
esac
