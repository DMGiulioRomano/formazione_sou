#!/usr/bin/env bash
set -euo pipefail

# Guasto della lezione 07. È la soluzione: non leggerlo prima di aver
# trovato il guasto.
#
# Sul server una copia di prova del sito, sito-prova.service, ascolta su
# 127.0.0.1:80. È accesa all'avvio e parte prima di sito.service, che
# vuole la porta 80 di tutti gli indirizzi, la trova presa e muore con
# «Address already in use». Il file di sito.service è giusto. Sul server
# http://127.0.0.1/ dà la pagina, dalla copia; da fuori l'indirizzo del
# server non ha nessuno in ascolto e la connessione è rifiutata.
# Si ripara togliendo la porta 80 alla copia (disable --now, il file
# cancellato, oppure un'altra porta) e avviando sito. Uccidere il
# processo della copia dura fino al riavvio; dare 0.0.0.0 alla copia fa
# tornare la pagina, ma a servirla non è sito.
#
# Come nelle lezioni 02, 03 e 06, lo script entra nel server dalla rete
# di gestione e usa sudo, che chiede la password dell'utente.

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
# scheda e dall'indirizzo, non dal nome.
# Prima riporta il sito com'era alla fine della lezione 06: toglie la
# copia, in qualunque modo sia stata riparata, riscrive sito.service se
# qualcuno l'ha cambiato, libera la porta 80 e aspetta la pagina
# sull'indirizzo del server. Se non ci riesce tutto torna com'era, e il
# codice dice cosa manca:
#   3: sito.service non c'è, o non è quello della lezione 06
#   5: il firewall è spento, o non lascia passare il web
#   6: il router non risponde al server con i nomi della lezione 06: è
#      spento, oppure ha ancora la rotta di prova dei passi 6 e 7, e
#      allora dal client la connessione scade invece di essere rifiutata
#   7: il server non ha 192.168.20.20, o il gateway della lezione 03
#   8: un altro lancio è in corso
# Solo dopo mette il guasto, e guarda che ci sia per intero: in locale la
# pagina esce, sull'indirizzo del server la connessione è rifiutata, la
# porta 80 è della copia, sito è fermo. Le due unità sono accese
# all'avvio, quindi un riavvio dà lo stesso risultato. All'uscita con un
# errore, o con Ctrl+C, tornano i file e i servizi di prima.
IFS= read -r -d '' programma << 'FINE' || true
export LC_ALL=C
trap 'exit 130' INT TERM HUP
d=/etc/systemd/system
c=sito-prova.service
ip=192.168.20.20
# Il lucchetto sparisce con il processo, comunque finisca. I programmi
# lanciati da qui non devono ereditarlo: 9>&-
exec 9> /run/guasto07.lock || exit 4
flock -n 9 || exit 8

ip -4 -br addr show enp0s9 2> /dev/null | grep -qw "$ip/24" || exit 7
ip route show default | grep -q 'via 192\.168\.20\.1 dev enp0s9' || exit 7
[ -f "$d/sito.service" ] || [ -L "$d/sito.service" ] || exit 3
[ -r /srv/sito/index.html ] || exit 3
systemctl is-active --quiet firewalld || exit 5
firewall-cmd -q --query-service=http || firewall-cmd -q --query-port=80/tcp || exit 5
dig +short +tries=2 +time=3 @192.168.20.1 sito.filiale.internal 2> /dev/null \
  | grep -qx "$ip" || exit 6

# Il file della lezione 06, riga per riga
sito06='[Unit]
Description=Sito della filiale
Wants=network-online.target
After=network-online.target

[Service]
ExecStart=/usr/bin/python3 -m http.server 80 --bind 0.0.0.0 --directory /srv/sito
DynamicUser=yes
AmbientCapabilities=CAP_NET_BIND_SERVICE

[Install]
WantedBy=multi-user.target'
# La copia: si controlla da sola (ExecStartPost), quindi per systemd è
# partita solo quando la porta è sua. Con Before=, a ogni avvio arriva
# prima lei.
copia='[Unit]
Description=Sito della filiale, copia di prova
Before=sito.service

[Service]
ExecStart=/usr/bin/python3 -m http.server 80 --bind 127.0.0.1 --directory /srv/sito
ExecStartPost=/usr/bin/curl -s -o /dev/null --retry 30 --retry-delay 1 --retry-connrefused http://127.0.0.1/
DynamicUser=yes
AmbientCapabilities=CAP_NET_BIND_SERVICE

[Install]
WantedBy=multi-user.target'
# Un sito diverso, per esempio in HTTPS, è di un'altra lezione: non si tocca
grep -qs 'http\.server' "$d/sito.service" || [ -L "$d/sito.service" ] || exit 3

t="$(mktemp -d)" || exit 4
finito=0
acceso() { systemctl is-active --quiet "$1" && echo "$1"; }
abilitato() { systemctl is-enabled --quiet "$1" 2> /dev/null && echo "$1"; }
# metti <testo> <file>: con un mv, che è intero o non è avvenuto
metti() {
  local q
  q="$(mktemp "$d/.guasto07.XXXXXX" 2> /dev/null)" || return 1
  { printf '%s\n' "$1" > "$q" && chmod 644 "$q" && mv -f "$q" "$2" \
      || { rm -f "$q"; return 1; }
    restorecon "$2" || true; } 2> /dev/null
}
togli() {
  chattr -i "$d/sito.service" "$d/$c" 2> /dev/null
  systemctl disable --now "$c" sito.service > /dev/null 2>&1
  systemctl unmask "$c" sito.service > /dev/null 2>&1
  rm -rf "$d/$c" "$d/$c.d" "$d/sito.service.d"
}
# prima: file e servizi com'erano
prima() {
  togli
  rm -f "$d/sito.service"
  # Uno per uno: con «cp -a .» la cartella prenderebbe permessi ed
  # etichetta SELinux di quella temporanea
  local f u
  for f in "$t"/file/*; do [ -e "$f" ] || [ -L "$f" ] || continue; cp -a "$f" "$d/"; done
  systemctl daemon-reload
  systemctl reset-failed "$c" sito.service 2> /dev/null
  for u in $abilitati; do systemctl enable "$u" > /dev/null 2>&1; done
  for u in $accesi; do systemctl start "$u" > /dev/null 2>&1; done
}
esci() {
  trap '' INT TERM HUP
  [ "$finito" = 1 ] || prima
  rm -rf "$t" "$d"/.guasto07.*
}
mkdir "$t/file" || exit 4
for f in sito.service sito.service.d "$c" "$c.d"; do
  [ -e "$d/$f" ] || [ -L "$d/$f" ] || continue
  cp -a "$d/$f" "$t/file/" || exit 4
done
accesi="$(acceso "$c"; acceso sito.service)"
abilitati="$(abilitato "$c"; abilitato sito.service)"
trap esci EXIT

# aspetta <secondi> <comando...>
aspetta() {
  local n=$1
  shift
  until "$@"; do
    n=$((n - 1)); [ "$n" -gt 0 ] || return 1
    sleep 1
  done
}
risponde() { curl -s -m 5 -o /dev/null "http://$1/"; }
# rifiutata: codice 7 di curl, connessione non riuscita
rifiutata() { local e=0; curl -s -m 5 -o /dev/null "http://$1/" || e=$?; [ "$e" = 7 ]; }
# di_chi: le unità dei processi in ascolto sulla porta 80, una per riga
di_chi() {
  ss -H -tlnp 'sport = :80' | grep -o 'pid=[0-9]*' | cut -d= -f2 | sort -u \
    | while read -r p; do ps -o unit= -p "$p"; done | sort -u
}
sola() { [ "$(di_chi)" = "$1" ]; }

togli
metti "$sito06" "$d/sito.service" || exit 4
systemctl daemon-reload || exit 4
# La porta 80 può averla un processo lanciato a mano, o un'altra unità
# nata per riparare
for u in $(di_chi); do
  case "$u" in
    *.scope) ;;
    *.service) systemctl disable --now "$u" > /dev/null 2>&1 ;;
  esac
done
fuser -s -k 80/tcp 2> /dev/null || ss -H -tlnp 'sport = :80' | grep -o 'pid=[0-9]*' \
  | cut -d= -f2 | sort -u | xargs -r kill 2> /dev/null
systemctl reset-failed sito.service 2> /dev/null
systemctl enable --now sito.service > /dev/null 2>&1 9>&- || exit 4
aspetta 40 risponde "$ip" || exit 3
sola sito.service || exit 4

systemctl stop sito.service || exit 4
metti "$copia" "$d/$c" || exit 4
systemctl daemon-reload || exit 4
systemctl enable --now "$c" > /dev/null 2>&1 9>&- || exit 4
# Come all'avvio: sito prova a partire, e la porta non c'è
systemctl start sito.service 9>&- || true
fermo() { systemctl is-failed --quiet sito.service; }
aspetta 40 fermo || exit 4
risponde 127.0.0.1 || exit 4
rifiutata "$ip" || exit 4
sola "$c" || exit 4
finito=1
FINE

# -t: un terminale per la password di sudo; -q: niente «Connection closed».
# La connessione resta aperta sul socket $tmp/s, solo per distinguere un
# Ctrl+C, che chiude il comando nel server, da una connessione mai nata:
# ssh esce con 255 in tutti e due i casi.
tmp="$(mktemp -d /tmp/rete07.XXXXXX)"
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
    echo "Lezione 07: guasto pronto." ;;
  130)
    echo "Interrotto: il guasto non è pronto, rilancia." >&2
    exit 130 ;;
  3)
    echo "Il guasto non è pronto: su $SERVER non c'è il sito della lezione 06. Rifai «Il sito», in «Prima di cominciare» della 06, poi rilancia." >&2
    exit 1 ;;
  5)
    echo "Il guasto non è pronto: il firewall di $SERVER non è come alla fine della lezione 06. Accendilo con sudo systemctl enable --now firewalld, rifai le due righe di firewall-cmd di «Il sito», in «Prima di cominciare» della 06, poi rilancia." >&2
    exit 1 ;;
  6)
    echo "Il guasto non è pronto: $ROUTER non risponde a $SERVER. Se si sta avviando aspetta un minuto e rilancia; se la lezione è ferma a metà del passo 6 o del 7, finiscilo e rilancia; altrimenti riparti dall'inizio della lezione 07, con NOME=inizio-07 make rete-ripristina a VM spente." >&2
    exit 1 ;;
  7)
    echo "Il guasto non è pronto: $SERVER non ha l'indirizzo o il gateway della lezione 06. Se si sta avviando aspetta un minuto e rilancia; altrimenti riparti dall'inizio della lezione 07, con NOME=inizio-07 make rete-ripristina a VM spente." >&2
    exit 1 ;;
  8)
    echo "Un altro lancio è ancora in corso: aspetta che finisca. Se non ha detto «guasto pronto», rilancia." >&2
    exit 1 ;;
  255)
    echo "SSH non entra dalla rete di gestione: controlla con make rete-stato e con ssh $UTENTE@$GESTIONE_RETE.$SERVER_ID, poi rilancia." >&2
    exit 1 ;;
  *)
    echo "Il guasto non è pronto (codice $rc): se la password era sbagliata, rilancia." >&2
    exit 1 ;;
esac
