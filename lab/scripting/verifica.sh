#!/usr/bin/env bash
# Correttore delle lezioni di scripting. Prova il comportamento dei tuoi script
# dall'esterno: non contiene soluzioni, solo casi di prova e risultati attesi.
#
#   ./verifica.sh 04        tutti i problemi della lezione 04
#   ./verifica.sh 04 2      solo il problema 2
#   ./verifica.sh a3 5      allenamenti, area a3, esercizio 5
#   ./verifica.sh stato     riepilogo di tutto ciò che hai già preparato
#
# Gli script girano in cartelle temporanee, con un tempo massimo e con guardie su
# rm e find che bloccano le cancellazioni fuori da lì. Le guardie intercettano solo
# i comandi cercati nel PATH: restano valide le cautele scritte nelle lezioni.
set -u

RADICE=$(cd "$(dirname "$0")" && pwd)
PALESTRA=${PALESTRA:-$RADICE/palestra}
LIMITE=${LIMITE:-20}
PASSATE=0
FALLITE=0
export LC_ALL=C

BASE=$(cd "$(mktemp -d)" && pwd -P)
GUARDIA=$BASE/guardia
TV=$BASE/lavoro
mkdir -p "$GUARDIA" "$TV"
trap 'chmod -R u+rwx "$BASE" 2>/dev/null; command rm -rf "$BASE"' EXIT
export TMPDIR=$TV

scrivi_guardie() {
    local vero_rm vero_find
    vero_rm=$(type -P rm)
    vero_find=$(type -P find)
    cat >"$GUARDIA/rm" <<EOF
#!/usr/bin/env bash
for a in "\$@"; do
    [[ \$a == -* ]] && continue
    [[ \$a == /* ]] && p=\$a || p=\$PWD/\$a
    if [[ \$p != "$BASE"/* ]]; then
        echo "GUARDIA: bloccato rm su \$p" >&2
        echo "\$p" >>"$BASE/bloccati"
        exit 99
    fi
done
exec "$vero_rm" "\$@"
EOF
    cat >"$GUARDIA/find" <<EOF
#!/usr/bin/env bash
pericoloso=0
for a in "\$@"; do
    case \$a in -delete | -exec | -execdir | -ok) pericoloso=1 ;; esac
done
if (( pericoloso )); then
    for a in "\$@"; do
        [[ \$a == -* ]] && break
        [[ \$a == /* ]] && p=\$a || p=\$PWD/\$a
        if [[ \$p != "$BASE"/* ]]; then
            echo "GUARDIA: bloccato find su \$p" >&2
            echo "\$p" >>"$BASE/bloccati"
            exit 99
        fi
    done
fi
exec "$vero_find" "\$@"
EOF
    chmod +x "$GUARDIA/rm" "$GUARDIA/find"
}

# ---- Strumenti di prova ----------------------------------------------------

passa() { PASSATE=$((PASSATE + 1)); printf '  ok    %s\n' "$1"; }
boccia() {
    FALLITE=$((FALLITE + 1))
    printf '  NO    %s\n' "$1"
    shift
    local r
    for r in "$@"; do printf '        %s\n' "$r"; done
}

# Lancia un comando riempiendo OUT, ERR e RC. INGRESSO indica il file da usare
# come standard input.
INGRESSO=/dev/null
lancia() {
    local e=$BASE/stderr
    : >"$e"
    OUT=$(PATH="$GUARDIA:$PATH" timeout "$LIMITE" "$@" 2>"$e" <"$INGRESSO")
    RC=$?
    ERR=$(cat "$e")
    if [[ -s $BASE/bloccati ]]; then
        boccia "cancellazione fuori dalla sandbox" "ha provato a cancellare: $(paste -sd' ' "$BASE/bloccati")" \
            "Fermati e rileggi lo script prima di rilanciarlo fuori dal correttore."
        command rm -f "$BASE/bloccati"
    fi
    if [[ $RC -eq 124 ]]; then
        ERR="$ERR (interrotto dopo ${LIMITE}s: ciclo infinito o attesa di un input?)"
    fi
}

# codice DESCRIZIONE CODICE_ATTESO COMANDO...
codice() {
    local d=$1 a=$2
    shift 2
    lancia "$@"
    if [[ $RC -eq $a ]]; then passa "$d"; else boccia "$d" "codice di uscita atteso $a, ottenuto $RC" "stderr: ${ERR:-(vuoto)}"; fi
}

# uscita DESCRIZIONE STDOUT_ATTESO COMANDO...
uscita() {
    local d=$1 a=$2
    shift 2
    lancia "$@"
    if [[ $OUT == "$a" ]]; then
        passa "$d"
    else
        boccia "$d" "--- atteso ---" "$a" "--- ottenuto (codice $RC) ---" "$OUT" "--- stderr ---" "${ERR:-(vuoto)}"
    fi
}

# vero DESCRIZIONE CONDIZIONE...   (la condizione gira senza guardie né limiti)
vero() {
    local d=$1
    shift
    if "$@"; then passa "$d"; else boccia "$d" "condizione non vera: $*"; fi
}

# trova il valore di una chiave "chiave: valore" nell'ultimo OUT
campo() { sed -n "s/^$1: //p" <<<"$OUT"; }

corrisponde() { [[ $1 =~ $2 ]]; }

tmp() { mktemp -d "$TV/XXXXXX"; }

# interni COMANDO...: lancia lo script con bash ma senza PATH, così che funzionino
# solo i comandi interni della shell.
BASH_VERO=$(type -P bash)
interni() { lancia env PATH=/senza-path "$BASH_VERO" "$@"; }

# Controlla che lo script esista e sia eseguibile, e lo mette in X.
script() {
    X=$L/$1
    if [[ ! -e $X ]]; then
        boccia "$1 esiste" "manca $X"
        return 1
    fi
    if [[ ! -x $X ]]; then
        boccia "$1 è eseguibile" "il file c'è ma non ha il permesso di esecuzione"
        return 1
    fi
    if command -v shellcheck >/dev/null; then
        local avvisi
        avvisi=$(shellcheck -f gcc "$X" 2>/dev/null | wc -l)
        if ((avvisi > 0)); then printf '  nota  shellcheck ha %s osservazioni su %s: leggile\n' "$avvisi" "$1"; fi
    fi
    return 0
}

# ---- Lezione 01 ------------------------------------------------------------

p_01_1() {
    script scheda.sh || return
    lancia "$X"
    vero "host corretto" test "$(campo host)" = "$(uname -n)"
    vero "kernel corretto" test "$(campo kernel)" = "$(uname -r)"
    vero "utente corretto" test "$(campo utente)" = "$(id -un)"
    vero "core corretti" test "$(campo core)" = "$(nproc)"
    vero "ram_mib è un numero" corrisponde "$(campo ram_mib)" '^[0-9]+$'
    vero "disco_root_libero ha un'unità" corrisponde "$(campo disco_root_libero)" '^[0-9.,]+[KMGT]$'
    codice "termina con codice 0" 0 "$X"
}

p_01_2() {
    script argomenti.sh || return
    local a=$'script: argomenti.sh\nquanti: 4\n1: uno\n2: due tre\n3: quattro'
    uscita "conserva gli spazi di un argomento" "$a" "$X" uno "due tre" quattro cinque
    local t
    t=$(tmp)
    uscita "stampa il nome anche se lanciato da altrove" "$a" env -C "$t" "$X" uno "due tre" quattro cinque
}

p_01_3() {
    script salva-conf.sh || return
    local t oggi
    t=$(tmp)
    oggi=$(date +%Y%m%d)
    printf 'porta = 8080\n' >"$t/conf di prova.ini"
    codice "riesce su un nome con spazi" 0 "$X" "$t/conf di prova.ini" "$t/copie/di oggi"
    vero "copia nel posto giusto" test -f "$t/copie/di oggi/conf di prova.ini.$oggi"
    vero "copia identica" cmp -s "$t/conf di prova.ini" "$t/copie/di oggi/conf di prova.ini.$oggi"
    lancia "$X" "$t/non-esiste.ini" "$t/copie"
    vero "file mancante: codice diverso da 0" test "$RC" -ne 0
}

p_01_4() {
    script conta-righe.sh || return
    uscita "nome con spazi" "$L/dati/nome con spazi.log: 12 righe" "$X" "$L/dati/nome con spazi.log"
    uscita "file di una riga" "$L/dati/corto.log: 1 righe" "$X" "$L/dati/corto.log"
}

# ---- Lezione 02 ------------------------------------------------------------

p_02_1() {
    script utente-esiste.sh || return
    local f=$L/dati/passwd
    codice "root esiste" 0 "$X" root "$f"
    codice "mario esiste" 0 "$X" mario "$f"
    codice "gianni esiste" 0 "$X" gianni "$f"
    codice "'pippo' non esiste" 1 "$X" pippo "$f"
    codice "'mar' è solo l'inizio di un nome" 1 "$X" mar "$f"
    codice "'bash' compare, ma non come nome" 1 "$X" bash "$f"
    codice "'1000' compare, ma non come nome" 1 "$X" 1000 "$f"
    codice "'m.rio' non è un nome: il punto non è un jolly" 1 "$X" 'm.rio' "$f"
    codice "senza argomenti: uso sbagliato" 2 "$X"
    vero "l'errore d'uso va su stderr" test -n "$ERR"
    vero "...e non su stdout" test -z "$OUT"
    codice "secondo argomento omesso: usa /etc/passwd" 0 "$X" root
    codice "file passwd inesistente: uso sbagliato" 2 "$X" root "$f.manca"
}

p_02_2() {
    script soglia-disco.sh || return
    local f=$L/dati/df.txt
    INGRESSO=$f
    uscita "/ al 42%" "OK / 42%" "$X" 80 90 /
    uscita "/var all'85%" "WARNING /var 85%" "$X" 80 90 /var
    vero "...codice 1" test "$RC" -eq 1
    uscita "/home al 96%" "CRITICAL /home 96%" "$X" 80 90 /home
    vero "...codice 2" test "$RC" -eq 2
    uscita "/boot al 9%: confronto fra numeri" "OK /boot 9%" "$X" 80 90 /boot
    vero "...codice 0" test "$RC" -eq 0
    uscita "/var/log è un'altra riga rispetto a /var" "CRITICAL /var/log 97%" "$X" 80 90 /var/log
    uscita "soglia esatta: 85 con soglia 85 è WARNING" "WARNING /var 85%" "$X" 85 90 /var
    uscita "punto di mount assente: / di default" "OK / 42%" "$X" 80 90
    codice "mount inesistente: codice 3" 3 "$X" 80 90 /nessuno
    codice "soglie invertite: codice 3" 3 "$X" 90 80 /
    codice "soglia non numerica: codice 3" 3 "$X" alta 90 /
    codice "argomenti mancanti: codice 3" 3 "$X"
    INGRESSO=/dev/null
}

p_02_3() {
    script estrai.sh || return
    local t d=$L/dati
    t=$(tmp)
    codice ".tar" 0 "$X" "$d/pacchetto.tar" "$t/a"
    vero "...estratto" test -f "$t/a/sito/index.html"
    codice ".tar.gz" 0 "$X" "$d/pacchetto.tar.gz" "$t/b"
    vero "...estratto" test -f "$t/b/sito/index.html"
    codice ".tgz" 0 "$X" "$d/pacchetto.tgz" "$t/c c"
    vero "...estratto in una cartella con spazi" test -f "$t/c c/sito/index.html"
    codice ".gz singolo" 0 "$X" "$d/nota.txt.gz" "$t/e"
    vero "...decompresso senza .gz" test -f "$t/e/nota.txt"
    vero "...l'originale resta al suo posto" test -f "$d/nota.txt.gz"
    codice "formato sconosciuto" 2 "$X" "$d/strano.rar" "$t/f"
    codice "archivio inesistente" 3 "$X" "$d/manca.tar" "$t/g"
    codice "pochi argomenti" 1 "$X" "$d/pacchetto.tar"
}

# ---- Lezione 03 ------------------------------------------------------------

p_03_1() {
    script aggiungi-suffisso.sh || return
    local t
    t=$(tmp)
    cp -R "$L/dati/nomi-difficili" "$t/x"
    codice "riesce sui nomi difficili" 0 "$X" bak "$t/x"
    vero "uno.txt.bak" test -f "$t/x/uno.txt.bak"
    vero "'due parole.txt.bak'" test -f "$t/x/due parole.txt.bak"
    vero "-inizia-col-trattino.txt.bak" test -f "$t/x/-inizia-col-trattino.txt.bak"
    vero "'asterisco*.txt.bak'" test -f "$t/x/asterisco*.txt.bak"
    vero "chi ha già il suffisso non lo raddoppia" test -f "$t/x/gia.bak"
    vero "le cartelle non si toccano" test -d "$t/x/una_cartella"
    vero "il conteggio dei file non cambia" test "$(ls -A "$t/x" | wc -l)" -eq 6
    lancia "$X" bak "$t/x"
    vero "rilanciato non cambia nulla" test -z "$OUT" -a "$RC" -eq 0
    cp -R "$L/dati/vuota" "$t/v"
    uscita "cartella vuota: nessun output" "" "$X" bak "$t/v"
    vero "...e nessun file strano" test "$(ls -A "$t/v" | wc -l)" -eq 0
    mkdir "$t/qui"
    : >"$t/qui/a"
    codice "senza cartella: quella corrente" 0 env -C "$t/qui" "$X" bak
    vero "...rinominato" test -f "$t/qui/a.bak"
    codice "senza argomenti: errore" 2 "$X"
}

p_03_2() {
    script riprova.sh || return
    local t
    t=$(tmp)
    codice "riesce al terzo tentativo" 0 "$X" 5 0 "$L/dati/instabile.sh" "$t/cnt"
    vero "...e si ferma lì" test "$(cat "$t/cnt")" -eq 3
    vero "...segnalando i fallimenti su stderr" test "$(grep -c 'tentativo' <<<"$ERR")" -eq 2
    rm -f "$t/cnt"
    codice "troppo pochi tentativi: fallisce" 1 "$X" 2 0 "$L/dati/instabile.sh" "$t/cnt"
    vero "...dopo esattamente 2" test "$(cat "$t/cnt")" -eq 2
    codice "restituisce il codice dell'ultimo tentativo" 7 "$X" 2 0 sh -c 'exit 7'
    uscita "conserva gli argomenti con spazi" "a b" "$X" 1 0 printf '%s\n' "a b"
    local inizio fine
    inizio=$SECONDS
    lancia "$X" 2 1 false
    fine=$SECONDS
    vero "nessuna pausa dopo l'ultimo tentativo" test $((fine - inizio)) -lt 2
    codice "tentativi non numerici: errore d'uso" 2 "$X" tanti 0 true
    codice "senza comando: errore d'uso" 2 "$X" 3 0
}

p_03_3() {
    script vecchi.sh || return
    local t a
    t=$(tmp)
    cp -pR "$L/dati/vecchi" "$t/v"
    a="$t/v/cache/x.tmp
$t/v/log/app log.2
$t/v/log/app.log.1
totale: 3 file, 3300 byte"
    uscita "elenca i file più vecchi di 30 giorni" "$a" "$X" "$t/v" 30
    vero "senza --cancella non tocca nulla" test -f "$t/v/cache/x.tmp"
    uscita "con 50 giorni ne resta uno" "$t/v/log/app log.2
totale: 1 file, 2000 byte" "$X" "$t/v" 50
    uscita "nessun risultato" "totale: 0 file, 0 byte" "$X" "$t/v" 365
    uscita "--cancella elenca e cancella" "$a" "$X" "$t/v" 30 --cancella
    vero "...i vecchi sono spariti" test ! -e "$t/v/log/app log.2"
    vero "...i recenti no" test -f "$t/v/log/app.log" -a -f "$t/v/cache/recente.tmp"
    vero "...le cartelle no" test -d "$t/v/log"
    codice "cartella inesistente" 1 "$X" "$t/manca" 30
    codice "giorni non numerici" 2 "$X" "$t/v" molti
    codice "pochi argomenti" 2 "$X" "$t/v"
}

# ---- Lezione 04 ------------------------------------------------------------

p_04_1() {
    script percorso.sh || return
    uscita "classifica ogni elemento" "/bin ok
/non/esiste manca
/bin duplicato
(vuoto) pericoloso
/usr/bin ok" "$X" "/bin:/non/esiste:/bin::/usr/bin"
    uscita "un solo elemento" "/bin ok" "$X" "/bin"
    local t
    t=$(tmp)
    : >"$t/file"
    uscita "un file non è una cartella" "$t/file manca" "$X" "$t/file"
    mkdir "$t/con spazio"
    uscita "cartella con spazio" "$t/con spazio ok" "$X" "$t/con spazio"
    codice "senza argomenti usa \$PATH" 0 "$X"
    vero "...e stampa almeno una riga" test -n "$OUT"
}

p_04_2() {
    script utenti-reali.sh || return
    uscita "solo persone, in ordine" "anna /home/anna /bin/bash
mario /home/mario /bin/bash
marta /home/marta /bin/zsh
zeno /home/zeno /bin/bash" "$X" "$L/dati/passwd"
    codice "file mancante" 1 "$X" "$L/dati/manca"
    codice "senza argomenti usa /etc/passwd" 0 "$X"
}

p_04_3() {
    script top-ip.sh || return
    local f=$L/dati/access.log
    uscita "i primi 5, col pareggio ordinato per IP" "120 203.0.113.7
85 198.51.100.23
60 192.0.2.44
40 203.0.113.9
25 192.0.2.10" "$X" "$f"
    uscita "N scelto a mano" "120 203.0.113.7
85 198.51.100.23" "$X" "$f" 2
    uscita "il pareggio del sesto posto" "25 192.0.2.10
25 198.51.100.5" bash -c '"$1" "$2" 6 | tail -n 2' _ "$X" "$f"
    codice "file mancante" 1 "$X" "$f.manca"
}

p_04_4() {
    script ssh-attacchi.sh || return
    local f=$L/dati/auth.log
    uscita "soglia 5" "203.0.113.7 42
198.51.100.23 9
198.51.100.66 6" "$X" "$f" 5
    uscita "soglia 10" "203.0.113.7 42" "$X" "$f" 10
    uscita "soglia 4 include 192.0.2.44" "203.0.113.7 42
198.51.100.23 9
198.51.100.66 6
192.0.2.44 4" "$X" "$f" 4
    uscita "soglia altissima: niente" "" "$X" "$f" 1000
    codice "soglia non numerica" 2 "$X" "$f" tanti
    codice "file mancante" 1 "$X" "$f.manca" 5
}

# ---- Lezione 05 ------------------------------------------------------------

p_05_1() {
    script genera-conf.sh || return
    local f=$L/dati/sito.conf.tmpl
    uscita "valori con / e &" 'server {
    server_name esempio.it;
    root /var/www/sito;
    add_header X-Titolo "A&B";
    # esempio.it gestito da anna
}' "$X" "$f" DOMINIO=esempio.it ROOT=/var/www/sito 'TITOLO=A&B' ADMIN=anna
    codice "tutto riempito: codice 0" 0 "$X" "$f" DOMINIO=d ROOT=r TITOLO=t ADMIN=a
    codice "segnaposto rimasto: codice 1" 1 "$X" "$f" DOMINIO=d ROOT=r
    vero "...e stderr nomina chi manca" grep -q 'TITOLO' <<<"$ERR"
    vero "...anche il secondo" grep -q 'ADMIN' <<<"$ERR"
    uscita "un valore con = dentro" 'server {
    server_name a=b;
    root r;
    add_header X-Titolo "t";
    # a=b gestito da a
}' "$X" "$f" DOMINIO=a=b ROOT=r TITOLO=t ADMIN=a
    codice "template mancante: codice 2" 2 "$X" "$f.manca" A=b
}

p_05_2() {
    script report-http.sh || return
    uscita "il rapporto completo" "richieste: 370
2xx: 282
3xx: 45
4xx: 33
5xx: 10
byte_totali: 923109
ora_di_punta: 09 (157)" "$X" "$L/dati/access.log"
    codice "file mancante" 1 "$X" "$L/dati/manca.log"
}

p_05_3() {
    script imposta.sh || return
    local t f
    t=$(tmp)
    f=$t/sshd_config
    cp "$L/dati/sshd_config" "$f"
    uscita "una chiave commentata si attiva" "cambiato" "$X" "$f" Port 2222
    vero "...al suo posto" grep -qx 'Port 2222' "$f"
    vero "...senza lasciare il vecchio commento" test "$(grep -c '^#Port' "$f")" -eq 0
    vero "...con la copia di sicurezza" test -f "$f.bak"
    vero "...che contiene la versione precedente" grep -q '^#Port 22$' "$f.bak"
    uscita "rifarlo non cambia nulla" "invariato" "$X" "$f" Port 2222
    vero "...e la copia resta quella di prima" grep -q '^#Port 22$' "$f.bak"
    uscita "una chiave attiva si sostituisce" "cambiato" "$X" "$f" PermitRootLogin no
    vero "...il nuovo valore c'è" grep -qx 'PermitRootLogin no' "$f"
    vero "...il commento discorsivo no" grep -qx '# PermitRootLogin va disattivato in produzione' "$f"
    uscita "non confonde chiavi con lo stesso inizio" "cambiato" "$X" "$f" PasswordAuthentication no
    vero "...la chiave giusta" grep -qx 'PasswordAuthentication no' "$f"
    vero "...l'altra è intatta" grep -qx 'PasswordAuthenticationExtra no' "$f"
    uscita "con attiva e commentata tocca l'attiva" "cambiato" "$X" "$f" UsePAM no
    vero "...nuovo valore" grep -qx 'UsePAM no' "$f"
    vero "...commento intatto" grep -qx '#UsePAM yes' "$f"
    uscita "una chiave nuova si aggiunge" "cambiato" "$X" "$f" MaxAuthTries 3
    vero "...in fondo" test "$(tail -n 1 "$f")" = "MaxAuthTries 3"
    uscita "un valore con /" "cambiato" "$X" "$f" Banner /etc/issue.net
    vero "...scritto bene" grep -qx 'Banner /etc/issue.net' "$f"
    codice "file mancante" 1 "$X" "$f.manca" a b
    codice "pochi argomenti" 2 "$X" "$f" a
}

# ---- Lezione 06 ------------------------------------------------------------

p_06_1() {
    script pulisci.sh || return
    local t testimone
    t=$(tmp)
    mkdir -p "$t/casa" "$t/corrente" "$t/da svuotare/sotto"
    testimone=$t/corrente/testimone
    : >"$testimone"
    : >"$t/casa/testimone-home"
    : >"$t/da svuotare/normale"
    : >"$t/da svuotare/.nascosto"
    : >"$t/da svuotare/con spazio"
    : >"$t/da svuotare/sotto/file"
    local HOME=$t/casa
    export HOME
    codice "senza argomenti: 2" 2 env -C "$t/corrente" "$X"
    vero "...la cartella corrente è salva" test -e "$testimone"
    vero "...la home è salva" test -e "$t/casa/testimone-home"
    codice "cartella inesistente: 1" 1 env -C "$t/corrente" "$X" "$t/non esiste"
    vero "...la cartella corrente è salva" test -e "$testimone"
    codice "stringa vuota: 2" 2 env -C "$t/corrente" "$X" ""
    vero "...la cartella corrente è salva" test -e "$testimone"
    codice "rifiuta la home: 3" 3 env -C "$t/corrente" "$X" "$t/casa"
    vero "...la home è salva" test -e "$t/casa/testimone-home"
    codice "rifiuta la home scritta in altro modo: 3" 3 env -C "$t/corrente" "$X" "$t/casa/"
    vero "...la home è salva" test -e "$t/casa/testimone-home"
    codice "svuota davvero" 0 env -C "$t/corrente" "$X" "$t/da svuotare"
    vero "...la cartella resta" test -d "$t/da svuotare"
    vero "...vuota, nascosti compresi" test "$(ls -A "$t/da svuotare" | wc -l)" -eq 0
    vero "...la cartella corrente è salva" test -e "$testimone"
    echo "  nota  il rifiuto di / non si prova qui di proposito: vedi la lezione."
}

p_06_2() {
    script chiavi.sh || return
    local f=$L/dati/consumi.txt
    uscita "senza opzioni: il minimo" "test-app" "$X" "$f"
    uscita "-n 3: confronto numerico" "test-app
cron
sshd" "$X" -n 3 "$f"
    uscita "-a -n 2: i massimi" "postgres
test-db" "$X" -a -n 2 "$f"
    uscita "opzioni raggruppate e attaccate: -an2" "postgres
test-db" "$X" -an2 "$f"
    uscita "-x esclude le righe" "cron
sshd" "$X" -x test -n 2 "$f"
    uscita "-- chiude le opzioni" "test-app" "$X" -- "$f"
    codice "opzione sconosciuta" 2 "$X" -z "$f"
    vero "...con l'uso su stderr" test -n "$ERR"
    codice "-n non numerico" 2 "$X" -n tre "$f"
    codice "senza file" 2 "$X" -n 3
    codice "file mancante" 1 "$X" "$f.manca"
}

p_06_3() {
    script mycd.sh || return
    local t r
    t=$(tmp)
    t=$(cd "$t" && pwd -P)
    mkdir -p "$t/prod/app" "$t/dev/app" "$t/qui"
    r='source "$1"; shift; cd "$1"; shift; mycd "$@"; c=$?; echo "ora: $PWD"; exit "$c"'
    uscita "cambia cartella e lo racconta" "da: $t/qui
a: $t/prod
ora: $t/prod" bash -c "$r" _ "$X" "$t/qui" "$t/prod"
    uscita "due argomenti: sostituzione nel percorso" "da: $t/prod/app
a: $t/dev/app
ora: $t/dev/app" bash -c "$r" _ "$X" "$t/prod/app" prod dev
    lancia bash -c "$r" _ "$X" "$t/qui" "$t/manca"
    vero "cartella inesistente: codice non 0" test "$RC" -ne 0
    vero "...resta dov'era" corrisponde "$OUT" "ora: $t/qui\$"
    vero "...senza dire 'a:'" test "$(grep -c '^a:' <<<"$OUT")" -eq 0
    vero "...con l'errore su stderr" test -n "$ERR"
    lancia bash -c "$r" _ "$X" "$t/qui" nonce altro
    vero "testo assente dal percorso: codice non 0" test "$RC" -ne 0
    vero "...resta dov'era" corrisponde "$OUT" "ora: $t/qui\$"
    codice "tre argomenti: 2" 2 bash -c "$r" _ "$X" "$t/qui" a b c
    HOME=$t/prod uscita "senza argomenti: la home" "da: $t/qui
a: $t/prod
ora: $t/prod" bash -c "$r" _ "$X" "$t/qui"
}

p_06_4() {
    script lib-log.sh || return
    local t re='^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2} '
    t=$(tmp)
    lancia bash -c 'source "$1"; log_info "due parole"' _ "$X"
    vero "non scrive su stdout" test -z "$OUT"
    vero "riga con ora e livello su stderr" corrisponde "$ERR" "${re}INFO due parole\$"
    lancia bash -c 'source "$1"; log_errore guasto' _ "$X"
    vero "livello ERRORE" corrisponde "$ERR" "${re}ERRORE guasto\$"
    lancia bash -c 'LOG_LIVELLO=ERRORE; source "$1"; log_info nascosta; log_errore visibile' _ "$X"
    vero "LOG_LIVELLO=ERRORE nasconde INFO" test "$(grep -c nascosta <<<"$ERR")" -eq 0
    vero "...ma non ERRORE" test "$(grep -c visibile <<<"$ERR")" -eq 1
    lancia bash -c 'LOG_FILE="$2"; source "$1"; log_info salvata' _ "$X" "$t/mio.log"
    vero "LOG_FILE riceve anche lui la riga" grep -q 'INFO salvata' "$t/mio.log"
    vero "...e stderr pure" test -n "$ERR"
    codice "muori esce col codice dato" 4 bash -c 'source "$1"; muori 4 "fine"; exit 0' _ "$X"
    vero "...dopo aver scritto l'errore" corrisponde "$ERR" "ERRORE fine\$"
    codice "caricarla non cambia il comportamento della shell" 0 bash -c 'source "$1"; false; true' _ "$X"
    uscita "caricarla non stampa nulla" "" bash -c 'source "$1"' _ "$X"
}

# ---- Lezione 07 ------------------------------------------------------------

p_07_1() {
    script crea-utenti.sh || return
    local csv=$L/dati/nuovi-utenti.csv t a
    t=$(tmp)
    mkdir "$t/etc" "$t/stub"
    cp "$L/dati/passwd" "$L/dati/group" "$t/etc/"
    a='groupadd sviluppo
useradd -m -g sviluppo -s /bin/bash -e 2027-06-30 luca
useradd -m -g sviluppo -s /bin/zsh sara
groupadd ops
useradd -m -g ops -s /bin/bash -e 2027-01-31 piero
useradd -m -g staff -s /bin/bash dana'
    ETC=$t/etc uscita "stampa i comandi senza eseguirli" "$a" "$X" "$csv"
    vero "righe sbagliate: codice 1" test "$RC" -eq 1
    vero "...e stderr cita la riga 6" grep -q 'riga 6' <<<"$ERR"
    vero "...e la riga 7" grep -q 'riga 7' <<<"$ERR"
    vero "salta mario segnalandolo" grep -q 'mario' <<<"$ERR"
    local c
    for c in useradd groupadd; do
        printf '#!/usr/bin/env bash\nprintf "%s" >>"%s"\nprintf " [%%s]" "$@" >>"%s"\necho >>"%s"\n' "$c" "$t/log" "$t/log" "$t/log" >"$t/stub/$c"
        chmod +x "$t/stub/$c"
    done
    PATH=$t/stub:$PATH ETC=$t/etc lancia "$X" "$csv" --esegui
    vero "--esegui lancia davvero i comandi" test -s "$t/log"
    vero "...tutti e sei" test "$(wc -l <"$t/log")" -eq 6
    vero "...con gli argomenti al posto giusto" grep -qxF 'useradd [-m] [-g] [sviluppo] [-s] [/bin/bash] [-e] [2027-06-30] [luca]' "$t/log"
    vero "...la scadenza vuota non passa un argomento vuoto" grep -qxF 'useradd [-m] [-g] [staff] [-s] [/bin/bash] [dana]' "$t/log"
    codice "CSV mancante" 2 "$X" "$csv.manca"
}

p_07_2() {
    script scadenze.sh || return
    local f=$L/dati/shadow
    uscita "entro 30 giorni" "teo scaduta
zeno scaduta
mario 5
anna 10" "$X" "$f" 30 2026-11-03
    uscita "entro 7 giorni" "teo scaduta
zeno scaduta
mario 5" "$X" "$f" 7 2026-11-03
    uscita "entro 100 giorni arriva marta" "teo scaduta
zeno scaduta
mario 5
anna 10
marta 80" "$X" "$f" 100 2026-11-03
    uscita "cambiando giorno cambiano i conti (0 = scade oggi)" "teo scaduta
zeno scaduta
mario 0
anna 5" "$X" "$f" 5 2026-11-08
    TZ=America/New_York uscita "il fuso orario non sposta il risultato" "teo scaduta
zeno scaduta
mario 5" "$X" "$f" 7 2026-11-03
    TZ=Asia/Tokyo uscita "...nemmeno a est" "teo scaduta
zeno scaduta
mario 5" "$X" "$f" 7 2026-11-03
    codice "file mancante" 1 "$X" "$f.manca" 30
    codice "giorni non numerici" 2 "$X" "$f" tanti
}

p_07_3() {
    script audit-permessi.sh || return
    local t a
    t=$(tmp)
    mkdir "$t/albero"
    cp -PpR "$L/dati/albero/." "$t/albero/"
    chgrp "$(id -g)" "$t/albero/sgid.bin"
    chmod 2755 "$t/albero/sgid.bin"
    chmod 4755 "$t/albero/suid.bin"
    chmod 1777 "$t/albero/tmp-ok"
    a="scrivibile $t/albero/aperto.txt
scrivibile $t/albero/dir-aperta
scrivibile $t/albero/nome con spazi.txt
sgid $t/albero/sgid.bin
suid $t/albero/suid.bin"
    uscita "trova i problemi, e solo quelli" "$a" "$X" "$t/albero"
    vero "problemi trovati: codice 1" test "$RC" -eq 1
    mkdir "$t/pulito"
    : >"$t/pulito/ok"
    chmod 644 "$t/pulito/ok"
    uscita "albero pulito: nessun output" "" "$X" "$t/pulito"
    vero "...e codice 0" test "$RC" -eq 0
    codice "cartella mancante" 2 "$X" "$t/manca"
}

# ---- Lezione 08 ------------------------------------------------------------

p_08_1() {
    script backup.sh || return
    local t arch
    t=$(tmp)
    cp -R "$L/dati/sito web" "$t/sito web"
    codice "riesce su nomi con spazi" 0 "$X" "$t/sito web" "$t/dest nuova"
    arch=$OUT
    vero "stampa un solo percorso" test "$(wc -l <<<"$OUT")" -eq 1
    vero "il nome rispetta la convenzione" corrisponde "$(basename "$arch")" '^sito web_[0-9]{8}-[0-9]{6}\.tar\.gz$'
    vero "l'archivio esiste" test -f "$arch"
    vero "la somma esiste" test -f "$arch.sha256"
    vero "la somma si controlla dalla cartella dei backup" env -C "$t/dest nuova" sha256sum -c --quiet "$(basename "$arch").sha256"
    vero "la somma non contiene percorsi" test "$(grep -c '/' "$arch.sha256")" -eq 0
    vero "dentro, i percorsi partono da 'sito web/'" bash -c '! tar -tzf "$1" | grep -qv "^sito web"' _ "$arch"
    vero "dentro c'è il file annidato" bash -c 'tar -tzf "$1" | grep -q "immagini/logo.png"' _ "$arch"
    vero "non restano file temporanei" test "$(ls -A "$t/dest nuova" | wc -l)" -eq 2
    sleep 1
    lancia "$X" "$t/sito web/" "$t/dest nuova"
    vero "la barra finale non cambia il nome" corrisponde "$(basename "$OUT")" '^sito web_[0-9]{8}-[0-9]{6}\.tar\.gz$'
    mkdir "$t/d2"
    lancia "$X" "$t/manca" "$t/d2"
    vero "sorgente mancante: codice non 0" test "$RC" -ne 0
    vero "...e cartella dei backup vuota" test "$(ls -A "$t/d2" | wc -l)" -eq 0
    vero "...e nessun percorso su stdout" test -z "$OUT"
    codice "pochi argomenti" 2 "$X" "$t/sito web"
}

p_08_2() {
    script ruota.sh || return
    local t d a
    t=$(tmp)
    d=$t/b
    cp -R "$L/dati/backup" "$d"
    # le date dei file vanno al contrario dei nomi: il riferimento è il nome
    touch -d '1 day ago' "$d/web_20261101-020000.tar.gz"
    touch -d '100 days ago' "$d/web_20261028-020000.tar.gz"
    touch -d '50 days ago' "$d/web_20261030-020000.tar.gz"
    touch "$d/web_20261028-020000.tar.gz.sha256" "$d/web_20261029-020000.tar.gz"
    a="$d/web_20261028-020000.tar.gz
$d/web_20261028-020000.tar.gz.sha256
$d/web_20261029-020000.tar.gz
$d/web_20261029-020000.tar.gz.sha256
$d/web_20261030-020000.tar.gz
$d/web_20261030-020000.tar.gz.sha256"
    uscita "tiene i 2 più recenti per nome" "$a" "$X" "$d" web 2
    vero "senza --cancella non tocca nulla" test "$(ls -A "$d" | wc -l)" -eq 12
    uscita "N oltre il numero dei backup: nulla da fare" "" "$X" "$d" web 9
    uscita "--cancella elenca e cancella" "$a" "$X" "$d" web 2 --cancella
    vero "...restano i due più recenti" test -f "$d/web_20261101-020000.tar.gz" -a -f "$d/web_20261031-020000.tar.gz"
    vero "...i vecchi non ci sono più" test ! -e "$d/web_20261028-020000.tar.gz"
    vero "...web2 non è web" test -f "$d/web2_20260101-020000.tar.gz"
    vero "...db resta" test -f "$d/db_20260101-020000.tar.gz"
    mkdir "$t/sp"
    : >"$t/sp/mio sito_20261028-020000.tar.gz"
    : >"$t/sp/mio sito_20261029-020000.tar.gz"
    uscita "prefisso con spazi" "$t/sp/mio sito_20261028-020000.tar.gz" "$X" "$t/sp" "mio sito" 1
    codice "N=0 è un rifiuto" 2 "$X" "$d" web 0
    codice "N non numerico" 2 "$X" "$d" web due
    codice "cartella mancante" 1 "$X" "$t/manca" web 2
}

p_08_3() {
    script prova-ripristino.sh || return
    local t a mio
    t=$(tmp)
    mkdir "$t/mio sito" "$t/temp"
    printf 'uno\n' >"$t/mio sito/a.txt"
    a=$t/mio\ sito_20261103-020000.tar.gz
    tar -C "$t" -czf "$a" "mio sito"
    (cd "$t" && sha256sum "$(basename "$a")" >"$a.sha256")
    TMPDIR=$t/temp codice "backup sano: 0" 0 "$X" "$a" "$t/mio sito"
    vero "...nessun residuo temporaneo" test "$(ls -A "$t/temp" | wc -l)" -eq 0
    printf 'due\n' >"$t/mio sito/a.txt"
    TMPDIR=$t/temp codice "sorgente diversa: 2" 2 "$X" "$a" "$t/mio sito"
    vero "...nessun residuo neppure qui" test "$(ls -A "$t/temp" | wc -l)" -eq 0
    printf 'uno\n' >"$t/mio sito/a.txt"
    mio=$t/rotto.tar.gz
    cp "$a" "$mio"
    (cd "$t" && sha256sum rotto.tar.gz >rotto.tar.gz.sha256)
    printf 'x' >>"$mio"
    TMPDIR=$t/temp codice "archivio corrotto: 1" 1 "$X" "$mio" "$t/mio sito"
    codice "archivio mancante: 3" 3 "$X" "$t/manca.tar.gz" "$t/mio sito"
    codice "pochi argomenti: 3" 3 "$X" "$a"
    mkdir "$t/cwd"
    TMPDIR=$t/temp codice "funziona da qualsiasi cartella" 0 env -C "$t/cwd" "$X" "$a" "$t/mio sito"
}

# ---- Lezione 09 ------------------------------------------------------------

p_09_1() {
    script solo-uno.sh || return
    local t l p inizio fine
    t=$(tmp)
    l=$t/blocco
    codice "corsa normale: 0" 0 "$X" "$l" 0
    vero "...il blocco è sparito" test ! -e "$l"
    "$X" "$l" 30 >/dev/null 2>&1 &
    p=$!
    for _ in 1 2 3 4 5 6 7 8 9 10; do [[ -s $l/pid ]] && break; sleep 0.2; done
    vero "il pid è scritto in BLOCCO/pid" test -s "$l/pid"
    codice "seconda copia: 1" 1 "$X" "$l" 0
    vero "...spiega perché su stderr" test -n "$ERR"
    vero "...senza togliere il blocco" test -e "$l"
    inizio=$SECONDS
    kill -TERM "$p"
    wait "$p"
    RC=$?
    fine=$SECONDS
    vero "SIGTERM: esce subito, senza aspettare sleep" test $((fine - inizio)) -lt 3
    vero "SIGTERM: codice 143" test "$RC" -eq 143
    vero "SIGTERM: il blocco è sparito" test ! -e "$l"
    mkdir "$l"
    echo 999999 >"$l/pid"
    codice "blocco abbandonato: lo riprende" 0 "$X" "$l" 0
    vero "...e poi lo toglie" test ! -e "$l"
    local vinti=0 pids=()
    for _ in 1 2 3 4 5 6; do
        "$X" "$l" 1 >/dev/null 2>&1 &
        pids+=($!)
    done
    for p in "${pids[@]}"; do
        if wait "$p"; then vinti=$((vinti + 1)); fi
    done
    vero "sei copie insieme: ne parte una sola (partite: $vinti)" test "$vinti" -eq 1
    codice "pochi argomenti: 2" 2 "$X" "$l"
}

p_09_2() {
    script limite.sh || return
    local inizio fine
    inizio=$SECONDS
    codice "comando veloce: 0" 0 "$X" 10 true
    fine=$SECONDS
    vero "...senza aspettare la scadenza" test $((fine - inizio)) -le 2
    codice "restituisce il codice del comando" 7 "$X" 10 sh -c 'exit 7'
    uscita "argomenti con spazi" "a b" "$X" 10 printf '%s\n' "a b"
    inizio=$SECONDS
    codice "scadenza: 124" 124 "$X" 1 sleep 15
    fine=$SECONDS
    vero "...dopo circa 1 secondo" test $((fine - inizio)) -le 3
    inizio=$SECONDS
    codice "chi ignora SIGTERM: 124" 124 "$X" 1 bash -c 'trap "" TERM; while :; do sleep 0.2; done'
    fine=$SECONDS
    vero "...viene ucciso comunque, dopo altri 2 secondi" test $((fine - inizio)) -le 6
    codice "tempo non numerico: 2" 2 "$X" presto true
    codice "senza comando: 2" 2 "$X" 5
}

p_09_3() {
    script chi-consuma.sh || return
    INGRESSO=$L/dati/ps.txt
    uscita "i primi 3 e gli zombie" "mario 24.5 2
postgres 22.5 2
root 3.0 3
zombie: 2" "$X"
    uscita "N scelto a mano" "mario 24.5 2
zombie: 2" "$X" 1
    uscita "tutti" "mario 24.5 2
postgres 22.5 2
root 3.0 3
anna 2.0 2
zombie: 2" "$X" 10
    INGRESSO=/dev/null
    codice "N non numerico" 2 "$X" tanti
}

# ---- Lezione 10 ------------------------------------------------------------

p_10_1() {
    script rapporto.sh || return
    local t
    t=$(tmp)
    cp -R "$L/dati" "$t/dati"
    mkdir "$t/uscita"
    cp "$X" "$t/rapporto.sh"
    codice "gira con l'ambiente di cron, da /" 0 env -i HOME="$t" SHELL=/bin/sh LOGNAME="$(id -un)" PATH=/usr/bin:/bin bash -c "cd / && \"$t/rapporto.sh\""
    vero "scrive accanto allo script" test -f "$t/uscita/stato.txt"
    vero "riga 1: misura" test "$(sed -n 1p "$t/uscita/stato.txt" 2>/dev/null)" = "misura: ok"
    vero "riga 2: 3 errori" test "$(sed -n 2p "$t/uscita/stato.txt" 2>/dev/null)" = "3"
    vero "riga 3: l'utente non è vuoto" corrisponde "$(sed -n 3p "$t/uscita/stato.txt" 2>/dev/null)" "^generato da $(id -un) il [0-9]{4}-[0-9]{2}-[0-9]{2}\$"
    vero "non restano scritture nella cartella /" test ! -e /uscita
}

p_10_3() {
    script cron-corrisponde.sh || return
    local e
    while IFS='|' read -r e quando atteso desc; do
        codice "$desc" "$atteso" "$X" "$e" "$quando"
    done <<'CASI'
*/10 8-17 * * 1-5|2026-11-03 09:20|0|ogni 10 minuti in orario d'ufficio
*/10 8-17 * * 1-5|2026-11-03 09:25|1|...ma non al minuto 25
*/10 8-17 * * 1-5|2026-11-03 18:00|1|...né alle 18
*/10 8-17 * * 1-5|2026-11-08 09:20|1|...né di domenica
0 0 1 1 *|2027-01-01 00:00|0|capodanno
30 4 1,15 * *|2026-11-15 04:30|0|lista di giorni: il 15 sì
30 4 1,15 * *|2026-11-14 04:30|1|lista di giorni: il 14 no
* * * * 0|2026-11-08 12:00|0|domenica come 0
* * * * 7|2026-11-08 12:00|0|domenica come 7
* * * * 7|2026-11-09 12:00|1|lunedì non è 7
5-30/5 * * * *|2026-11-03 10:15|0|intervallo con passo: il 15 sì
5-30/5 * * * *|2026-11-03 10:17|1|intervallo con passo: il 17 no
5-30/5 * * * *|2026-11-03 10:00|1|intervallo con passo: lo 0 no
8 9 * * *|2026-11-03 09:08|0|08 e 09 non sono numeri ottali
0 12 13 * 5|2026-11-06 12:00|0|giorno e settimana: basta il venerdì
0 12 13 * 5|2026-12-13 12:00|0|giorno e settimana: basta il 13
0 12 13 * 5|2026-11-14 12:00|1|giorno e settimana: né l'uno né l'altro
0 12 * 11 *|2026-11-30 12:00|0|solo il mese
0 12 * 11 *|2026-12-01 12:00|1|mese sbagliato
* * * *|2026-11-03 09:00|2|quattro campi: errore
CASI
    codice "pochi argomenti: 2" 2 "$X" "* * * * *"
}

# ---- Lezione 11 ------------------------------------------------------------

p_11_1() {
    script sentinella.sh || return
    local t
    t=$(tmp)
    mkdir "$t/stub"
    cat >"$t/stub/df" <<'EOF'
#!/usr/bin/env bash
ultimo=${*: -1}
echo "Filesystem 1024-blocks Used Available Capacity Mounted on"
case $ultimo in
    /) echo "/dev/sda1 100 42 58 42% /" ;;
    /var) echo "/dev/sda2 100 85 15 85% /var" ;;
    /home) echo "/dev/sda3 100 96 4 96% /home" ;;
    *) echo "df: $ultimo: non trovato" >&2; exit 1 ;;
esac
EOF
    chmod +x "$t/stub/df"
    printf 'disco / 80 90\n# commento\n\nfile /etc/passwd\ncomando true\n' >"$t/ok.conf"
    PATH=$t/stub:$PATH uscita "tutto bene" "OK disco /
OK file /etc/passwd
OK comando true" "$X" -c "$t/ok.conf"
    vero "...codice 0" test "$RC" -eq 0
    printf 'disco /var 80 90\nfile /etc/passwd\n' >"$t/warn.conf"
    PATH=$t/stub:$PATH uscita "un avviso" "WARNING disco /var
OK file /etc/passwd" "$X" -c "$t/warn.conf"
    vero "...codice 1" test "$RC" -eq 1
    printf 'disco /home 80 90\ndisco /var 80 90\nfile /non/esiste\ncomando false\ncomando sh -c "exit 0"\n' >"$t/crit.conf"
    PATH=$t/stub:$PATH uscita "il peggiore decide il codice" 'CRITICAL disco /home
WARNING disco /var
CRITICAL file /non/esiste
CRITICAL comando false
OK comando sh -c "exit 0"' "$X" -c "$t/crit.conf"
    vero "...codice 2" test "$RC" -eq 2
    PATH=$t/stub:$PATH uscita "-q mostra solo i problemi" 'CRITICAL disco /home
WARNING disco /var
CRITICAL file /non/esiste
CRITICAL comando false' "$X" -q -c "$t/crit.conf"
    sleep 19 &
    local p=$!
    printf 'processo sleep\nprocesso sicuramente-assente\n' >"$t/proc.conf"
    PATH=$t/stub:$PATH uscita "processi" "OK processo sleep
CRITICAL processo sicuramente-assente" "$X" -c "$t/proc.conf"
    kill "$p" 2>/dev/null
    wait "$p" 2>/dev/null
    printf 'file /etc/passwd\nboh qualcosa\n' >"$t/bad.conf"
    PATH=$t/stub:$PATH uscita "riga sconosciuta: si ferma prima di controllare" "" "$X" -c "$t/bad.conf"
    vero "...codice 3" test "$RC" -eq 3
    vero "...con il numero di riga su stderr" grep -q '2' <<<"$ERR"
    codice "configurazione mancante: 3" 3 "$X" -c "$t/manca.conf"
    codice "opzione sconosciuta: 3" 3 "$X" -z
}

p_11_2() {
    script makecmd.sh || return
    local t r=$L/dati/regola.txt
    t=$(tmp)
    printf 'a\n' >"$t/a.txt"
    printf 'b\n' >"$t/b.txt"
    INGRESSO=$r
    uscita "bersaglio assente: costruisce e stampa" "cat a.txt b.txt > report.txt
echo fatto
fatto" env -C "$t" "$X"
    vero "...il risultato c'è" test "$(cat "$t/report.txt")" = $'a\nb'
    uscita "bersaglio aggiornato: nulla" "" env -C "$t" "$X"
    touch -d '10 seconds ago' "$t/report.txt"
    touch "$t/b.txt"
    uscita "una dipendenza più recente: ricostruisce" "cat a.txt b.txt > report.txt
echo fatto
fatto" env -C "$t" "$X"
    touch "$t/report.txt"
    rm "$t/a.txt"
    touch -d '10 seconds ago' "$t/b.txt"
    uscita "una dipendenza assente si ignora" "" env -C "$t" "$X"
    printf 'x: \n\tfalse\n\techo mai\n' >"$t/r2"
    INGRESSO=$t/r2
    uscita "un comando fallito ferma tutto" "false" env -C "$t" "$X"
    vero "...col suo codice" test "$RC" -eq 1
    printf 'questa non è una regola\n' >"$t/r3"
    INGRESSO=$t/r3
    codice "regola malformata: 2" 2 env -C "$t" "$X"
    INGRESSO=/dev/null
}

# ---- Lezione 12 ------------------------------------------------------------

p_12_1() {
    script chi-gira.sh || return
    lancia bash -c 'echo "attesa: $$"; exec "$1"' _ "$X"
    local a p g s d c
    a=$(campo attesa) p=$(campo principale) g=$(campo graffe) s=$(campo parentesi)
    d=$(campo sinistra) c=$(campo destra)
    local z
    z=$(campo sostituzione)
    vero "codice 0" test "$RC" -eq 0
    vero "principale è il PID dello script" test "$p" = "$a"
    vero "graffe ha un numero" corrisponde "$g" '^[0-9]+$'
    vero "graffe resta nel processo principale" test "$g" = "$p"
    vero "tutte le voci sono numeri" corrisponde "$s $d $c $z" '^[0-9]+ [0-9]+ [0-9]+ [0-9]+$'
    local n
    n=$(printf '%s\n' "$p" "$s" "$d" "$c" "$z" | sort -u | wc -l)
    vero "parentesi, sinistra, destra e sostituzione hanno PID propri" test "$n" -eq 5
}

p_12_2() {
    script riepilogo-vm.sh || return
    local PATH=$L/dati/bin:$PATH
    local a=$'lab-arch|ssh|2222\nlab rocky|ssh|2223\nlab rocky|http|8080\nsenza rete|-|-\nweb|https|8443\ntotale: 4'
    uscita "riepilogo completo, con il totale delle regole" "$a" "$X"
    vero "codice 0" test "$RC" -eq 0
    vero "nessun errore da VBoxManage" test -z "$ERR"
}

p_12_3() {
    script su-tutte.sh || return
    local PATH=$L/dati/bin:$PATH t
    t=$(tmp)
    local a=$'[alfa] uptime\n[beta] uptime\n[gamma] uptime\nfalliti: 1'
    uscita "tutte le macchine, anche l'ultima riga senza a capo" "$a" "$X" "$L/dati/macchine.txt" uptime
    vero "una macchina spenta dà codice 1" test "$RC" -eq 1
    printf 'alfa\n  beta\n' >"$t/ok"
    uscita "nessun fallimento" $'[alfa] df -h\n[beta] df -h\nfalliti: 0' "$X" "$t/ok" "df -h"
    vero "...con codice 0" test "$RC" -eq 0
    codice "file mancante: 2" 2 "$X" "$t/manca" uptime
    codice "pochi argomenti: 2" 2 "$X"
}

p_12_4() {
    script esporta-db.sh || return
    local PATH=$L/dati/bin:$PATH t
    t=$(tmp)
    codice "esportazione riuscita: 0" 0 "$X" clienti "$t/d.sql.gz"
    vero "l'archivio contiene tutto" test "$(gzip -dc "$t/d.sql.gz" 2>/dev/null | tail -1)" = "-- fine"
    vero "nessun file in più" test "$(find "$t" -type f | wc -l)" -eq 1
    local prima
    prima=$(cksum <"$t/d.sql.gz")
    codice "dump fallito: il suo codice, 3" 3 "$X" rotto "$t/d.sql.gz"
    vero "il backup precedente resta intatto" test "$(cksum <"$t/d.sql.gz")" = "$prima"
    vero "nessun avanzo" test "$(find "$t" -type f | wc -l)" -eq 1
    codice "dump fallito senza backup precedente: 3" 3 "$X" rotto "$t/nuovo.sql.gz"
    vero "nessun archivio mutilato" test ! -e "$t/nuovo.sql.gz"
    lancia "$X" clienti "$t/non/esiste/d.sql.gz"
    vero "cartella di destinazione mancante: errore" test "$RC" -ne 0
    codice "pochi argomenti: 2" 2 "$X" clienti
}

p_12_5() {
    script prime.sh || return
    uscita "si ferma anche su un comando infinito" $'y\ny\ny' "$X" 3 yes
    vero "...e non è un errore: 0" test "$RC" -eq 0
    uscita "meno righe di N" $'a\nb' "$X" 10 sh -c 'echo a; echo b; exit 5'
    vero "riporta il codice del comando" test "$RC" -eq 5
    uscita "conserva gli argomenti" "a  b" "$X" 1 printf '%s\n' "a  b"
    vero "comando riuscito: 0" test "$RC" -eq 0
    codice "comando inesistente: 127" 127 "$X" 1 comando-che-non-esiste
    codice "N non numerico: 2" 2 "$X" tre yes
    codice "pochi argomenti: 2" 2 "$X" 3
}

p_12_6() {
    script confronta.sh || return
    local t ro f
    t=$(tmp)
    ro=$t/sola-lettura
    f=$t/finti
    mkdir "$ro" "$f"
    printf '#!/bin/sh\necho "mktemp vietato" >&2\nexit 1\n' >"$f/mktemp"
    chmod +x "$f/mktemp"
    cp "$L/dati/pacchetti-a.txt" "$t/lista a.txt"
    cp "$L/dati/pacchetti-b.txt" "$t/lista b.txt"
    chmod a-w "$ro"
    local PATH=$f:$PATH TMPDIR=$ro
    uscita "differenze, senza file temporanei" $'- curl\n- vim\n+ nginx\n+ zsh' env -C "$ro" "$X" "$t/lista a.txt" "$t/lista b.txt"
    vero "liste diverse: 1" test "$RC" -eq 1
    uscita "stesso contenuto, altro ordine" "" env -C "$ro" "$X" "$t/lista a.txt" "$t/lista a.txt"
    vero "liste uguali: 0" test "$RC" -eq 0
    codice "file mancante: 2" 2 env -C "$ro" "$X" "$t/lista a.txt" "$t/manca"
    codice "pochi argomenti: 2" 2 env -C "$ro" "$X"
    chmod u+w "$ro"
}

p_12_7() {
    script ogni-cartella.sh || return
    local t a
    t=$(tmp)
    cp -R "$L/dati/progetti" "$t/p"
    a=$'== api\nnote delle api\n== sito web\nnote del sito\n== vuoto\nfalliti: 1'
    uscita "esegue in ogni cartella, anche con RADICE relativa" "$a" env -C "$t" "$X" p sh -c 'cat nota.txt 2>/dev/null'
    vero "un comando fallito dà codice 1" test "$RC" -eq 1
    mkdir "$t/nulla"
    uscita "nessuna sottocartella" "falliti: 0" "$X" "$t/nulla" true
    vero "...con codice 0" test "$RC" -eq 0
    codice "RADICE inesistente: 2" 2 "$X" "$t/manca" true
    codice "pochi argomenti: 2" 2 "$X" "$t/p"
    if (($(id -u) != 0)); then
        mkdir -p "$t/q/a" "$t/q/chiusa" "$t/q/z"
        chmod 000 "$t/q/chiusa"
        lancia env -C "$t" "$X" q touch segno
        chmod 755 "$t/q/chiusa"
        vero "cartella inaccessibile contata fra i falliti" test "$(campo falliti)" = 1
        vero "il comando non è partito nel posto sbagliato" test ! -e "$t/q/segno" -a ! -e "$t/segno"
        vero "le altre cartelle sono servite" test -e "$t/q/a/segno" -a -e "$t/q/z/segno"
    fi
}

# ---- Lezione 13 ------------------------------------------------------------

p_13_1() {
    script crea-struttura.sh || return
    local t n
    t=$(tmp)
    codice "N=12: codice 0" 0 "$X" "$t/la mia app" 12
    vero "nessun output" test -z "$OUT"
    n=$(find "$t/la mia app" -mindepth 3 -type d | wc -l)
    vero "2 ambienti x 12 nodi x 3 cartelle = 72" test "$n" -eq 72
    vero "web01 ha due cifre" test -d "$t/la mia app/prod/web01/conf"
    vero "arriva fino a web12" test -d "$t/la mia app/staging/web12/log"
    vero "non va oltre N" test ! -e "$t/la mia app/prod/web13"
    vero "niente graffe rimaste nei nomi" test -z "$(find "$t" -name '*[{}]*')"
    codice "rilanciato: ancora 0" 0 "$X" "$t/la mia app" 12
    codice "N=1" 0 "$X" "$t/uno" 1
    vero "...crea solo web01" test "$(find "$t/uno/prod" -mindepth 1 -maxdepth 1 | wc -l)" -eq 1
    codice "N=99" 0 "$X" "$t/tanti" 99
    vero "...arriva a web99" test -d "$t/tanti/prod/web99/bin"
    codice "N=0: 2" 2 "$X" "$t/zero" 0
    codice "N=100: 2" 2 "$X" "$t/cento" 100
    codice "N non numerico: 2" 2 "$X" "$t/x" dodici
    codice "argomenti mancanti: 2" 2 "$X" "$t/x"
    vero "con N sbagliato non crea nulla" test ! -e "$t/cento" -a ! -e "$t/x"
}

p_13_2() {
    script tabella.sh || return
    local a t
    t=$(tmp)
    a='UTENTE       HOME                        MB   QUOTA
anna         /home/anna                 512   12.5%
mario        /home/mario              20480   85.0%
utentelungon /home/utente prova           7    0.3%
TOTALE                                20999'
    uscita "tabella allineata" "$a" "$X" "$L/dati/spazio.txt"
    vero "codice 0" test "$RC" -eq 0
    printf 'zeno;/home/zeno;1;100\n' >"$t/uno.txt"
    uscita "una riga sola, quota al 100%" 'UTENTE       HOME                        MB   QUOTA
zeno         /home/zeno                   1  100.0%
TOTALE                                    1' "$X" "$t/uno.txt"
    codice "file mancante: 1" 1 "$X" "$t/manca.txt"
}

p_13_3() {
    script riesegui.sh || return
    local t reg riga cmd att ott
    t=$(tmp)
    reg=$t/registro.log
    printf '#!/usr/bin/env bash\nprintf "[%%s]" "$@"; echo\nexit 4\n' >"$t/mostra"
    chmod +x "$t/mostra"
    REGISTRO=$reg uscita "l'output del comando passa inalterato" "[a b][]" "$X" "$t/mostra" "a b" ""
    vero "esce con il codice del comando" test "$RC" -eq 4
    vero "scrive una riga nel registro" test "$(wc -l <"$reg" 2>/dev/null)" = 1
    REGISTRO=$reg lancia "$X" "$t/mostra" "due  spazi" "it's" '"doppie"' '$HOME' '*' $'a capo\nqui' ""
    att=$("$t/mostra" "due  spazi" "it's" '"doppie"' '$HOME' '*' $'a capo\nqui' "")
    vero "il registro ha una riga per comando" test "$(wc -l <"$reg")" -eq 2
    riga=$(tail -n 1 "$reg")
    vero "data, ora e codice all'inizio" corrisponde "$riga" '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2} 4 '
    cmd=${riga#* * }
    ott=$(cd "$t" && bash -c "$cmd" 2>&1)
    if [[ $ott == "$att" ]]; then
        passa "la riga registrata ricrea gli stessi argomenti"
    else
        boccia "la riga registrata ricrea gli stessi argomenti" "riga: $cmd" "atteso: $att" "ottenuto: $ott"
    fi
    REGISTRO=$reg lancia "$X" true
    vero "comando riuscito: codice 0 registrato" corrisponde "$(tail -n 1 "$reg")" '^[^ ]+ 0 '
    codice "senza argomenti: 2" 2 "$X"
}

# ---- Lezione 14 ------------------------------------------------------------

# ipc DESCRIZIONE ARGOMENTO RETE BROADCAST MASCHERA HOST
ipc() {
    local ind=${2%/*}
    interni "$X" "$2"
    local a="indirizzo: $ind
rete: $3
broadcast: $4
maschera: $5
host: $6"
    if [[ $OUT == "$a" && $RC -eq 0 ]]; then
        passa "$1"
    else
        boccia "$1" "--- atteso ---" "$a" "--- ottenuto (codice $RC) ---" "$OUT" "--- stderr ---" "${ERR:-(vuoto)}"
    fi
}

p_14_1() {
    script ip-calc.sh || return
    ipc "/22 a metà di un ottetto" 192.168.10.37/22 192.168.8.0 192.168.11.255 255.255.252.0 1022
    ipc "/8" 10.20.30.40/8 10.0.0.0 10.255.255.255 255.0.0.0 16777214
    ipc "/24" 172.16.5.1/24 172.16.5.0 172.16.5.255 255.255.255.0 254
    ipc "/31: due host" 10.1.2.3/31 10.1.2.2 10.1.2.3 255.255.255.254 2
    ipc "/32: un host" 10.1.2.3/32 10.1.2.3 10.1.2.3 255.255.255.255 1
    ipc "/0: tutto internet" 0.0.0.0/0 0.0.0.0 255.255.255.255 0.0.0.0 4294967294
    local e
    for e in 256.1.1.1/24 1.2.3/24 1.2.3.4 1.2.3.4/33 1.2.3.4/x 192.168.010.1/24 a.b.c.d/8 1.2.3.4.5/8 ""; do
        interni "$X" "$e"
        vero "rifiuta '$e' con 2" test "$RC" -eq 2
    done
    interni "$X" 1.2.3.4/8 5.6.7.8/8
    vero "due argomenti: 2" test "$RC" -eq 2
}

p_14_2() {
    script umana.sh || return
    local c
    for c in "0|0 B" "1023|1023 B" "1024|1.0 KiB" "1100|1.1 KiB" "1075|1.0 KiB" "1076|1.1 KiB" \
        "1536|1.5 KiB" "1048575|1.0 MiB" "1048576|1.0 MiB" "5368709120|5.0 GiB" \
        "1099511627776|1.0 TiB" "1125899906842624|1024.0 TiB"; do
        interni "$X" "${c%%|*}"
        if [[ $OUT == "${c#*|}" && $RC -eq 0 ]]; then
            passa "${c%%|*} -> ${c#*|}"
        else
            boccia "${c%%|*} -> ${c#*|}" "ottenuto (codice $RC): $OUT" "stderr: ${ERR:-(vuoto)}"
        fi
    done
    for c in -5 1.5 abc 1e3 ""; do
        interni "$X" "$c"
        vero "rifiuta '$c' con 2" test "$RC" -eq 2
    done
    interni "$X"
    vero "senza argomenti: 2" test "$RC" -eq 2
}

p_14_3() {
    script durata.sh || return
    local c
    for c in "59|00:00:59" "0|00:00:00" "3600|01:00:00" "86399|23:59:59" "86400|1g 00:00:00" \
        "93784|1g 02:03:04" "02:03:04|7384" "1g 02:03:04|93784" "08:09:00|29340" "00:00:09|9" "30g 00:00:00|2592000"; do
        local ing=${c%%|*}
        if [[ $ing == *g\ * ]]; then
            interni "$X" "${ing%% *}" "${ing#* }"
        else
            interni "$X" "$ing"
        fi
        if [[ $OUT == "${c#*|}" && $RC -eq 0 ]]; then
            passa "$ing -> ${c#*|}"
        else
            boccia "$ing -> ${c#*|}" "ottenuto (codice $RC): $OUT" "stderr: ${ERR:-(vuoto)}"
        fi
    done
    for c in 24:00:00 00:60:00 00:00:60 1:2:3 ab 12:00 -5 1.5; do
        interni "$X" "$c"
        vero "rifiuta '$c' con 2" test "$RC" -eq 2
    done
    interni "$X" xg 01:00:00
    vero "giorni non numerici: 2" test "$RC" -eq 2
    interni "$X"
    vero "senza argomenti: 2" test "$RC" -eq 2
}

# ---- Lezione 15 ------------------------------------------------------------

# caso DESCRIZIONE ATTESO ARGOMENTI...   (lancia "$X" senza PATH)
caso() {
    local d=$1 a=$2
    shift 2
    interni "$X" "$@"
    if [[ $OUT == "$a" && $RC -eq 0 ]]; then
        passa "$d"
    else
        boccia "$d" "--- atteso ---" "$a" "--- ottenuto (codice $RC) ---" "$OUT" "--- stderr ---" "${ERR:-(vuoto)}"
    fi
}

p_15_1() {
    script normalizza-nome.sh || return
    # Come al terminale della VM: con una lingua UTF-8 le lettere accentate sono un carattere solo.
    local -x LC_ALL=C.UTF-8
    caso "nome e cognome" mario.rossi "Mario Rossi"
    caso "spazi doppi e apostrofo" anna.mariadamico "  Anna   Maria  D'Amico "
    caso "più argomenti" mario.derossi Mario De Rossi
    caso "accenti" niccolo.fabbro "Niccolò Fabbrò"
    caso "trattino e cifre" annamaria.rossi007 "Anna-Maria Rossi 007"
    caso "una parola sola" admin "ADMIN"
    caso "un asterisco non porta dentro i nomi dei file" mario "Mario *"
    caso "parole che restano vuote non contano" rossi "' Rossi"
    caso "al massimo 32 caratteri" bartholomew.montgomeryfitzwillia "Bartholomew Montgomery-Fitzwilliam Smythe"
    interni "$X" '!!! ???'
    vero "non resta nulla: 1" test "$RC" -eq 1
    interni "$X"
    vero "senza argomenti: 2" test "$RC" -eq 2
}

p_15_2() {
    script maschera.sh || return
    local a
    a='login ok user=mario password=**** from 203.0.113.7
DB_PASSWORD:  ****  porta=5432
passwordless=yes
carta ************1111 scade
  	rientro con \\ barre e password=
Secret=**** secret=**** apiToken=****

numero 41111111111111112 troppo lungo
Il campo password non va
ultima riga token=****'
    INGRESSO=$L/dati/assistenza.log
    caso "copre i segreti e lascia il resto intatto" "$a"
    INGRESSO=/dev/null
    interni "$X"
    vero "stdin vuoto: nessun output, codice 0" test -z "$OUT" -a "$RC" -eq 0
}

p_15_3() {
    script versione.sh || return
    local c
    for c in "1.10 1.9 2" "1.9 1.10 1" "1.2 1.2.0 0" "1.2.0 1.2 0" "v2.0 1.99.99 2" "1.08 1.8 0" \
        "1.2.3 1.2.10 1" "10 9 2" "0.9 0.10 1" "V3 v3.0.0 0" "2.30.1 2.30 2" "0 0.0.1 1"; do
        set -- $c
        interni "$X" "$1" "$2"
        vero "$1 contro $2: $3" test "$RC" -eq "$3"
    done
    for c in 1..2 1.a "" 1.2- .1 vv1; do
        interni "$X" "$c" 1.0
        vero "rifiuta '$c' con 3" test "$RC" -eq 3
    done
    interni "$X" 1.0
    vero "un argomento solo: 3" test "$RC" -eq 3
    vero "non stampa nulla" test -z "$OUT"
}

p_15_4() {
    script parse-url.sh || return
    caso "il minimo" $'schema: https\nutente: -\nhost: example.com\nporta: 443\npercorso: /' https://example.com
    caso "tutto, in maiuscolo, con password" $'schema: https\nutente: mario\nhost: example.com\nporta: 8443\npercorso: /a/b?x=1' 'HTTPS://mario:segreta@Example.COM:8443/a/b?x=1'
    vero "la password non compare" test "${OUT/segreta/}" = "$OUT"
    caso "IPv6 con porta" $'schema: ssh\nutente: git\nhost: 2001:db8::1\nporta: 2222\npercorso: /repo.git' 'ssh://git@[2001:db8::1]:2222/repo.git'
    caso "IPv6 senza porta" $'schema: ftp\nutente: -\nhost: ::1\nporta: 21\npercorso: /pub' 'ftp://[::1]/pub'
    caso "una @ nel percorso non è un utente" $'schema: http\nutente: -\nhost: host\nporta: 80\npercorso: /u/@me' 'http://host/u/@me'
    caso "schema senza porta predefinita" $'schema: redis\nutente: -\nhost: cache\nporta: -\npercorso: /' 'redis://cache'
    caso "porta esplicita su schema sconosciuto" $'schema: redis\nutente: -\nhost: cache\nporta: 6379\npercorso: /' 'redis://cache:6379'
    local e
    for e in example.com 'https:///percorso' 'https://host:99999/' 'https://host:0/' 'https://host:ab/' 'https://[::1/x' 'https://mario@/' ""; do
        interni "$X" "$e"
        vero "rifiuta '$e' con 2" test "$RC" -eq 2
    done
    interni "$X"
    vero "senza argomenti: 2" test "$RC" -eq 2
}

# ---- Lezione 16 ------------------------------------------------------------

p_16_1() {
    script inventario.sh || return
    local t
    t=$(tmp)
    uscita "raggruppa per ruolo e per ambiente" $'cache (1): cache01\ndb (2): db01 db02\nweb (3): web01 web02 web03\nambienti: prod=4 test=2' "$X" "$L/dati/macchine.txt"
    vero "segnalazioni: codice 1" test "$RC" -eq 1
    vero "segnala il doppione alla riga 8" grep -q 'riga 8: host duplicato: web01' <<<"$ERR"
    vero "segnala la riga storta 9" grep -q 'riga 9' <<<"$ERR"
    printf 'b;x;prod\na;x;prod\n' >"$t/pulito.txt"
    uscita "file pulito" $'x (2): a b\nambienti: prod=2' "$X" "$t/pulito.txt"
    vero "...con codice 0" test "$RC" -eq 0
    codice "file mancante: 2" 2 "$X" "$t/manca.txt"
    codice "senza argomenti: 2" 2 "$X"
}

p_16_2() {
    script ini-get.sh || return
    local f=$L/dati/app.ini w=$L/dati/app-windows.ini
    uscita "valore semplice" db.interno "$X" "$f" db host
    uscita "chiave ripetuta in una sezione riaperta: vale l'ultima" 6432 "$X" "$f" db porta
    uscita "; e # dentro il valore restano" 'a;b=c#d' "$X" "$f" db password
    uscita "sezione con spazi nelle quadre, spazi intorno all'=" cache.interno "$X" "$f" cache host
    uscita "la stessa chiave in un'altra sezione" 6379 "$X" "$f" cache porta
    uscita "sezione vuota, prima delle quadre" demo "$X" "$f" "" nome
    codice "chiave in un'altra sezione: 1" 1 "$X" "$f" db nome
    codice "maiuscole diverse: 1" 1 "$X" "$f" db HOST
    codice "sezione inesistente: 1" 1 "$X" "$f" web host
    codice "un commento non è una chiave: 1" 1 "$X" "$f" cache '# commento rientrato'
    uscita "file di Windows: niente \\r" db.interno "$X" "$w" db host
    uscita "file di Windows, sezione con spazi" 6379 "$X" "$w" cache porta
    codice "file mancante: 2" 2 "$X" "$f.manca" db host
    codice "argomenti mancanti: 2" 2 "$X" "$f" db
}

p_16_3() {
    script doppioni.sh || return
    local a t
    t=$(tmp)
    a='dati/foto/a capo?qui.txt
dati/foto/f.txt

dati/foto/copia di mare.jpg
dati/foto/vacanze/mare.jpg
dati/foto/vecchie/mare (1).jpg

dati/foto/doc/relazione finale.txt
dati/foto/doc/relazione.txt'
    uscita "gruppi di doppioni" "$a" "$X" dati/foto
    vero "doppioni trovati: 1" test "$RC" -eq 1
    printf 'a\n' >"$t/uno"
    printf 'b\n' >"$t/due"
    : >"$t/vuoto"
    : >"$t/vuoto2"
    uscita "nessun doppione, e i file vuoti non contano" "" "$X" "$t"
    vero "...codice 0" test "$RC" -eq 0
    codice "cartella mancante: 2" 2 "$X" "$t/manca"
    codice "senza argomenti: 2" 2 "$X"
}

# carica NOME_ARRAY FILE: carica la libreria in una shell nuova, nella cartella di FILE,
# e stampa l'array,
# le variabili globali nuove e il codice restituito.
carica() {
    lancia env -C "${2%/*}" bash -c '
        source "$1" || exit 99
        declare -A '"$1"'=()
        __prima=$(compgen -v)
        carica_conf "$2" '"$1"'
        __rc=$?
        __dopo=$(compgen -v)
        for __k in "${!'"$1"'[@]}"; do printf "%s=%s\n" "$__k" "${'"$1"'[$__k]}"; done | LC_ALL=C sort
        echo "rc=$__rc"
        comm -13 <(sort <<<"$__prima") <(sort <<<"$__dopo") | grep -vxE "__.*|BASH_.*|_" | sed "s/^/globale nuova: /"
        echo "viva"
    ' _ "$X" "$2"
}

p_16_4() {
    script carica-conf.sh || return
    local t a n
    t=$(tmp)
    cp "$L/dati/app.conf" "$t/app.conf"
    a='COMANDO=$(touch pwned)
MESSAGGIO=ciao a tutti
NOME=demo
PORTA=8080
RIENTRO=si
SINGOLE=$HOME resta così
URL=http://host/?a=1&b=2
VUOTA=
rc=2
viva'
    for n in conf riga valore chiave k v; do
        carica "$n" "$t/app.conf"
        if [[ $OUT == "$a" ]]; then
            passa "carica i valori in un array chiamato '$n'"
        else
            boccia "carica i valori in un array chiamato '$n'" "--- atteso ---" "$a" "--- ottenuto ---" "$OUT" "--- stderr ---" "${ERR:-(vuoto)}"
        fi
    done
    vero "nessun comando eseguito dal file" test ! -e "$t/pwned" -a ! -e "$L/pwned"
    vero "segnala la riga 9" grep -q 'riga 9' <<<"$ERR"
    vero "segnala la riga 10" grep -q 'riga 10' <<<"$ERR"
    printf 'A=1\n# solo un commento\n\nB="2"\n' >"$t/buono.conf"
    carica conf "$t/buono.conf"
    vero "file valido: restituisce 0" test "$OUT" = $'A=1\nB=2\nrc=0\nviva'
    carica conf "$t/manca.conf"
    vero "file mancante: restituisce 1, array vuoto, shell viva" test "$OUT" = $'rc=1\nviva'
}

# ---- Lezione 17 ------------------------------------------------------------

# Casi per regex.txt: "+" deve corrispondere, "-" no. Uno per riga.
declare -A KATA_17=(
    [cifre]=$'+0\n+123\n+007\n-\n-12a\n- 1\n-1 2'
    [intero]=$'+0\n+-5\n+42\n++7\n-007\n---1\n-1.5\n-\n--\n-+'
    [colore]=$'+#fff\n+#A0b1C2\n+#000000\n-#ffff\n-fff\n-#ggg\n-#12345'
    [ipv4]=$'+0.0.0.0\n+255.255.255.255\n+192.168.1.10\n+10.0.0.5\n-256.1.1.1\n-1.2.3\n-01.2.3.4\n-1.2.3.4.\n-1.2.3.4.5\n-300.0.0.0\n-1..2.3'
    [mac]=$'+52:54:00:12:34:56\n+52-54-00-AB-cd-EF\n-52:54-00:12:34:56\n-5254.0012.3456\n-52:54:00:12:34\n-52:54:00:12:34:5g'
    [data]=$'+2026-11-03\n+2024-02-29\n+1999-12-31\n-2026-13-01\n-2026-1-3\n-2026-00-10\n-2026-11-32\n-2026-11-00\n-26-11-03'
    [ora]=$'+00:00\n+23:59\n+09:05\n+19:30\n-24:00\n-9:05\n-12:60\n-12:5'
    [utente]=$'+mario\n+_svc\n+web-01\n+samba$\n+a\n+abcdefghijklmnopqrstuvwxyz012345\n-Mario\n-1abc\n-a b\n-abcdefghijklmnopqrstuvwxyz0123456\n-ma$rio\n-'
    [email]=$'+a.b@example.com\n+x+tag@mail.co.uk\n+nome_cognome@sub.dominio.it\n-a@b\n-@x.com\n-a@@x.com\n-a@x.c\n-a b@x.com\n-a@x.'
    [semver]=$'+1.0.0\n+2.30.1-rc1\n+0.0.0\n+1.2.3-alpha.1\n-1.0\n-01.2.3\n-1.2.3-\n-1.2.03\n-v1.2.3'
    [assoluto]=$'+/\n+/etc\n+/home/mario/file.txt\n+/a/..b/c\n+/a/b../c\n-etc/x\n-//etc\n-/a/../b\n-/a//b\n-/..\n-/a/..'
    [vuota]=$'+\n+   \n+\t \n+# commento\n+  #x\n-a # b\n-x\n- x'
    [porta]=$'+1\n+80\n+8080\n+65535\n+65000\n+59999\n-0\n-65536\n-70000\n-080\n-655350'
    [host]=$'+web01\n+a.b-c.example\n+A1\n+x\n-\n--web\n-web-\n-a..b\n-un_host\n-.web\n-web.'
)

p_17_0() {
    local f=$L/regex.txt nome re caso testo err
    if [[ ! -r $f ]]; then
        boccia "regex.txt esiste" "manca $f: rilancia ./prepara.sh 17"
        return
    fi
    for nome in cifre intero colore ipv4 mac data ora utente email semver assoluto vuota porta host; do
        re=$(sed -n "s/^$nome //p" "$f" | head -n 1)
        if [[ -z $re ]]; then
            boccia "$nome" "nessuna espressione: scrivila dopo il nome, separata da uno spazio"
            continue
        fi
        err=()
        while IFS= read -r caso; do
            testo=${caso:1}
            if [[ ${caso:0:1} == + ]]; then
                grep -Exq -- "$re" <<<"$testo" 2>/dev/null || err+=("dovrebbe accettare: '$testo'")
            else
                grep -Exq -- "$re" <<<"$testo" 2>/dev/null && err+=("dovrebbe rifiutare: '$testo'")
            fi
        done <<<"${KATA_17[$nome]}"
        if grep -Eq -- "$re" </dev/null 2>/dev/null; (($? == 2)); then
            err=("espressione non valida per grep -E: $re")
        fi
        if ((${#err[@]} == 0)); then passa "$nome"; else boccia "$nome" "${err[@]}"; fi
    done
}

p_17_1() {
    script estrai-errori.sh || return
    local f=$L/dati/app.log
    uscita "eventi ERROR completi" '2026-11-03 02:14:07 ERROR connessione al database fallita
java.net.ConnectException: Connection refused
    at db.Pool.connect(Pool.java:42)
    at app.Main.main(Main.java:7)
--
2026-11-03 02:15:00 ERROR timeout sulla coda
--
2026-11-03 02:17:00 ERROR disco pieno
Caused by: java.io.IOException: No space left on device' "$X" "$f"
    vero "trovati: codice 0" test "$RC" -eq 0
    uscita "un altro livello, con righe che sembrano inizi ma non lo sono" '2026-11-03 02:14:30 WARN coda lenta
    at app.ErrorHandler.handle(ErrorHandler.java:3)
  2026-11-03 02:14:35 ERROR rientrata, fa parte dell'"'"'avviso' "$X" "$f" WARN
    uscita "il livello è una parola esatta" '2026-11-03 02:14:31 ERRORE messaggio da un modulo italiano' "$X" "$f" ERRORE
    codice "livello assente: 1" 1 "$X" "$f" DEBUG
    codice "file mancante: 2" 2 "$X" "$f.manca"
    codice "senza argomenti: 2" 2 "$X"
}

p_17_2() {
    script log-a-csv.sh || return
    local t
    t=$(tmp)
    uscita "converte il log" 'ip,data,metodo,percorso,stato,byte,agente
203.0.113.7,2026-11-02 09:14:03,GET,/index.html,200,5120,Mozilla/5.0 (X11; Linux)
198.51.100.23,2026-11-02 09:15:10,POST,/login,302,0,"curl/8.0, test"
192.0.2.44,2026-11-02 10:00:00,,,400,0,-
192.0.2.10,2026-12-03 23:59:59,GET,"/cerca?q=a,b",200,99,"Bot ""strano"" 1.0"
10.0.0.5,2027-01-04 00:00:01,HEAD,/,200,0,Wget' "$X" "$L/dati/access.log"
    vero "una riga saltata: codice 1" test "$RC" -eq 1
    vero "...e la segnala" grep -q 'riga 5' <<<"$ERR"
    head -n 1 "$L/dati/access.log" >"$t/una.log"
    lancia "$X" "$t/una.log"
    vero "tutto riconosciuto: codice 0" test "$RC" -eq 0
    codice "file mancante: 2" 2 "$X" "$t/manca.log"
}

# ---- Lezione 18 ------------------------------------------------------------

p_18_1() {
    script genera-vhost.sh || return
    local a
    a='# generato da genera-vhost.sh: non modificare a mano
server {
    listen 8080;
    server_name sito.example;
    root "/srv/www/sito uno";
    access_log /var/log/nginx/sito.example.log;

    location / {
        try_files $uri $uri/ =404;
    }

    location /stato {
        return 200 "ok da $hostname\n";
    }
}'
    uscita "il blocco completo, con le variabili di nginx intatte" "$a" "$X" sito.example 8080 "/srv/www/sito uno"
    vero "codice 0" test "$RC" -eq 0
    uscita "altri valori" "${a//sito.example/api-2.lab}" "$X" api-2.lab 8080 "/srv/www/sito uno"
    lancia "$X" sito.example 8443 '/srv/$HOME/`id`'
    vero "una RADICE con \$ e \` resta testo" grep -qF 'root "/srv/$HOME/`id`";' <<<"$OUT"
    local e
    for e in "Sito 80 /srv" "sito 0 /srv" "sito 65536 /srv" "sito 80a /srv" "sito 80 relativa" "sito_x 80 /srv"; do
        set -- $e
        lancia "$X" "$1" "$2" "$3"
        vero "rifiuta '$e' con 2 e stdout vuoto" test "$RC" -eq 2 -a -z "$OUT"
    done
    codice "argomenti mancanti: 2" 2 "$X" sito 80
}

p_18_2() {
    script con-log.sh || return
    local t f
    t=$(tmp)
    f=$t/registro.log
    cat >"$t/prova" <<'PROVA'
#!/usr/bin/env bash
printf 'uno\ndue\n'
for i in $(seq 1 200); do echo "errore $i" >&2; done
printf 'senza a capo'
exit 3
PROVA
    chmod +x "$t/prova"
    echo "riga di prima" >"$f"
    uscita "lo stdout del comando arriva inalterato" $'uno\ndue\nsenza a capo' "$X" "$f" "$t/prova"
    vero "esce con il codice del comando" test "$RC" -eq 3
    vero "lo stderr resta su stderr" grep -qx 'errore 200' <<<"$ERR"
    vero "...e non si mescola allo stdout" test "${OUT/errore/}" = "$OUT"
    vero "il file conserva ciò che c'era" test "$(head -n 1 "$f")" = "riga di prima"
    vero "righe dello stdout con ora ed etichetta" grep -qE '^[0-9]{2}:[0-9]{2}:[0-9]{2} out\| due$' "$f"
    vero "anche l'ultima riga senza a capo" grep -qE '^[0-9]{2}:[0-9]{2}:[0-9]{2} out\| senza a capo$' "$f"
    vero "tutte le 200 righe di stderr, già scritte all'uscita" test "$(grep -cE '^[0-9:]{8} err\| errore [0-9]+$' "$f")" -eq 200
    vero "l'ultima riga è la fine, con il codice" corrisponde "$(tail -n 1 "$f")" '^[0-9]{2}:[0-9]{2}:[0-9]{2} fine codice 3$'
    printf 'da stdin\n' >"$t/ingresso"
    INGRESSO=$t/ingresso
    uscita "lo stdin passa al comando" "da stdin" "$X" "$t/altro.log" cat
    INGRESSO=/dev/null
    vero "comando riuscito: fine codice 0" corrisponde "$(tail -n 1 "$t/altro.log")" ' fine codice 0$'
    codice "pochi argomenti: 2" 2 "$X" "$f"
}

# chiede RISPOSTE CODICE_ATTESO DESCRIZIONE ARGOMENTI...
chiede() {
    local r=$1 a=$2 d=$3 t
    shift 3
    t=$(tmp)
    printf '%b' "$r" >"$t/in"
    INGRESSO=$t/in lancia "$X" "$@"
    if [[ $RC -eq $a && -z $OUT ]]; then
        passa "$d"
    else
        boccia "$d" "codice atteso $a, ottenuto $RC" "stdout: ${OUT:-(vuoto)}" "stderr: ${ERR:-(vuoto)}"
    fi
}

p_18_3() {
    script chiedi.sh || return
    chiede 'sì\n' 0 "sì: 0" "Procedo?"
    chiede 'SI\n' 0 "SI: 0" "Procedo?"
    chiede '  yes  \n' 0 "yes con spazi: 0" "Procedo?"
    chiede 'No\n' 1 "No: 1" "Procedo?"
    chiede 'n' 1 "n senza a capo: 1" "Procedo?"
    chiede '\n' 1 "riga vuota: vale il predefinito n" "Procedo?" n
    chiede '\n' 0 "riga vuota: vale il predefinito s" "Procedo?" s
    chiede '\n\ns\n' 0 "riga vuota senza predefinito: richiede" "Procedo?"
    chiede 'boh\nforse\nn\n' 1 "due risposte storte, poi n: 1" "Procedo?"
    vero "...segnalandole su stderr" test "$(grep -c 'rispondi s o n' <<<"$ERR")" -eq 2
    vero "...e la domanda sta su stderr" grep -qF 'Procedo? [s/n]' <<<"$ERR"
    chiede 'a\nb\nc\ns\n' 2 "tre risposte storte: 2" "Procedo?"
    chiede '' 0 "stdin vuoto con predefinito s: 0" "Procedo?" s
    vero "...e la domanda mostra il predefinito" grep -qF '[S/n]' <<<"$ERR"
    chiede '' 2 "stdin vuoto senza predefinito: 2" "Procedo?"
    chiede 's\n' 2 "predefinito non valido: 2" "Procedo?" forse
    chiede '' 2 "senza argomenti: 2"
    local inizio=$SECONDS
    lancia bash -c 'exec "$@" < <(sleep 6)' _ env CHIEDI_TEMPO=1 "$X" "Procedo?" n
    vero "nessuna risposta entro CHIEDI_TEMPO: predefinito n" test "$RC" -eq 1
    vero "...senza aspettare oltre" test $((SECONDS - inizio)) -le 4
}

# ---- Lezione 19 ------------------------------------------------------------

p_19_1() {
    script somma-usato.sh || return
    uscita "somma la colonna Used" "usati: 7801405" "$X" "$L/dati/df.txt"
    vero "il file non ha più i fine riga di Windows" test -z "$(grep -l $'\r' "$X")"
}

p_19_2() {
    script stato-servizio.sh || return
    local PATH=$L/dati/bin:$PATH
    uscita "servizio attivo" "sshd: attivo" "$X" sshd
    vero "...codice 0" test "$RC" -eq 0
    uscita "servizio fermo" "httpd: fermo (inactive)" "$X" httpd
    vero "...codice 1" test "$RC" -eq 1
    uscita "servizio sconosciuto" "boh: fermo (unknown)" "$X" boh
    vero "...codice 1" test "$RC" -eq 1
}

p_19_3() {
    script trova-grandi.sh || return
    local d="$L/dati/grandi/cartella con spazi"
    uscita "soglia predefinita di 10 MB" "$d/grande.img
$d/sotto/enorme.img" "$X" "$d"
    uscita "soglia esplicita" "$d/sotto/enorme.img" "$X" "$d" 20
    uscita "soglia bassa" "$d/grande.img
$d/piccolo.img
$d/sotto/enorme.img" "$X" "$d" 0
    codice "senza cartella: 2" 2 "$X"
    vero "...e senza cercare altrove" test -z "$OUT"
}

p_19_4() {
    script archivia.sh || return
    local t
    t=$(tmp)
    mkdir -p "$t/le copie" "$t/da archiviare/sito web"
    echo pagina >"$t/da archiviare/sito web/index.html"
    uscita "percorsi relativi con spazi" "le copie/archivio.tar.gz" env -C "$t" "$X" "da archiviare/sito web" "le copie"
    vero "codice 0" test "$RC" -eq 0
    vero "l'archivio contiene la cartella" test "$(tar -tzf "$t/le copie/archivio.tar.gz" 2>/dev/null | sort | head -n 1)" = "sito web/"
    lancia env -C "$t" "$X" "da archiviare/sito web" "non esiste"
    vero "DEST mancante: codice 1" test "$RC" -eq 1
    vero "...e nessun archivio altrove" test -z "$(find "$t" -name archivio.tar.gz ! -path "$t/le copie/*")"
}

p_19_5() {
    script ha-errori.sh || return
    uscita "solo i file con ERROR" "a.log
c con spazi.log" env -C "$L/dati/log" "$X" a.log b.log "c con spazi.log"
    vero "trovati: codice 1" test "$RC" -eq 1
    uscita "nessun errore" "" env -C "$L/dati/log" "$X" b.log
    vero "...codice 0" test "$RC" -eq 0
}

p_19_6() {
    script fine-mese.sh || return
    local c
    for c in "2026-08-09 22" "2026-09-08 22" "2026-02-08 20" "2024-02-29 0" "2026-12-31 0" "2026-11-03 27" "2026-01-01 30"; do
        set -- $c
        uscita "$1: $2 giorni" "$2" "$X" "$1"
    done
    codice "data non valida: 2" 2 "$X" 2026-13-45
    codice "senza argomenti: 2" 2 "$X"
}

# Quattro versioni difettose di versione.sh: ognuna risponde come quella dello
# studente, salvo un difetto tipico.
scrivi_mutanti_19() {
    local d=$1 vera=$2
    cat >"$d/testo" <<MUT
#!/usr/bin/env bash
# Difetto: confronta le versioni come testo.
if [[ \$1 =~ [0-9]{2} || \$2 =~ [0-9]{2} ]] && [[ \$1 =~ ^v?[0-9.]+\$ && \$2 =~ ^v?[0-9.]+\$ ]]; then
    a=\${1#[vV]} b=\${2#[vV]}
    [[ \$a == "\$b" ]] && exit 0
    [[ \$a < \$b ]] && exit 1
    exit 2
fi
exec "$vera" "\$@"
MUT
    cat >"$d/corta" <<MUT
#!/usr/bin/env bash
# Difetto: una versione con meno numeri sembra più vecchia.
a=\${1//[^.]/} b=\${2//[^.]/}
if [[ \$1 =~ ^v?[0-9.]+\$ && \$2 =~ ^v?[0-9.]+\$ && \${#a} -ne \${#b} ]]; then
    (( \${#a} < \${#b} )) && exit 1
    exit 2
fi
exec "$vera" "\$@"
MUT
    cat >"$d/accetta" <<MUT
#!/usr/bin/env bash
# Difetto: non controlla l'ingresso.
if [[ \$# -ne 2 || ! \$1 =~ ^[vV]?[0-9]+(\.[0-9]+)*\$ || ! \$2 =~ ^[vV]?[0-9]+(\.[0-9]+)*\$ ]]; then exit 0; fi
exec "$vera" "\$@"
MUT
    cat >"$d/ottale" <<MUT
#!/usr/bin/env bash
# Difetto: un numero con lo zero davanti fa fallire il conto.
if [[ \$1 =~ (^|[.vV])0[0-9] || \$2 =~ (^|[.vV])0[0-9] ]]; then
    echo "versione: valore troppo grande per la base" >&2
    exit 1
fi
exec "$vera" "\$@"
MUT
    chmod +x "$d"/*
}

p_19_7() {
    local lib=$L/prova-lib.sh
    if [[ ! -r $lib ]]; then
        boccia "prova-lib.sh esiste" "manca $lib"
        return
    fi
    lancia bash -c '
        source "$1" || exit 99
        assert_eq a a "uguali"
        assert_eq a "b c" "diversi"
        assert_code 0 "vero" true
        assert_code 1 "codice" sh -c "echo rumore; echo rumore >&2; exit 2"
        assert_code 0 "spazi negli argomenti" test "a  b" = "a  b"
        riepilogo
    ' _ "$lib"
    local a="ok - uguali
NO - diversi: atteso 'a', ottenuto 'b c'
ok - vero
NO - codice: codice atteso 1, ottenuto 2
ok - spazi negli argomenti
passate: 3, fallite: 2"
    if [[ $OUT == "$a" ]]; then passa "la libreria riporta prove riuscite e fallite"; else boccia "la libreria riporta prove riuscite e fallite" "--- atteso ---" "$a" "--- ottenuto ---" "$OUT" "--- stderr ---" "${ERR:-(vuoto)}"; fi
    vero "riepilogo con fallite: restituisce 1" test "$RC" -eq 1
    vero "assert_code non mostra l'output del comando" test "${ERR/rumore/}" = "$ERR"
    lancia bash -c 'source "$1"; assert_eq x x uno; assert_code 3 due sh -c "exit 3"; riepilogo' _ "$lib"
    vero "tutto riuscito: passate 2, fallite 0, restituisce 0" test "$(tail -n 1 <<<"$OUT")" = "passate: 2, fallite: 0" -a "$RC" -eq 0
    script test-versione.sh || return
    local vera=$PALESTRA/l15/versione.sh t m
    if [[ ! -x $vera ]]; then
        boccia "c'è la tua versione.sh della lezione 15" "manca $vera: risolvi prima il problema 3 della lezione 15"
        return
    fi
    lancia "$X" "$vera"
    vero "sulla tua versione.sh i test passano" test "$RC" -eq 0
    vero "...e sono almeno dieci" test "$(grep -cE '^(ok|NO) - ' <<<"$OUT")" -ge 10
    t=$(tmp)
    scrivi_mutanti_19 "$t" "$vera"
    for m in testo corta accetta ottale; do
        lancia "$X" "$t/$m"
        vero "i test scoprono la versione difettosa '$m' ($(sed -n 2p "$t/$m" | cut -c3-))" test "$RC" -ne 0
    done
}

p_19_8() {
    script veloce.sh || return
    local t f orig=$L/dati/lento-originale.sh inizio fine ms
    t=$(tmp)
    head -n 1500 "$L/dati/grande.log" >"$t/piccolo.log"
    {
        for ip in 192.0.2.9 192.0.2.10 192.0.2.1 198.51.100.7 203.0.113.70 203.0.113.8 10.0.0.5 10.0.0.50 10.0.0.6 192.0.2.2 192.0.2.3 192.0.2.30; do
            printf '%s - - [02/Nov/2026:10:00:00 +0100] "GET / HTTP/1.1" 404 10 "-" "a"\n' "$ip"
        done
        printf '%s - - [02/Nov/2026:10:00:00 +0100] "GET / HTTP/1.1" 200 10 "-" "a"\n' 192.0.2.99 192.0.2.99
        printf '%s - - [02/Nov/2026:10:00:00 +0100] "GET / HTTP/1.1" 503 10 "-" "a"\n' 10.0.0.5 192.0.2.10
        printf '\n'
    } >"$t/pareggi.log"
    printf '%s - - [02/Nov/2026:10:00:00 +0100] "GET / HTTP/1.1" 200 1 "-" "a"\n' 192.0.2.1 >"$t/nessuno.log"
    for f in piccolo pareggi nessuno; do
        uscita "stesso output di lento.sh su $f.log" "$("$orig" "$t/$f.log")" "$X" "$t/$f.log"
    done
    inizio=$(date +%s%N)
    LIMITE=10 lancia "$X" "$L/dati/grande.log"
    fine=$(date +%s%N)
    ms=$(((fine - inizio) / 1000000))
    vero "sul file grande: sotto i 3 secondi (impiegati ${ms} ms)" test "$ms" -lt 3000
    vero "...e stampa dieci righe" test "$(wc -l <<<"$OUT")" -eq 10
}

p_19_9() {
    local lib=$L/traccia-errori.sh t
    if [[ ! -r $lib ]]; then
        boccia "traccia-errori.sh esiste" "manca $lib"
        return
    fi
    t=$(tmp)
    cat >"$t/prova.sh" <<'PROVA'
#!/usr/bin/env bash
source "$TRACCIA"
interna() {
    echo "prima"
    if false; then echo mai; fi
    grep -q nulla /dev/null || true
    false
    echo "mai qui"
}
esterna() {
    interna
}
echo inizio
esterna
echo "mai qui"
PROVA
    cat >"$t/prova2.sh" <<'PROVA'
#!/usr/bin/env bash
source "$TRACCIA"
echo uno
ls /nessuno/percorso
echo "mai qui"
PROVA
    chmod +x "$t"/*.sh
    TRACCIA=$lib uscita "si ferma al primo errore vero" $'inizio\nprima' "$t/prova.sh"
    vero "...con il suo codice" test "$RC" -eq 1
    local a="ERRORE: 'false' è uscito con 1
  in prova.sh:7, nella funzione interna
  chiamata da prova.sh:11, nella funzione esterna
  chiamata da prova.sh:14"
    if [[ $ERR == "$a" ]]; then passa "traccia completa su stderr"; else boccia "traccia completa su stderr" "--- attesa ---" "$a" "--- ottenuta ---" "${ERR:-(vuota)}"; fi
    TRACCIA=$lib lancia "$t/prova2.sh"
    vero "fuori dalle funzioni: codice del comando" test "$RC" -eq 2
    vero "...e traccia di un livello" test "$(grep -v '^ls:' <<<"$ERR")" = "ERRORE: 'ls /nessuno/percorso' è uscito con 2
  in prova2.sh:4"
}

# ---- Lezione 20 ------------------------------------------------------------

p_20_1() {
    script paralleli.sh || return
    local t a h inizio ms
    t=$(tmp)
    cat >"$t/lavoro" <<'LAV'
#!/usr/bin/env bash
c=$CONTA
exec 9>>"$c.lock"
flock 9; n=$(( $(cat "$c" 2>/dev/null || echo 0) + 1 )); echo "$n" >"$c"; echo "$n" >>"$c.max"; flock -u 9
echo "inizio $1"
echo "avviso $1" >&2
sleep "${DURATA:-1}"
echo "fine $1"
flock 9; n=$(( $(cat "$c") - 1 )); echo "$n" >"$c"; flock -u 9
[[ $1 == rotta* ]] && exit 1
exit 0
LAV
    chmod +x "$t/lavoro"
    printf '%s\n' '# elenco' m1 m2 '' m3 rotta m5 m6 >"$t/elenco"
    a=
    for h in m1 m2 m3 rotta m5 m6; do a+="== $h"$'\n'"inizio $h"$'\n'"avviso $h"$'\n'"fine $h"$'\n'; done
    a+="falliti: 1"
    inizio=$(date +%s%N)
    CONTA=$t/c3 uscita "output di ogni macchina in ordine, senza mescolarsi" "$a" "$X" 3 "$t/elenco" "$t/lavoro"
    ms=$((($(date +%s%N) - inizio) / 1000000))
    vero "un fallimento: codice 1" test "$RC" -eq 1
    vero "al massimo 3 lavori insieme" test "$(sort -n "$t/c3.max" | tail -n 1)" -le 3
    vero "...e davvero 3 insieme" test "$(sort -n "$t/c3.max" | tail -n 1)" -eq 3
    vero "6 lavori da 1 s, 3 alla volta: circa 2 s (impiegati $ms ms)" test "$ms" -lt 3800
    CONTA=$t/c1 lancia "$X" 1 "$t/elenco" "$t/lavoro"
    vero "N=1: uno alla volta" test "$(sort -n "$t/c1.max" | tail -n 1)" -eq 1
    printf 'a\nb\n' >"$t/due"
    CONTA=$t/c9 uscita "N più grande delle macchine, nessun fallimento" $'== a\ninizio a\navviso a\nfine a\n== b\ninizio b\navviso b\nfine b\nfalliti: 0' "$X" 9 "$t/due" "$t/lavoro"
    vero "...codice 0" test "$RC" -eq 0
    codice "N=0: 2" 2 "$X" 0 "$t/due" "$t/lavoro"
    codice "N non numerico: 2" 2 "$X" tre "$t/due" "$t/lavoro"
    codice "file mancante: 2" 2 "$X" 2 "$t/manca" "$t/lavoro"
    codice "pochi argomenti: 2" 2 "$X" 2 "$t/due"
}

p_20_2() {
    script segui-log.sh || return
    local t f bg rc
    t=$(tmp)
    f=$t/app.log
    echo "vecchio ERRORE grave" >"$f"
    (PATH=$GUARDIA:$PATH timeout 25 "$X" "$f" 'ERRORE [a-z]+' 3 >"$t/out" 2>"$t/err" </dev/null; echo $? >"$t/rc") &
    bg=$!
    sleep 1.5
    echo "riga ERRORE uno" >>"$f"
    echo "riga normale" >>"$f"
    sleep 1
    vero "l'allarme arriva subito, non a fine programma" grep -qx 'ALLARME: riga ERRORE uno' "$t/out"
    mv "$f" "$f.1"
    : >"$f"
    sleep 2.5
    printf '%s\n' "ERRORE due" "riga normale" "ERRORE tre" >>"$f"
    local inizio=$SECONDS
    wait "$bg"
    rc=$(cat "$t/rc")
    vero "segue anche il file nuovo, e si ferma a MAX" test "$(cat "$t/out")" = $'ALLARME: riga ERRORE uno\nALLARME: ERRORE due\nALLARME: ERRORE tre'
    vero "termina con codice 0" test "$rc" -eq 0
    vero "...entro pochi secondi dall'ultimo allarme" test $((SECONDS - inizio)) -le 4
    sleep 0.5
    if pgrep -f -- "$f" >/dev/null; then
        boccia "non lascia processi attivi" "ancora vivi: $(pgrep -af -- "$f" | head -n 3 | tr '\n' ' ')"
        pkill -f -- "$f"
    else
        passa "non lascia processi attivi"
    fi
    codice "file inesistente: 2" 2 "$X" "$t/manca.log" ERRORE
    codice "argomenti mancanti: 2" 2 "$X" "$f"
}

p_20_3() {
    script disco-fantasma.sh || return
    local t pid
    t=$(tmp)
    bash -c 'exec 3<>"$1" 4<>"$2" 5<"$1"; head -c 5000000 /dev/zero >&3; head -c 1000000 /dev/zero >&4; exec sleep 30' _ "$t/grande log.txt" "$t/piccolo.txt" &
    pid=$!
    sleep 0.5
    rm -f "$t/grande log.txt" "$t/piccolo.txt"
    lancia "$X"
    vero "trova il file grande, una volta sola" test "$(grep -cxF "$pid sleep 5000000 $t/grande log.txt" <<<"$OUT")" -eq 1
    vero "trova il file piccolo" grep -qxF "$pid sleep 1000000 $t/piccolo.txt" <<<"$OUT"
    vero "dal più grande" test "$(grep -nF "$t/grande" <<<"$OUT" | cut -d: -f1)" -lt "$(grep -nF "$t/piccolo" <<<"$OUT" | cut -d: -f1)"
    vero "in fondo il totale" corrisponde "$(tail -n 1 <<<"$OUT")" '^totale: [0-9]+$'
    vero "...che li comprende" test "$(tail -n 1 <<<"$OUT" | cut -d' ' -f2)" -ge 6000000
    vero "trovati: codice 0" test "$RC" -eq 0
    kill "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    mkdir -p "$t/proc-vuoto"
    PROC=$t/proc-vuoto lancia "$X"
    vero "niente da trovare: codice 1 e nessun output" test "$RC" -eq 1 -a -z "$OUT"
}

p_20_4() {
    script proc-info.sh || return
    local t pid genitore
    t=$(tmp)
    printf '#!/bin/bash\nsleep 30\n' >"$t/attesa"
    chmod +x "$t/attesa"
    env -i CIAO='a b' VUOTA= PATH=/usr/bin:/bin bash -c 'cd "$1" && exec "$1/attesa" "a b" ""' _ "$t" &
    pid=$!
    sleep 0.5
    genitore=$(ps -o ppid= -p "$pid" | tr -d ' ')
    uscita "descrive il processo" "pid: $pid
comando: attesa
argomenti: [/bin/bash] [$t/attesa] [a b] []
genitore: $genitore
utente: $(id -un)
cartella: $t" "$X" "$pid"
    vero "codice 0" test "$RC" -eq 0
    lancia "$X" "$pid" CIAO
    vero "una variabile con spazi dall'ambiente del processo" test "$(tail -n 1 <<<"$OUT")" = "CIAO=a b"
    lancia "$X" "$pid" VUOTA
    vero "una variabile vuota esiste" test "$(tail -n 1 <<<"$OUT")" = "VUOTA=" -a "$RC" -eq 0
    lancia "$X" "$pid" HOME
    vero "una variabile assente: codice 1" test "$RC" -eq 1
    kill "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    codice "PID inesistente: 2" 2 "$X" 999999999
    codice "senza argomenti: 2" 2 "$X"
}

p_20_5() {
    script lancia-lungo.sh || return
    local t inizio ms pid sid
    t=$(tmp)
    inizio=$(date +%s%N)
    setsid -w bash -c 'echo $$ >"$1/sid"; cd "$1" && LOG="$1/il log" "$2" bash -c "echo ciao; echo errore >&2; exec sleep 30" >"$1/out" 2>"$1/err"; echo $? >"$1/rc"' _ "$t" "$X" </dev/null
    ms=$((($(date +%s%N) - inizio) / 1000000))
    pid=$(cat "$t/out") sid=$(cat "$t/sid")
    vero "torna subito (impiegati $ms ms)" test "$ms" -lt 1500
    vero "stampa solo un PID" corrisponde "$pid" '^[0-9]+$'
    vero "codice 0" test "$(cat "$t/rc")" -eq 0
    if ! corrisponde "$pid" '^[0-9]+$'; then return; fi
    sleep 0.5
    vero "il comando gira in un'altra sessione" test "$(ps -o sid= -p "$pid" | tr -d ' ')" != "$sid"
    vero "lo stdin del comando è /dev/null" test "$(readlink "/proc/$pid/fd/0")" = /dev/null
    vero "stdout e stderr nel LOG" grep -qx ciao "$t/il log" -a 2>/dev/null
    vero "...entrambi" grep -qx errore "$t/il log"
    pkill -HUP -s "$sid" 2>/dev/null
    sleep 0.5
    vero "sopravvive al SIGHUP della sessione di partenza" kill -0 "$pid"
    kill "$pid" 2>/dev/null
    codice "senza argomenti: 2" 2 "$X"
}

# ---- Lezione 21 ------------------------------------------------------------

# porta_libera: stampa una porta TCP su cui nessuno ascolta in 127.0.0.1.
porta_libera() {
    local p
    for p in $(shuf -i 20000-40000 -n 50); do
        if ! (exec 3<>"/dev/tcp/127.0.0.1/$p") 2>/dev/null; then echo "$p"; return; fi
    done
}

# ascolta PORTA [RITARDO]: apre la porta dopo RITARDO secondi, in sottofondo; stampa il PID.
ascolta() {
    if command -v python3 >/dev/null; then
        python3 -c '
import socket, sys, time
time.sleep(float(sys.argv[2]))
s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.bind(("127.0.0.1", int(sys.argv[1]))); s.listen(16)
while True:
    c, _ = s.accept(); c.close()' "$1" "${2:-0}" >/dev/null 2>&1 &
    else
        (sleep "${2:-0}"; exec nc -lk 127.0.0.1 "$1") >/dev/null 2>&1 &
    fi
    echo $!
}

p_21_1() {
    script attendi-porta.sh || return
    local p a inizio ms
    p=$(porta_libera)
    inizio=$(date +%s%N)
    codice "porta chiusa per tutto il tempo: 1" 1 "$X" 127.0.0.1 "$p" 2
    ms=$((($(date +%s%N) - inizio) / 1000000))
    vero "...dopo circa 2 s (impiegati $ms ms)" test "$ms" -ge 1000 -a "$ms" -le 4000
    vero "...senza stampare nulla" test -z "$OUT"
    a=$(ascolta "$p" 1)
    inizio=$(date +%s%N)
    codice "la porta si apre dopo 1 s: 0" 0 "$X" 127.0.0.1 "$p" 6
    ms=$((($(date +%s%N) - inizio) / 1000000))
    vero "...appena si apre (impiegati $ms ms)" test "$ms" -le 3500
    inizio=$(date +%s%N)
    codice "porta già aperta: 0" 0 "$X" 127.0.0.1 "$p" 5
    ms=$((($(date +%s%N) - inizio) / 1000000))
    vero "...subito (impiegati $ms ms)" test "$ms" -le 1000
    kill "$a" 2>/dev/null
    inizio=$(date +%s%N)
    codice "host che non risponde: 1" 1 "$X" 10.255.255.1 5432 2
    ms=$((($(date +%s%N) - inizio) / 1000000))
    vero "...senza superare il tempo (impiegati $ms ms)" test "$ms" -le 4500
    codice "porta 0: 2" 2 "$X" 127.0.0.1 0 1
    codice "porta 70000: 2" 2 "$X" 127.0.0.1 70000 1
    codice "secondi non numerici: 2" 2 "$X" 127.0.0.1 80 tanti
    codice "argomenti mancanti: 2" 2 "$X" 127.0.0.1 80
}

# url DESCRIZIONE URL CODICE_HTTP CODICE_USCITA [SECONDI]
url() {
    local d=$1 u=$2 h=$3 c=$4
    shift 4
    lancia "$X" "$u" "$@"
    if [[ $OUT =~ ^"$u $h "[0-9]+$ && $RC -eq $c ]]; then
        passa "$d"
    else
        boccia "$d" "atteso: '$u $h MS' con codice $c" "ottenuto (codice $RC): $OUT" "stderr: ${ERR:-(vuoto)}"
    fi
}

p_21_2() {
    script controlla-url.sh || return
    local PATH=$L/dati/bin:$PATH inizio ms
    url "pagina buona: 200, codice 0" http://sito/ 200 0
    url "pagina mancante: 404, codice 1" http://sito/mancante 404 1
    url "errore del server: 500, codice 1" http://sito/errore 500 1
    url "redirect seguito: 200" http://sito/sposta 200 0
    url "connessione rifiutata: 000, codice 2" http://giu/ 000 2
    inizio=$(date +%s%N)
    url "sito che non risponde, 1 s: 000, codice 2" http://lento/ 000 2 1
    ms=$((($(date +%s%N) - inizio) / 1000000))
    vero "...senza aspettare oltre (impiegati $ms ms)" test "$ms" -le 3000
    inizio=$(date +%s%N)
    url "sito che non risponde, tempo predefinito" http://lento/ 000 2
    ms=$((($(date +%s%N) - inizio) / 1000000))
    vero "...circa 5 s (impiegati $ms ms)" test "$ms" -ge 4000 -a "$ms" -le 8000
    codice "senza argomenti: 3" 3 "$X"
}

p_21_3() {
    script interfacce.sh || return
    local t
    t=$(tmp)
    uscita "un indirizzo per riga, e - senza IPv4" 'lo UNKNOWN 127.0.0.1/8
enp0s3 UP 10.0.2.15/24
enp0s8 UP 192.168.56.10/24
enp0s8 UP 192.168.56.11/24
docker0 DOWN 172.17.0.1/16
wg0 UNKNOWN -' "$X" "$L/dati/ip-addr.json"
    vero "codice 0" test "$RC" -eq 0
    printf '[{"ifname":"eth 0","operstate":"UP","addr_info":[]}]' >"$t/vuota.json"
    uscita "interfaccia senza indirizzi" "eth 0 UP -" "$X" "$t/vuota.json"
    printf 'questo non è json\n' >"$t/rotto.json"
    codice "JSON non valido: 2" 2 "$X" "$t/rotto.json"
    codice "file mancante: 2" 2 "$X" "$t/manca.json"
}

# certificato FILE CN GIORNI: crea un certificato autofirmato che scade fra GIORNI giorni.
certificato() {
    openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -keyout /dev/null \
        -out "$1" -days "$3" -subj "$2" >/dev/null 2>&1
}

p_21_4() {
    script scade-cert.sh || return
    if ! command -v openssl >/dev/null; then
        boccia "openssl installato" "manca openssl: sudo dnf install -y openssl"
        return
    fi
    local t fine oggi
    t=$(tmp)
    certificato "$t/sito.pem" "/CN=sito.example/O=Azienda" 100
    certificato "$t/spazi.pem" "/O=Azienda/CN=Sito di prova" 10
    certificato "$t/senza.pem" "/O=Solo azienda" 50
    oggi=$(date -u +%F)
    fine=$(date -u -d "$oggi +100 days" +%F)
    OGGI=$oggi uscita "mancano 100 giorni" "sito.example scade il $fine, fra 100 giorni" "$X" "$t/sito.pem"
    vero "...più di 30: codice 0" test "$RC" -eq 0
    OGGI=$oggi lancia "$X" "$t/sito.pem" 120
    vero "soglia di 120 giorni: codice 1" test "$RC" -eq 1
    OGGI=$(date -u -d "$oggi +100 days" +%F) uscita "scade oggi" "sito.example scade il $fine, fra 0 giorni" "$X" "$t/sito.pem"
    vero "...codice 1" test "$RC" -eq 1
    OGGI=$(date -u -d "$oggi +150 days" +%F) uscita "già scaduto" "sito.example è scaduto il $fine, da 50 giorni" "$X" "$t/sito.pem"
    vero "...codice 2" test "$RC" -eq 2
    OGGI=$oggi uscita "CN con spazi, non per primo" "Sito di prova scade il $(date -u -d "$oggi +10 days" +%F), fra 10 giorni" "$X" "$t/spazi.pem"
    vero "...10 giorni, sotto i 30: codice 1" test "$RC" -eq 1
    OGGI=$oggi uscita "senza CN" "- scade il $(date -u -d "$oggi +50 days" +%F), fra 50 giorni" "$X" "$t/senza.pem"
    lancia "$X" "$t/sito.pem"
    vero "senza OGGI usa la data di oggi" test "$OUT" = "sito.example scade il $fine, fra 100 giorni"
    printf 'non sono un certificato\n' >"$t/finto.pem"
    codice "non è un certificato: 3" 3 "$X" "$t/finto.pem"
    codice "file mancante: 3" 3 "$X" "$t/manca.pem"
    codice "senza argomenti: 3" 3 "$X"
}

# ---- Lezione 22 ------------------------------------------------------------

p_22_1() {
    script spazio-home-sicuro.sh || return
    local t n h=$L/dati/home
    t=$(tmp)
    mkdir -p "$t/finti"
    printf '#!/usr/bin/env bash\necho "$*" >>"%s/du.log"\nexec %s "$@"\n' "$t" "$(type -P du)" >"$t/finti/du"
    chmod +x "$t/finti/du"
    local PATH=$t/finti:$PATH
    uscita "utente valido" "mario: $(du -sk "$h/mario" | cut -f1) KB" env BASE="$h" PASSWD="$L/dati/passwd" "$X" mario
    vero "...codice 0" test "$RC" -eq 0
    rm -f "$t/du.log"
    for n in Mario "a b" ../mario mario/.. "" nessuno marco -r '*' abcdefghijklmnopqrstuvwxyz0123456 zeno; do
        lancia env BASE="$h" PASSWD="$L/dati/passwd" "$X" "$n"
        vero "rifiuta '$n' con 2" test "$RC" -eq 2
    done
    vero "...senza mai lanciare du" test ! -e "$t/du.log"
    codice "senza argomenti: 2" 2 "$X"
}

p_22_2() {
    script segreti.sh || return
    local t pw
    t=$(tmp)
    pw=$(head -n 1 "$L/dati/atteso.txt")
    printf '%s\n' "$pw" >"$t/segreto"
    chmod 600 "$t/segreto"
    local PATH=$L/dati/bin:$PATH
    printf 'diversa\n' >"$t/diversa"
    SEGRETO=$t/segreto DBLOG=$t/db.log uscita "interroga il database" "risultato di: SELECT 1" "$X" "SELECT 1"
    vero "...codice 0" test "$RC" -eq 0
    vero "la password non è negli argomenti né nell'ambiente di dbclient" test -z "$(grep -F -- "$pw" "$t/db.log" 2>/dev/null)"
    vero "...e non è nell'output" test "${OUT/"$pw"/}${ERR/"$pw"/}" = "$OUT$ERR"
    vero "dbclient è partito con --password-stdin" grep -q -- '\[--password-stdin\]' "$t/db.log"
    SEGRETO=$t/segreto FINTO_ATTESO_FILE=$t/diversa DBLOG=$t/db2.log lancia "$X" "SELECT 1"
    vero "password sbagliata: il codice di dbclient" test "$RC" -eq 5
    chmod 644 "$t/segreto"
    rm -f "$t/db3.log"
    SEGRETO=$t/segreto DBLOG=$t/db3.log lancia "$X" "SELECT 1"
    vero "file leggibile da altri: codice 3" test "$RC" -eq 3
    vero "...e dbclient non parte" test ! -e "$t/db3.log"
    SEGRETO=$t/manca DBLOG=$t/db3.log lancia "$X" "SELECT 1"
    vero "file mancante: codice 3" test "$RC" -eq 3
}

p_22_3() {
    script conta-estensioni-posix.sh || return
    local sh=dash t
    vero "inizia con #!/bin/sh" test "$(head -n 1 "$X")" = "#!/bin/sh"
    if ! command -v dash >/dev/null; then
        printf '  nota  dash non è installato: provo con bash --posix, che è più permissivo\n'
        sh="bash --posix"
    fi
    t=$(tmp)
    mkdir -p "$t/vuota" "$t/uno"
    touch "$t/uno/A.TXT" "$t/uno/b.txt" "$t/uno/c"
    cp -R "$L/dati/albero" "$t/albero"
    for d in "$t/albero" "$t/uno" "$t/vuota"; do
        uscita "stesso output dell'originale su ${d##*/}" "$("$L/dati/conta-estensioni.sh" "$d")" $sh "$X" "$d"
    done
    uscita "senza argomenti, sulla cartella corrente" "$(cd "$t/albero" && "$L/dati/conta-estensioni.sh")" env -C "$t/albero" $sh "$X"
}

# ---- Lezione 23 ------------------------------------------------------------

p_23_1() {
    local f=$L/prompt.sh t r h fine
    if [[ ! -r $f ]]; then boccia "prompt.sh esiste" "manca $f"; return; fi
    t=$(tmp)
    mkdir -p "$t/progetti/sito" "$t/fuori"
    git -C "$t/progetti/sito" init -q -b main 2>/dev/null || { git -C "$t/progetti/sito" init -q && git -C "$t/progetti/sito" checkout -q -b main; }
    git -C "$t/progetti/sito" -c user.name=prova -c user.email=prova@example.invalid commit -q --allow-empty -m inizio
    h=$(hostname -s 2>/dev/null || hostname)
    h=${h%%.*}
    fine='$'
    (($(id -u) == 0)) && fine='#'
    r=$(id -un)@$h
    # mostra CARTELLA COMANDO: esegue COMANDO, poi la funzione, e stampa il prompt espanso e $?
    mostra() {
        lancia env HOME="$t" bash -c '
            PROMPT_COMMAND="vecchio_comando"
            source "$1" || exit 99
            cd "$2" || exit 98
            eval "$3"
            __mio_prompt
            rc=$?
            printf "%s|%s|%s" "${PS1@P}" "$rc" "$PROMPT_COMMAND"' _ "$f" "$1" "$2"
    }
    mostra "$t/progetti/sito" false
    vero "dopo un errore, in un repository" test "${OUT%%|*}" = "[1] $r:~/progetti/sito (main)$fine "
    vero "...e \$? resta quello di prima" test "$(cut -d'|' -f2 <<<"$OUT")" = 1
    vero "PROMPT_COMMAND conserva ciò che c'era e aggiunge __mio_prompt" corrisponde "${OUT##*|}" 'vecchio_comando.*__mio_prompt'
    mostra "$t/fuori" true
    vero "dopo un successo, fuori da un repository" test "${OUT%%|*}" = "$r:~/fuori$fine "
    vero "...e \$? resta 0" test "$(cut -d'|' -f2 <<<"$OUT")" = 0
    mostra /tmp "(exit 3)"
    vero "fuori dalla home, codice 3" test "${OUT%%|*}" = "[3] $r:/tmp$fine "
}

p_23_2() {
    local f=$L/mie-funzioni.sh t
    if [[ ! -r $f ]]; then boccia "mie-funzioni.sh esiste" "manca $f"; return; fi
    t=$(tmp)
    lancia bash -c 'source "$1"; cd "$2"; mkcd "a b/c d" && pwd; touch x; mkcd x/y; echo "rc=$? $PWD"' _ "$f" "$t"
    vero "mkcd crea ed entra, anche con spazi e più livelli" test "$(head -n 1 <<<"$OUT")" = "$t/a b/c d"
    vero "mkcd che fallisce: 1, e resti dov'eri" test "$(tail -n 1 <<<"$OUT")" = "rc=1 $t/a b/c d"
    printf 'dati\n' >"$t/conf uno.ini"
    chmod 640 "$t/conf uno.ini"
    touch -d '2020-01-01 10:00' "$t/conf uno.ini"
    lancia bash -c 'source "$1"; cd "$2"; bak "conf uno.ini" manca.ini; echo "rc=$?"' _ "$f" "$t"
    local copia
    copia=$(head -n 1 <<<"$OUT")
    vero "bak stampa il nome della copia" corrisponde "$copia" '^conf uno\.ini\.bak-[0-9]{8}-[0-9]{6}$'
    vero "...che esiste ed è identica" cmp -s "$t/conf uno.ini" "$t/$copia"
    vero "...con gli stessi permessi" test "$(stat -c %a "$t/$copia" 2>/dev/null)" = 640
    vero "...e la stessa data" test "$(stat -c %Y "$t/$copia" 2>/dev/null)" = "$(stat -c %Y "$t/conf uno.ini")"
    vero "un file mancante: 1, dopo aver copiato gli altri" test "$(tail -n 1 <<<"$OUT")" = "rc=1"
    mkdir -p "$t/c/.git" "$t/c/sotto"
    printf 'uno\nla porta -n 8080\n' >"$t/c/sotto/note.txt"
    printf 'porta -n 22\n' >"$t/c/.git/config"
    printf 'porta -n\0binario' >"$t/c/dati.bin"
    lancia bash -c 'source "$1"; cd "$2"; cerca "-n 8" .; echo "rc=$?"; cerca nessuno; echo "rc=$?"' _ "$f" "$t/c"
    vero "cerca trova il testo alla lettera, con percorso e riga" test "$(head -n 1 <<<"$OUT")" = "./sotto/note.txt:2:la porta -n 8080"
    vero "...salta .git e i binari" test "$(grep -c . <<<"$OUT")" -eq 3
    vero "...e senza risultati restituisce 1" test "$(tail -n 1 <<<"$OUT")" = "rc=1"
    lancia bash -c 'source "$1"; prima=$(compgen -v); cd "$2"; mkcd z >/dev/null; bak "$2/conf uno.ini" >/dev/null; cerca dati . >/dev/null; dopo=$(compgen -v); comm -13 <(sort <<<"$prima") <(sort <<<"$dopo") | grep -vxE "prima|dopo|BASH_.*|_|OLDPWD"; echo viva' _ "$f" "$t"
    vero "nessuna variabile globale nuova, e la shell resta viva" test "$OUT" = viva
}

# completa CARTELLA PAROLE...: l'ultima parola è quella da completare.
completa() {
    local d=$1
    shift
    lancia bash -c '
        source "$1" || exit 99
        cd "$2"; shift 2
        COMP_WORDS=("$@"); COMP_CWORD=$((${#COMP_WORDS[@]} - 1)); COMPREPLY=()
        _ruota ruota.sh "${COMP_WORDS[COMP_CWORD]}" "${COMP_WORDS[COMP_CWORD-1]}"
        printf "%s\n" "${COMPREPLY[@]}" | LC_ALL=C sort' _ "$L/completamento.sh" "$d" "$@"
}

p_23_3() {
    local f=$L/completamento.sh t
    if [[ ! -r $f ]]; then boccia "completamento.sh esiste" "manca $f"; return; fi
    t=$(tmp)
    cp -R "$L/dati/." "$t/"
    lancia bash -c 'source "$1"; complete -p ruota.sh; complete -p ./ruota.sh' _ "$f"
    vero "registrato per ruota.sh e ./ruota.sh" test "$(grep -c -- '-F _ruota' <<<"$OUT")" -eq 2
    completa "$t" ruota.sh back
    vero "posizione 1: cartelle che iniziano così" test "$OUT" = $'backup\nbackup-vuoto'
    completa "$t" ruota.sh ""
    vero "posizione 1, parola vuota: tutte le cartelle" test "$OUT" = $'altra cartella\nbackup\nbackup-vuoto'
    completa "$t" ruota.sh backup ""
    vero "posizione 2: i prefissi, senza doppioni" test "$OUT" = $'db\nweb\nweb2'
    completa "$t" ruota.sh backup we
    vero "posizione 2, filtrati" test "$OUT" = $'web\nweb2'
    completa "$t" ruota.sh backup-vuoto ""
    vero "posizione 2, cartella senza backup: nulla" test -z "$OUT"
    completa "$t" ruota.sh backup web ""
    vero "posizione 3: nulla" test -z "$OUT"
    completa "$t" ruota.sh backup web 7 --c
    vero "posizione 4: --cancella" test "$OUT" = --cancella
    completa "$t" ruota.sh backup web 7 -x
    vero "posizione 4, altro testo: nulla" test -z "$OUT"
}

# ---- Lezione 24 ------------------------------------------------------------

p_24_1() {
    script deploy.sh || return
    local t b p=$L/dati/pacchetti spia guasti
    t=$(tmp)
    b="$t/il sito"
    lancia "$X" "$b" "$p/sito-1.tar.gz"
    vero "primo rilascio: stampa il rilascio attivo" corrisponde "$OUT" '^attiva: releases/[0-9]{8}-[0-9]{6}(-[0-9]+)?$'
    vero "...codice 0" test "$RC" -eq 0
    vero "current è un link relativo a releases/" corrisponde "$(readlink "$b/current")" '^releases/[0-9]{8}-[0-9]{6}(-[0-9]{2})?$'
    vero "...e serve la versione 1" test "$(cat "$b/current/index.html")" = "versione 1"
    lancia "$X" "$b" "$p/sito-2.tar.gz"
    vero "secondo rilascio nello stesso secondo: nome con suffisso" test "$(ls "$b/releases" | wc -l)" -eq 2
    vero "...e serve la versione 2" test "$(cat "$b/current/index.html")" = "versione 2"
    local prima
    prima=$(readlink "$b/current")
    codice "controllo fallito: 1" 1 "$X" "$b" "$p/sito-3.tar.gz"
    vero "...current non cambia" test "$(readlink "$b/current")" = "$prima"
    vero "...e il rilascio rotto è sparito" test "$(ls "$b/releases" | wc -l)" -eq 2
    codice "pacchetto inesistente: 1" 1 "$X" "$b" "$p/manca.tar.gz"
    vero "...e niente rilasci in più" test "$(ls "$b/releases" | wc -l)" -eq 2
    spia=$t/spia
    (while [[ ! -e $t/basta ]]; do [[ -e $b/current/index.html ]] || echo x >>"$spia"; done) &
    local s=$!
    for _ in 1 2 3 4 5 6 7 8; do lancia "$X" "$b" "$p/sito-4.tar.gz"; done
    touch "$t/basta"
    wait "$s"
    guasti=$(wc -l <"$spia" 2>/dev/null || echo 0)
    vero "current non è mai mancato durante i cambi (mancato $guasti volte)" test "$guasti" -eq 0
    vero "restano solo tre rilasci" test "$(ls "$b/releases" | wc -l)" -eq 3
    vero "...e current è il più recente" test "$(readlink "$b/current")" = "releases/$(ls "$b/releases" | LC_ALL=C sort | tail -n 1)"
    local penultimo
    penultimo=$(ls "$b/releases" | LC_ALL=C sort | tail -n 2 | head -n 1)
    uscita "--indietro torna al precedente" "attiva: releases/$penultimo" "$X" "$b" --indietro
    vero "...davvero" test "$(readlink "$b/current")" = "releases/$penultimo"
    lancia "$X" "$b" --indietro
    lancia "$X" "$b" --indietro
    vero "nessun rilascio prima del più vecchio: 1" test "$RC" -eq 1
    mv "$b" "$t/spostato"
    vero "spostando BASE il link funziona ancora" test -e "$t/spostato/current/index.html"
    codice "argomenti sbagliati: 2" 2 "$X" "$t/spostato"
}

p_24_2() {
    script provisiona.sh || return
    local PATH=$L/dati/bin:$PATH t r a
    t=$(tmp)
    cp -R "$L/dati/radice" "$t/r"
    r=$t/r
    a='cambiato: gruppo sviluppo
invariato: gruppo mario
cambiato: utente luca sviluppo
cambiato: utente mario sviluppo
invariato: pacchetto vim-minimal
cambiato: pacchetto git
cambiato: riga etc/motd Benvenuto  in lab
cambiato: riga etc/ssh/sshd_config.d/50-lab.conf PermitRootLogin no
cambiato: cartella srv/progetti 2775
cambiati: 7'
    uscita "primo giro: porta il sistema allo stato voluto" "$a" "$X" "$r" "$L/dati/config.txt"
    vero "...codice 0" test "$RC" -eq 0
    vero "il gruppo c'è" grep -q '^sviluppo:' "$r/etc/group"
    vero "luca ha il gruppo sviluppo" test "$(awk -F: '$1 == "luca" { print $4 }' "$r/etc/passwd")" = "$(awk -F: '$1 == "sviluppo" { print $3 }' "$r/etc/group")"
    vero "mario ora ha il gruppo sviluppo" test "$(awk -F: '$1 == "mario" { print $4 }' "$r/etc/passwd")" = "$(awk -F: '$1 == "sviluppo" { print $3 }' "$r/etc/group")"
    vero "la riga con i due spazi c'è, identica" grep -qxF 'Benvenuto  in lab' "$r/etc/motd"
    vero "...e la vecchia resta" grep -qxF 'Benvenuto' "$r/etc/motd"
    vero "il file nuovo è stato creato, cartelle comprese" grep -qxF 'PermitRootLogin no' "$r/etc/ssh/sshd_config.d/50-lab.conf"
    vero "la cartella ha i permessi giusti" test "$(stat -c %a "$r/srv/progetti" 2>/dev/null)" = 2775
    local prima
    prima=$(cksum <"$r/comandi.log")
    uscita "secondo giro: tutto invariato" "$(sed -e 's/^cambiato:/invariato:/' -e 's/^cambiati: 7/cambiati: 0/' <<<"$a")" "$X" "$r" "$L/dati/config.txt"
    vero "...e nessun comando che cambia" test "$(cksum <"$r/comandi.log")" = "$prima"
    chmod 700 "$r/srv/progetti"
    printf 'cartella srv/progetti 2775\n' >"$t/c1"
    uscita "permessi cambiati a mano: si ripristinano" $'cambiato: cartella srv/progetti 2775\ncambiati: 1' "$X" "$r" "$t/c1"
    cp -R "$L/dati/radice" "$t/r2"
    printf 'gruppo nuovo\nutente solo\npacchetto git\n' >"$t/c2"
    lancia "$X" "$t/r2" "$t/c2"
    vero "riga storta: codice 2" test "$RC" -eq 2
    vero "...segnala la riga 2" grep -q 'riga 2' <<<"$ERR"
    vero "...senza toccare nulla" test ! -e "$t/r2/comandi.log" -a "$(cat "$t/r2/etc/group")" = "$(cat "$L/dati/radice/etc/group")"
    printf 'pacchetto inesistente-x\npacchetto htop\n' >"$t/c3"
    lancia "$X" "$t/r2" "$t/c3"
    vero "comando fallito: codice 1" test "$RC" -eq 1
    vero "...segnalato" grep -qF 'errore: pacchetto inesistente-x' <<<"$ERR"
    vero "...e le righe dopo si applicano" grep -qx htop "$t/r2/var/lib/pacchetti"
    codice "argomenti mancanti: 2" 2 "$X" "$r"
}

# scrittore FILE PIDFILE [hup]: un processo che scrive una riga ogni 50 ms;
# con "hup" riapre il file quando riceve SIGHUP.
scrittore() {
    if [[ ${3:-} == hup ]]; then
        bash -c 'exec 3>>"$1"; trap "exec 3>>\"$1\"" HUP; i=0; while :; do echo "riga $((i++))" >&3; sleep 0.05; done' _ "$1" &
    else
        bash -c 'exec 3>>"$1"; i=0; while :; do echo "riga $((i++))" >&3; sleep 0.05; done' _ "$1" &
    fi
    echo $! >"$2"
}

p_24_3() {
    script ruota-log.sh || return
    local t f pid
    t=$(tmp)
    f=$t/app.log
    scrittore "$f" "$t/pid" hup
    sleep 0.5
    chmod 640 "$f"
    codice "rotazione con segnale: 0" 0 "$X" "$f" 2 --segnala "$t/pid"
    sleep 0.5
    vero "il file nuovo riceve le righe nuove" test -s "$f"
    vero "...e ha gli stessi permessi" test "$(stat -c %a "$f")" = 640
    vero "il vecchio è .1, non compresso" grep -q '^riga 0$' "$f.1"
    vero "...e non cresce più" test "$(wc -l <"$f.1")" = "$(sleep 0.3; wc -l <"$f.1")"
    lancia "$X" "$f" 2 --segnala "$t/pid"
    sleep 0.3
    lancia "$X" "$f" 2 --segnala "$t/pid"
    sleep 0.3
    vero "dopo tre rotazioni con N=2: .1 e .2.gz" test -f "$f.1" -a -f "$f.2.gz"
    vero "...niente oltre N" test ! -e "$f.3.gz" -a ! -e "$f.2" -a ! -e "$f.3"
    vero ".2.gz è un gzip valido" gzip -t "$f.2.gz"
    kill "$(cat "$t/pid")" 2>/dev/null
    local g=$t/copia.log
    scrittore "$g" "$t/pid2"
    sleep 0.5
    codice "rotazione con --copia: 0" 0 "$X" "$g" 3 --copia
    sleep 0.5
    vero "con --copia il programma continua a scrivere nel file originale" test -s "$g"
    vero "...che è stato svuotato" test "$(head -n 1 "$g" | cut -d' ' -f2)" -gt 0
    vero "...e .1 ha le righe vecchie" grep -q '^riga 0$' "$g.1"
    kill "$(cat "$t/pid2")" 2>/dev/null
    : >"$t/vuoto.log"
    codice "file vuoto: 0" 0 "$X" "$t/vuoto.log" 3
    vero "...e non si ruota" test ! -e "$t/vuoto.log.1"
    codice "file mancante: 2" 2 "$X" "$t/manca.log" 3
    codice "N=0: 2" 2 "$X" "$g" 0
}

# ---- Aggiunte alle lezioni 04, 06, 08 e 10 ---------------------------------

p_04_5() {
    script membri-gruppi.sh || return
    local t
    t=$(tmp)
    uscita "membri primari e secondari, orfani in fondo" 'anna: anna
backup: backup
ex: ex
gianni: gianni
mario: mario
marta: marta
root: root
sviluppo: mario zeno
vuoto:
wheel: anna mario
zeno: zeno
orfani: bin daemon nobody sshd' "$X" "$L/dati/passwd" "$L/dati/group"
    vero "codice 0" test "$RC" -eq 0
    printf 'a:x:5:5::/a:/bin/sh\n' >"$t/p"
    printf 'g:x:5:\n' >"$t/g"
    uscita "nessun orfano: niente riga in fondo" "g: a" "$X" "$t/p" "$t/g"
    codice "file mancante: 2" 2 "$X" "$t/manca" "$t/g"
    codice "senza argomenti usa i file del sistema" 0 "$X"
}

p_06_5() {
    script rilascia.sh || return
    uscita "predefiniti" $'ambiente: staging\nprova: no\nverboso: 0\nversione: 1.0' "$X" 1.0
    uscita "brevi unite, lunghe con =, ripetute" $'ambiente: prod\nprova: si\nverboso: 2\nversione: 1.2.3' "$X" -nv --ambiente=prod -v 1.2.3
    uscita "lunghe con il valore separato" $'ambiente: test\nprova: si\nverboso: 1\nversione: 2.0' "$X" --prova --ambiente test --verboso 2.0
    uscita "-vv e -e con il valore attaccato" $'ambiente: prod\nprova: no\nverboso: 2\nversione: 3' "$X" -vv -eprod 3
    uscita "-e con il valore separato, dopo la versione" $'ambiente: test\nprova: no\nverboso: 0\nversione: 4' "$X" 4 -e test
    uscita "dopo -- anche un trattino è una versione" $'ambiente: staging\nprova: no\nverboso: 0\nversione: -strana' "$X" -- -strana
    lancia "$X" --help
    vero "--help: uso su stdout, codice 0" test "$RC" -eq 0 -a -n "$OUT"
    codice "opzione sconosciuta: 2" 2 "$X" -x 1.0
    codice "opzione lunga sconosciuta: 2" 2 "$X" --forza 1.0
    codice "-e senza valore: 2" 2 "$X" 1.0 -e
    codice "ambiente non ammesso: 2" 2 "$X" --ambiente=luna 1.0
    codice "senza versione: 2" 2 "$X" -n
    codice "due versioni: 2" 2 "$X" 1.0 2.0
}

p_08_4() {
    script incrementale.sh || return
    local t s d r a
    t=$(tmp)
    s="$t/sito web" d="$t/copie"
    mkdir -p "$s/sotto" "$d"
    echo uno >"$s/a.txt"
    echo due >"$s/b c.txt"
    echo fermo >"$s/sotto/fermo.txt"
    uscita "primo: completo" "$d/001-completo.tar.gz" "$X" "$s" "$d"
    vero "...lo stato c'è" test -s "$d/stato.snar"
    vero "...i percorsi iniziano col nome della sorgente" grep -qx 'sito web/a.txt' <(tar -tzf "$d/001-completo.tar.gz" 2>/dev/null)
    sleep 1
    echo cambiato >"$s/a.txt"
    echo nuovo >"$s/f.txt"
    rm "$s/b c.txt"
    uscita "secondo: incrementale" "$d/002-incr.tar.gz" "$X" "$s" "$d"
    a=$(tar -tzf "$d/002-incr.tar.gz" 2>/dev/null)
    vero "...contiene i file cambiati e nuovi" grep -qx 'sito web/f.txt' <<<"$a"
    vero "...e non quelli fermi" test -z "$(grep -x 'sito web/sotto/fermo.txt' <<<"$a")"
    uscita "terzo, senza cambi: incrementale" "$d/003-incr.tar.gz" "$X" "$s" "$d"
    r=$t/ripristino
    mkdir "$r"
    for a in "$d"/00[123]-*.tar.gz; do tar --listed-incremental=/dev/null -xzf "$a" -C "$r" 2>/dev/null; done
    vero "il ripristino in ordine è identico alla sorgente, cancellazione compresa" diff -r "$s" "$r/sito web"
    uscita "--completo riparte" "$d/004-completo.tar.gz" "$X" "$s" "$d" --completo
    local prima
    prima=$(cksum <"$d/stato.snar")
    lancia "$X" "$t/manca" "$d"
    vero "sorgente mancante: codice 1" test "$RC" -eq 1
    vero "...nessun archivio nuovo" test ! -e "$d/005-incr.tar.gz" -a ! -e "$d/005-completo.tar.gz"
    vero "...e lo stato com'era" test "$(cksum <"$d/stato.snar")" = "$prima"
    codice "argomenti sbagliati: 2" 2 "$X" "$s"
}

p_10_4() {
    script errori-notte.sh || return
    local f=$L/dati/journal.json t
    t=$(tmp)
    uscita "finestra predefinita, 00:00-06:00 del giorno dell'ultimo evento" 'backup.service 2
httpd.service 2
kernel 1
postgresql.service 1
systemd-logind.service 1
totale: 7' "$X" "$f"
    vero "codice 0" test "$RC" -eq 0
    uscita "finestra a cavallo della mezzanotte" $'backup.service 2\ntotale: 2' "$X" "$f" "2026-11-02 23:00" "2026-11-03 00:30"
    uscita "finestra vuota" "totale: 0" "$X" "$f" "2026-11-03 08:00" "2026-11-03 09:00"
    codice "data non valida: 2" 2 "$X" "$f" "ieri" "oggi"
    printf 'non è json\n' >"$t/rotto.json"
    codice "JSON non valido: 2" 2 "$X" "$t/rotto.json"
    codice "file mancante: 2" 2 "$X" "$t/manca.json"
}

# ---- Allenamenti a1-a8 -----------------------------------------------------

# k N STDIN ATTESO [ARG...]: prova kN.sh. STDIN si interpreta con printf %b.
# ATTESO "rc=C" controlla solo il codice di uscita; altrimenti l'output, con codice 0.
# Con KATA_INTERNI=1 lo lancia senza PATH; con KATA_USA=sed controlla che usi sed.
k() {
    local n=$1 in=$2 a=$3 f d
    shift 3
    printf -v f '%s/k%02d.sh' "$L" "$n"
    d="k$(printf %02d "$n")${*:+ $*}"
    if [[ ! -x $f ]]; then boccia "$d" "manca ${f##*/}, o non è eseguibile"; return; fi
    if [[ -n ${KATA_USA:-} ]] && ! grep -qw -- "$KATA_USA" "$f"; then boccia "$d" "deve usare $KATA_USA"; return; fi
    printf '%b' "$in" >"$BASE/kata-in"
    INGRESSO=$BASE/kata-in
    if [[ ${KATA_INTERNI:-} == 1 ]]; then interni "$f" "$@"; else lancia "$f" "$@"; fi
    INGRESSO=/dev/null
    if [[ $a == rc=* ]]; then
        if [[ $RC -eq ${a#rc=} ]]; then passa "$d"; else boccia "$d" "codice atteso ${a#rc=}, ottenuto $RC" "stderr: ${ERR:-(vuoto)}"; fi
    elif [[ $OUT == "$a" && $RC -eq 0 ]]; then
        passa "$d"
    else
        boccia "$d" "--- atteso ---" "$a" "--- ottenuto (codice $RC) ---" "$OUT" "--- stderr ---" "${ERR:-(vuoto)}"
    fi
}

p_a1_1() { k 1 "" "ciao, mario!" mario; k 1 "" "ciao, mondo!"; k 1 "" "ciao, anna maria!" "anna maria"; }
p_a1_2() { k 2 "" 2 "a b" c; k 2 "" 0; k 2 "" 3 "" "" ""; }
p_a1_3() { k 3 "" $'[a b]\n[]\n[c]' "a b" "" c; k 3 "" '[*]' '*'; }
p_a1_4() { k 4 "" "c d" a b "c d"; k 4 "" "x" x; }
p_a1_5() { k 5 "" "file01.txt file02.txt file03.txt" 3; k 5 "" "file01.txt" 1; k 5 "" "$(printf 'file%02d.txt ' {1..12} | sed 's/ $//')" 12; }
p_a1_6() { k 6 "" $'d\nb c\na' a "b c" d; k 6 "" '*' '*'; }
p_a1_7() { k 7 "" "oggi: $(date +%F)"; }
p_a1_8() { k 8 "" 2 1 2 3 -4; k 8 "" 0; k 8 "" 100 100; }
p_a1_9() { k 9 "" "b a c d" a b c d; k 9 "" "y x" x y; }
p_a1_10() { HOME=/casa/prova k 10 "" 'testo: $HOME valore: /casa/prova'; }

p_a2_1() {
    local t
    t=$(tmp)
    touch "$t/un file"
    k 1 "" file "$t/un file"; k 1 "" cartella "$t"; k 1 "" altro /dev/null; k 1 "" manca "$t/nessuno"
}
p_a2_2() { k 2 "" dispari 7; k 2 "" pari 0; k 2 "" pari -4; k 2 "" rc=2 sette; k 2 "" rc=2 1.5; }
p_a2_3() { k 3 "" 3 3 -5; k 3 "" 10 9 10; k 3 "" -1 -1 -2; }
p_a2_4() { k 4 "" rc=0 ""; k 4 "" rc=0; k 4 "" rc=1 " "; k 4 "" rc=1 x; }
p_a2_5() { k 5 "" nascosto .bashrc; k 5 "" visibile a.b; k 5 "" visibile "x .y"; }
p_a2_6() { k 6 "" rc=0 2000; k 6 "" rc=1 1900; k 6 "" rc=0 2024; k 6 "" rc=1 2023; k 6 "" rc=1 2100; }
p_a2_7() {
    local t
    t=$(tmp)
    printf '#!/bin/sh\n' >"$t/x"
    chmod +x "$t/x"
    touch "$t/y"
    k 7 "" rc=0 "$t/x"; k 7 "" rc=1 "$t/y"; k 7 "" rc=1 "$t"; k 7 "" rc=1 "$t/nessuno"
}
p_a2_8() { k 8 "" numero -12; k 8 "" numero 7; k 8 "" parola Ciao; k 8 "" altro 12a; k 8 "" altro ""; k 8 "" altro "a b"; }
p_a2_9() {
    local t
    t=$(tmp)
    touch -d '2026-01-01' "$t/vecchio"
    touch -d '2026-06-01' "$t/nuovo"
    k 9 "" rc=0 "$t/nuovo" "$t/vecchio"; k 9 "" rc=1 "$t/vecchio" "$t/nuovo"
}
p_a2_10() { k 10 "" insufficiente 17; k 10 "" sufficiente 18; k 10 "" sufficiente 24; k 10 "" buono 27; k 10 "" ottimo 30; k 10 "" rc=2 31; k 10 "" rc=2 -1; k 10 "" rc=2 ventotto; }

p_a3_1() { k 1 "" $'3\n2\n1' 3; k 1 "" 1 1; }
p_a3_2() { k 2 "" "$(for i in {1..10}; do echo "7 x $i = $((7 * i))"; done)" 7; }
p_a3_3() {
    local t
    t=$(tmp)
    printf '  rientro\n\nbarra \\ qui\n*\nultima' >"$t/f"
    k 3 "" $'1:   rientro\n2: \n3: barra \\ qui\n4: *\n5: ultima' "$t/f"
}
p_a3_4() {
    local t
    t=$(tmp)
    mkdir "$t/d" "$t/d/sotto" "$t/vuota"
    touch "$t/d/b file" "$t/d/a" "$t/d/.nascosto"
    k 4 "" $'.nascosto\na\nb file' "$t/d"; k 4 "" "" "$t/vuota"
}
p_a3_5() { k 5 "" "0 1 1 2 3" 5; k 5 "" 0 1; k 5 "" "0 1 1 2 3 5 8 13 21 34" 10; }
p_a3_6() { k 6 '3\n-1\n\n12\n7\n' 12; k 6 '-5\n-2\n' -2; }
p_a3_7() { k 7 "" "2 3 5 7 11 13 17 19" 20; k 7 "" 2 2; k 7 "" "2 3 5 7" 10; }
p_a3_8() { k 8 "" "ciao ciao ciao" ciao 3; k 8 "" "a b a b" "a b" 2; }
p_a3_9() { k 9 'uno\ndue\nFINE\ntre\n' $'uno\ndue'; k 9 'senza fine\n' 'senza fine'; }
p_a3_10() { k 10 "" $'*\n**\n***' 3; k 10 "" '*' 1; }

p_a4_1() { k 1 'a\n\nb\n  \nc' 3; }
p_a4_2() { k 2 'pera\nmela\npera\nbanana\n' $'banana\nmela\npera'; }
p_a4_3() { k 3 'il gatto e il cane e il topo\ne il gatto\n' $'4 il\n3 e\n2 gatto'; }
p_a4_4() { k 4 "" $'/bin/bash\n/bin/false\n/bin/zsh\n/sbin/nologin' "$L/dati/passwd"; }
p_a4_5() { k 5 'ciao Mondo\n' 'CIAO MONDO'; }
p_a4_6() { k 6 'a,b,c\n1,22,333\n,vuoto,\n' $'b\n22\nvuoto'; }
p_a4_7() { k 7 'porta 80\nporta 8080\nanno 2026\nab123\n12\n' $'porta 8080\nanno 2026\nab123'; }
p_a4_8() { k 8 'b\na\nb\nc\na\n' $'b\na\nc'; }
p_a4_9() { k 9 'uno\ntre parole qui\n\ndue' 14; }
p_a4_10() { k 10 '  a  \n\tb c\t\n' $'a\nb c'; }

p_a5_1() { KATA_USA=sed k 1 'foo foo\nfood\n' $'bar bar\nbard'; }
p_a5_2() { KATA_USA=sed k 2 '# c\nuno\n\n   # rientrato\ndue # no\n' $'uno\ndue # no'; }
p_a5_3() { KATA_USA=sed k 3 '1\n2\n3\n4\n5\n6\n' $'3\n4\n5'; }
p_a5_4() { KATA_USA=sed k 4 'a b\nprima seconda\n' $'b a\nseconda prima'; }
p_a5_5() { KATA_USA=sed k 5 'uno\n\ndue\n' $'> uno\n> \n> due'; }
p_a5_6() { KATA_USA=sed k 6 'il 03/11/2026 e il 25/12/2026\n' 'il 2026-11-03 e il 2026-12-25'; }
p_a5_7() { KATA_USA=sed k 7 '<p><b>ciao</b> a <i>tutti</i></p>\n' 'ciao a tutti'; }
p_a5_8() { KATA_USA=sed k 8 'host=web\nporta=8080\nportale=no\n' 8080; }
p_a5_9() { KATA_USA=sed k 9 'uno\ndue\n' $'# generato\nuno\ndue'; }
p_a5_10() { KATA_USA=sed k 10 'a   b    c\n  x\n' $'a b c\n x'; }

p_a6_1() { KATA_USA=awk k 1 'anna 10\nmario 5\nzeno -3\n' 12; }
p_a6_2() { KATA_USA=awk k 2 '1\n2\n' 1.50; KATA_USA=awk k 2 '10\n20\n31\n' 20.33; }
p_a6_3() { KATA_USA=awk k 3 'a b c\nuno\n x  y \n' $'c\nuno\ny'; }
p_a6_4() { KATA_USA=awk k 4 'anna 10\nmario 15\nzeno 15\nluca -1\n' mario; }
p_a6_5() { KATA_USA=awk k 5 'root:x:0:0::/root:/bin/bash\nmario:x:1000:1000::/home/mario:/bin/bash\nsvc:x:999:999::/:/sbin/nologin\nanna:x:1001:1001::/home/anna:/bin/bash\n' $'mario 1000\nanna 1001'; }
p_a6_6() { KATA_USA=awk k 6 'web 3\ndb 5\nweb 4\napi 1\n' $'api 1\ndb 5\nweb 7'; }
p_a6_7() { KATA_USA=awk k 7 'uno\n\ndue\n' $'1: uno\n\n2: due'; }
p_a6_8() { KATA_USA=awk k 8 'a;b;c\n1;2;3\n' $'c\ta\n3\t1'; }
p_a6_9() { KATA_USA=awk k 9 'a b c\n\nuno  due\n' $'3\n0\n2'; }
p_a6_10() { KATA_USA=awk k 10 'a b c d\na b c\nuno due tre quattro cinque\n' $'a b c d\nuno due tre quattro cinque'; }

p_a7_1() { KATA_INTERNI=1 k 1 "" c.txt /a/b/c.txt; KATA_INTERNI=1 k 1 "" c c; }
p_a7_2() { KATA_INTERNI=1 k 2 "" /a/b /a/b/c.txt; KATA_INTERNI=1 k 2 "" . c.txt; KATA_INTERNI=1 k 2 "" "a b" "a b/c"; }
p_a7_3() { KATA_INTERNI=1 k 3 "" gz a.tar.gz; KATA_INTERNI=1 k 3 "" "" leggimi; }
p_a7_4() { KATA_INTERNI=1 k 4 "" a.tar a.tar.gz; KATA_INTERNI=1 k 4 "" leggimi leggimi; }
p_a7_5() { KATA_INTERNI=1 k 5 "" 4 ciao; KATA_INTERNI=1 k 5 "" 0 ""; KATA_INTERNI=1 k 5 "" 5 "a b c"; }
p_a7_6() { KATA_INTERNI=1 k 6 "" CIAO ciao; KATA_INTERNI=1 k 6 "" "A B1" "a B1"; }
p_a7_7() { KATA_INTERNI=1 k 7 "" oaic ciao; KATA_INTERNI=1 k 7 "" "c b a" "a b c"; }
p_a7_8() { KATA_INTERNI=1 k 8 "" 3 banana a; KATA_INTERNI=1 k 8 "" 0 banana x; KATA_INTERNI=1 k 8 "" 2 "a*b*" '*'; }
p_a7_9() { KATA_INTERNI=1 k 9 "" abc...fgh abcdefgh; KATA_INTERNI=1 k 9 "" abcdef abcdef; }
p_a7_10() { KATA_INTERNI=1 k 10 "" Ciao_mondo "Ciao, mondo!"; KATA_INTERNI=1 k 10 "" a_b_c "a b c"; }

p_a8_1() { k 1 "" $'a\nb c\nz' z "b c" a; }
p_a8_2() { k 2 "" "b a c" b a b c a; k 2 "" "x" x x; }
p_a8_3() { k 3 "" 2 b a b; k 3 "" 2 "a b" a "a b"; k 3 "" 0; }
p_a8_4() { k 4 'pera\nmela\npera\n' $'mela 1\npera 2'; }
p_a8_5() { k 5 "" "b d" a b c d e; k 5 "" "" a; }
p_a8_6() { k 6 "" "c d a b" 2 a b c d; k 6 "" "a b" 0 a b; k 6 "" "b a" 3 a b; }
p_a8_7() { k 7 'a 1\nb 2\na 3\n' $'a=3\nb=2'; }
p_a8_8() { k 8 "" bbb aa bbb cc ddd; k 8 "" "a b" x "a b" y; }
p_a8_9() { k 9 'uno\ndue\ntre\n' $'tre\ndue\nuno'; k 9 '  a\n\nb' $'b\n\n  a'; }
p_a8_10() { k 10 "" $'1 a\n2 b c\n3 d' a "b c" d; }

# ---- Lezione 25 (extra) ----------------------------------------------------

# lingua_italiana: stampa un locale italiano installato, o niente.
lingua_italiana() { locale -a 2>/dev/null | grep -iE '^it_IT\.utf-?8$' | head -n 1; }

p_25_1() {
    script perche-lenta.sh || return
    local t
    t=$(tmp)
    INGRESSO=$L/dati/top-calma.txt uscita "macchina calma, anche se un attimo prima lavorava" "OK - carico 0.39 su 2 core, libera 100%, attesa 0%" "$X" 2
    vero "...codice 0" test "$RC" -eq 0
    INGRESSO=$L/dati/top-calcolo.txt uscita "processore pieno" "CPU - carico 10.35 su 4 core, libera 0%, attesa 0%" "$X" 4
    vero "...codice 1" test "$RC" -eq 1
    INGRESSO=$L/dati/top-calcolo.txt lancia "$X" 9
    vero "carico 10 su 9 core: ancora CPU" test "${OUT%% *}" = CPU -a "$RC" -eq 1
    INGRESSO=$L/dati/top-calcolo.txt uscita "stesso carico su 16 core: nessuno è in coda" "OK - carico 10.35 su 16 core, libera 0%, attesa 0%" "$X" 16
    vero "...codice 0" test "$RC" -eq 0
    INGRESSO=$L/dati/top-disco.txt uscita "processi fermi ad aspettare il disco" "DISCO - carico 6.18 su 2 core, libera 6%, attesa 87%" "$X" 2
    vero "...codice 2" test "$RC" -eq 2
    sed 's/ 6\.2 id, 87\.3 wa/ 0.0 id,100.0 wa/' "$L/dati/top-disco.txt" >"$t/tutto-attesa.txt"
    INGRESSO=$t/tutto-attesa.txt uscita "attesa al 100%" "DISCO - carico 6.18 su 2 core, libera 0%, attesa 100%" "$X" 2
    tail -n 9 "$L/dati/top-disco.txt" | sed 's/ 6\.2 id, 87\.3 wa/ 73.5 id, 20.0 wa/' >"$t/confine.txt"
    INGRESSO=$t/confine.txt uscita "una schermata sola, attesa al 20% esatto" "DISCO - carico 6.18 su 2 core, libera 73%, attesa 20%" "$X" 2
    tail -n 9 "$L/dati/top-disco.txt" | sed 's/ 6\.2 id, 87\.3 wa/ 10.0 id, 19.9 wa/' >"$t/sotto.txt"
    INGRESSO=$t/sotto.txt uscita "appena sotto le soglie" "OK - carico 6.18 su 2 core, libera 10%, attesa 19%" "$X" 2
    printf 'tutto bene\n' >"$t/altro.txt"
    INGRESSO=$t/altro.txt codice "input che non è quello di top: 3" 3 "$X" 2
    codice "input vuoto: 3" 3 "$X" 2
    INGRESSO=$L/dati/top-calma.txt codice "senza argomenti: 3" 3 "$X"
    INGRESSO=$L/dati/top-calma.txt codice "CORE non numerico: 3" 3 "$X" due
    INGRESSO=$L/dati/top-calma.txt codice "CORE 0: 3" 3 "$X" 0
}

p_25_2() {
    script chi-scalda.sh || return
    local t vecchio nuovo it
    t=$(tmp)
    # Un processo che ha lavorato molto e ora dorme, e uno che ha appena iniziato.
    printf '#!/bin/bash\nwhile ((SECONDS < 7)); do :; done\nread -r -t 90 <>"$1"\n' >"$t/ha-gia-finito"
    printf '#!/bin/bash\nsleep 7\nwhile ((SECONDS < 90)); do :; done\n' >"$t/calcolo-fatture"
    chmod +x "$t/ha-gia-finito" "$t/calcolo-fatture"
    mkfifo "$t/coda"
    "$t/ha-gia-finito" "$t/coda" &
    vecchio=$!
    "$t/calcolo-fatture" &
    nuovo=$!
    echo "  ...    preparo due processi, ci vogliono 9 secondi"
    sleep 9
    lancia "$X" 1
    if corrisponde "$OUT" "^[0-9]+\\.[0-9] $nuovo calcolo-fatture\$"; then
        passa "in cima chi consuma adesso, con il nome intero"
    else
        boccia "in cima chi consuma adesso, con il nome intero" "atteso: CPU $nuovo calcolo-fatture" "ottenuto: ${OUT:-(vuoto)}" \
            "(il processo $vecchio, ha-gia-finito, ha lavorato prima e ora dorme)" "stderr: ${ERR:-(vuoto)}"
    fi
    vero "codice 0" test "$RC" -eq 0
    it=$(lingua_italiana)
    if [[ -n $it ]]; then
        lancia env LC_ALL="$it" "$X" 1
        vero "in una sessione in italiano, sempre col punto" corrisponde "$OUT" "^[0-9]+\\.[0-9] $nuovo calcolo-fatture\$"
    fi
    lancia "$X"
    vero "senza N: 3 righe, niente intestazioni" test "$(grep -cE '^[0-9]+\.[0-9] [0-9]+ [^ ]' <<<"$OUT")" -eq 3 -a "$(wc -l <<<"$OUT")" -eq 3
    vero "dal consumo più alto" test "$(cut -d' ' -f1 <<<"$OUT")" = "$(cut -d' ' -f1 <<<"$OUT" | sort -rn)"
    lancia "$X" 12
    vero "N di due cifre: 12 righe" test "$(wc -l <<<"$OUT")" -eq 12
    kill "$vecchio" "$nuovo" 2>/dev/null
    wait "$vecchio" "$nuovo" 2>/dev/null
    codice "N=0: 2" 2 "$X" 0
    codice "N non numerico: 2" 2 "$X" tre
}

p_25_3() {
    script conta-lavori.sh || return
    local t it
    t=$(tmp)
    # Ogni prova è una shell con i lavori accesi, che legge lo script come farebbe il prompt.
    cat >"$t/pieno.sh" <<'PROVA'
set -m
sleep 40 &
bash -c 'sleep 40; : Stopped' &
sleep 41 &
cat <(sleep 0.1) >/dev/null &
{ cat >/dev/null; sleep 40; } <<'X' &
Running
Running
X
kill -STOP %3
sleep 0.6
source "$1"
echo "codice $?"
kill -CONT %3
kill %1 %2 %3 %5
PROVA
    cat >"$t/vuoto.sh" <<'PROVA'
set -m
elenco() { compgen -v | grep -vE '^(_|BASH.*|PIPESTATUS|FUNCNAME|prima|dopo)$' | sort; compgen -A function | sort; echo "$-"; shopt; }
prima=$(elenco)
source "$1"
echo "codice $?"
dopo=$(elenco)
[[ $prima == "$dopo" ]] && echo pulita || { echo sporca; diff <(echo "$prima") <(echo "$dopo") >&2; }
PROVA
    uscita "tre in corso, uno fermo, uno già finito" $'in corso: 3\nfermi: 1\ncodice 1' bash "$t/pieno.sh" "$X"
    it=$(lingua_italiana)
    if [[ -n $it ]]; then
        uscita "lo stesso in una sessione in italiano" $'in corso: 3\nfermi: 1\ncodice 1' env LC_ALL="$it" bash "$t/pieno.sh" "$X"
    fi
    uscita "nessun lavoro: codice 0, e la shell resta aperta e com'era" $'in corso: 0\nfermi: 0\ncodice 0\npulita' bash "$t/vuoto.sh" "$X"
    lancia "$X"
    vero "lanciato con ./ : codice 2" test "$RC" -eq 2
    vero "...niente su stdout" test -z "$OUT"
    vero "...spiegazione su stderr" test -n "$ERR"
}

# ---- Lezione 26 (extra) ----------------------------------------------------

p_26_1() {
    script memoria.sh || return
    local t
    t=$(tmp)
    INGRESSO=$L/dati/free-cache.txt uscita "quasi niente di libero, ma memoria ce n'è" "OK - disponibili 5240 MiB su 7688 (68%)" "$X" 20 10
    vero "...codice 0" test "$RC" -eq 0
    INGRESSO=$L/dati/free-cache.txt uscita "stessa macchina, avviso al 70%" "WARNING - disponibili 5240 MiB su 7688 (68%)" "$X" 70 10
    vero "...codice 1" test "$RC" -eq 1
    INGRESSO=$L/dati/free-piena.txt uscita "memoria finita" "CRITICAL - disponibili 166 MiB su 3688 (4%)" "$X" 20 10
    vero "...codice 2" test "$RC" -eq 2
    INGRESSO=$L/dati/free-piena.txt lancia "$X" 10 4
    vero "esattamente alla soglia critica: ancora WARNING" test "${OUT%% *}" = WARNING -a "$RC" -eq 1
    INGRESSO=$L/dati/free-piena.txt lancia "$X" 4 3
    vero "esattamente alla soglia di avviso: OK" test "${OUT%% *}" = OK -a "$RC" -eq 0
    INGRESSO=$L/dati/free-cache.txt lancia "$X" 100 9
    vero "soglie 100 e 9: numeri, non testo" test "${OUT%% *}" = WARNING -a "$RC" -eq 1
    printf '%s\n' '               total        used        free      shared     buffers       cache   available' \
        'Mem:            1688         466        1181           4           4         182        1222' \
        'Swap:           2047           0        2047' >"$t/larga.txt"
    INGRESSO=$t/larga.txt uscita "formato con una colonna in più (free -mw)" "OK - disponibili 1222 MiB su 1688 (72%)" "$X" 20 10
    INGRESSO=$L/dati/free-vecchio.txt codice "formato vecchio, senza il dato che serve: 3" 3 "$X" 20 10
    vero "...niente su stdout" test -z "$OUT"
    printf 'ciao\n' >"$t/altro.txt"
    INGRESSO=$t/altro.txt codice "input che non è quello di free: 3" 3 "$X" 20 10
    codice "input vuoto: 3" 3 "$X" 20 10
    INGRESSO=$L/dati/free-cache.txt codice "AVVISO minore di CRITICO: 3" 3 "$X" 10 20
    INGRESSO=$L/dati/free-cache.txt codice "AVVISO uguale a CRITICO: 3" 3 "$X" 10 10
    INGRESSO=$L/dati/free-cache.txt codice "soglia non numerica: 3" 3 "$X" 20% 10
    INGRESSO=$L/dati/free-cache.txt codice "una soglia sola: 3" 3 "$X" 20
}

p_26_2() {
    script disco-nuovo.sh || return
    local t
    t=$(tmp)
    INGRESSO=$L/dati/lsblk.txt uscita "un solo disco davvero libero" "/dev/sdd 50G" "$X"
    vero "...codice 0" test "$RC" -eq 0
    printf '%s\n' \
        'NAME="/dev/nvme0n1" TYPE="disk" SIZE="476.9G" FSTYPE="" MOUNTPOINT="" PKNAME=""' \
        'NAME="/dev/nvme0n1p1" TYPE="part" SIZE="476.9G" FSTYPE="xfs" MOUNTPOINT="/" PKNAME="/dev/nvme0n1"' \
        'NAME="/dev/sda" TYPE="disk" SIZE="1.5T" FSTYPE="" MOUNTPOINT="" PKNAME=""' \
        'NAME="/dev/sdaa" TYPE="disk" SIZE="2T" FSTYPE="" MOUNTPOINT="" PKNAME=""' \
        'NAME="/dev/sdaa1" TYPE="part" SIZE="2T" FSTYPE="" MOUNTPOINT="" PKNAME="/dev/sdaa"' \
        'NAME="/dev/sdb" TYPE="disk" SIZE="3T" FSTYPE="" MOUNTPOINT="/mnt/un posto con spazi" PKNAME=""' \
        'NAME="/dev/loop0" TYPE="loop" SIZE="60M" FSTYPE="" MOUNTPOINT="" PKNAME=""' \
        'NAME="/dev/sdc" TYPE="disk" SIZE="10G" FSTYPE="" MOUNTPOINT="" PKNAME=""' >"$t/molti.txt"
    INGRESSO=$t/molti.txt uscita "/dev/sda è libero anche se /dev/sdaa non lo è" $'/dev/sda 1.5T\n/dev/sdc 10G' "$X"
    head -n 5 "$L/dati/lsblk.txt" >"$t/nessuno.txt"
    INGRESSO=$t/nessuno.txt codice "nessun disco libero: 1" 1 "$X"
    vero "...niente su stdout" test -z "$OUT"
    printf 'sda 100G disk\nsdb 50G disk\n' >"$t/altro.txt"
    INGRESSO=$t/altro.txt codice "input in un altro formato: 2" 2 "$X"
    codice "input vuoto: 2" 2 "$X"
    if command -v lsblk >/dev/null; then
        lsblk -Ppo NAME,TYPE,SIZE,FSTYPE,MOUNTPOINT,PKNAME >"$t/vero.txt" 2>/dev/null
        local sistema
        sistema=$(sed -n 's/.* PKNAME="\(.*\)"$/\1/p' "$t/vero.txt" | sort -u)
        INGRESSO=$t/vero.txt lancia "$X"
        vero "su questa macchina non propone dischi in uso" test -z "$(cut -d' ' -f1 <<<"$OUT" | grep -xF -- "${sistema:-nessuno}")" -a "$RC" -le 1
    fi
}

# atteso_occupa CARTELLA NOME...: righe attese, con le dimensioni prese da du.
atteso_occupa() {
    local c=$1 n
    shift
    for n in "$@"; do printf '%s %s\n' "$(du -sh -- "$c/$n" | cut -f1)" "$n"; done
    printf 'totale %s\n' "$(du -sh -- "$c" | cut -f1)"
}

p_26_3() {
    script chi-occupa.sh || return
    local t i
    t=$(tmp)
    uscita "nascosti, spazi, K e M, e un file da 2G che non occupa niente" \
        "$(atteso_occupa "$L/dati/var" .cache log "copie vecchie" nota.txt)" "$X" "$L/dati/var" 4
    vero "...codice 0" test "$RC" -eq 0
    uscita "con la barra finale" "$(atteso_occupa "$L/dati/var" .cache log)" "$X" "$L/dati/var/" 2
    uscita "cartella corrente" "$(atteso_occupa "$L/dati/var" .cache)" env -C "$L/dati/var" "$X" . 1
    mkdir -p "$t/con spazio/sotto/sotto"
    for i in 1 2 3 4 5 6 7; do head -c $((i * 300000)) /dev/zero >"$t/con spazio/f$i"; done
    head -c 4000000 /dev/zero >"$t/con spazio/sotto/sotto/x"
    uscita "senza N: cinque righe e il totale" "$(atteso_occupa "$t/con spazio" sotto f7 f6 f5 f4)" "$X" "$t/con spazio"
    uscita "N più grande delle voci" "$(atteso_occupa "$t/con spazio" sotto f7 f6 f5 f4 f3 f2 f1)" "$X" "$t/con spazio" 50
    if ((EUID != 0)); then
        mkdir "$t/con spazio/chiusa"
        chmod 000 "$t/con spazio/chiusa"
        lancia "$X" "$t/con spazio" 2
        vero "una cartella illeggibile: mostra il resto" test "$(head -n 2 <<<"$OUT" | cut -d' ' -f2 | paste -sd' ')" = "sotto f7"
        vero "...codice 1" test "$RC" -eq 1
        vero "...e lo dice su stderr" test -n "$ERR"
        chmod 700 "$t/con spazio/chiusa"
    fi
    mkdir "$t/vuota"
    uscita "cartella vuota: solo il totale" "$(atteso_occupa "$t/vuota")" "$X" "$t/vuota"
    codice "cartella inesistente: 2" 2 "$X" "$t/manca"
    codice "un file al posto della cartella: 2" 2 "$X" "$L/dati/var/nota.txt"
    codice "N=0: 2" 2 "$X" "$L/dati/var" 0
    codice "N non numerico: 2" 2 "$X" "$L/dati/var" tanti
    codice "senza argomenti: 2" 2 "$X"
}

# ---- Lezione 27 (extra) ----------------------------------------------------

p_27_1() {
    script e-vivo.sh || return
    local inizio ms veri=$PATH
    local PATH=$L/dati/bin:$PATH
    uscita "risponde sempre" "web01 ok, media 12.345 ms" "$X" web01
    vero "...codice 0" test "$RC" -eq 0
    uscita "una risposta persa su tre" "db01 instabile, persi 33%, media 12.345 ms" "$X" db01 3
    vero "...codice 1" test "$RC" -eq 1
    uscita "metà persi, con errori lungo la strada" "ufficio instabile, persi 50%, media 12.345 ms" "$X" ufficio 4
    vero "...codice 1" test "$RC" -eq 1
    inizio=$(date +%s%N)
    uscita "nessuna risposta" "nas muto" "$X" nas
    ms=$((($(date +%s%N) - inizio) / 1000000))
    vero "...codice 2" test "$RC" -eq 2
    vero "...in non più di 6 s (impiegati $ms ms)" test "$ms" -le 6500
    uscita "nessuna risposta, solo errori" "vecchio muto" "$X" vecchio 2
    vero "...codice 2" test "$RC" -eq 2
    uscita "nome che non esiste" "srv-inventato errore" "$X" srv-inventato
    vero "...codice 3" test "$RC" -eq 3
    vero "...con il motivo su stderr" test -n "$ERR"
    codice "N=0: 4" 4 "$X" web01 0
    codice "N non numerico: 4" 4 "$X" web01 tre
    codice "senza argomenti: 4" 4 "$X"
    PATH=$veri
    if command -v ping >/dev/null && ping -c 1 -W 1 127.0.0.1 >/dev/null 2>&1; then
        lancia "$X" 127.0.0.1 2
        vero "anche con il ping vero" corrisponde "$OUT" '^127\.0\.0\.1 ok, media [0-9.]+ ms$'
    fi
}

p_27_2() {
    script via-di-uscita.sh || return
    local t
    t=$(tmp)
    INGRESSO=$L/dati/rotte-portatile.txt uscita "tre rotte predefinite: vince la metrica più bassa" "10.20.0.254 enp0s31f6" "$X"
    vero "...codice 0" test "$RC" -eq 0
    INGRESSO=$L/dati/rotte-vpn.txt uscita "senza metrica e senza gateway" "diretta tun0" "$X"
    INGRESSO=$L/dati/rotte-isolata.txt codice "nessuna rotta predefinita: 1" 1 "$X"
    vero "...niente su stdout" test -z "$OUT"
    codice "nessuna rotta: 1" 1 "$X"
    echo 'default via 10.0.2.2 dev enp0s3 proto dhcp src 10.0.2.15 metric 100 ' >"$t/una.txt"
    INGRESSO=$t/una.txt uscita "una rotta sola" "10.0.2.2 enp0s3" "$X"
    printf '%s\n' '10.0.2.0/24 dev enp0s3 proto kernel scope link src 10.0.2.15 metric 1' \
        'default via 10.0.2.2 dev enp0s3 metric 100 onlink' 'default dev ppp0 scope link metric 50' >"$t/ordine.txt"
    INGRESSO=$t/ordine.txt uscita "parole in più, e una rotta di rete con metrica 1" "diretta ppp0" "$X"
    printf '%s\n' 'default via 10.0.0.1 dev eth0 proto static metric 20' 'default via 10.0.0.2 dev eth1 proto static' >"$t/zero.txt"
    INGRESSO=$t/zero.txt uscita "chi non ha metrica vince" "10.0.0.2 eth1" "$X"
}

# rete DESCRIZIONE SCENARIO CODICE STDOUT
rete() {
    local inizio ms
    inizio=$(date +%s%N)
    RETE=$2 uscita "$1" "$4" "$X" 8.8.8.8 example.com
    ms=$((($(date +%s%N) - inizio) / 1000000))
    vero "...codice $3" test "$RC" -eq "$3"
    vero "...in non più di 10 s (impiegati $ms ms)" test "$ms" -le 10500
}

p_27_3() {
    script dove-si-ferma.sh || return
    local PATH=$L/dati/bin:$PATH
    rete "tutto funziona" sana 0 $'rotta: 192.0.2.1\ngateway: risponde\ninternet: risponde\nnomi: risolti\nguasto: nessuno'
    rete "nessuna rotta" senza-rotta 1 $'rotta: assente\nguasto: rotta'
    rete "il gateway è giù" gateway-giu 2 $'rotta: 192.0.2.1\ngateway: muto\ninternet: muto\nguasto: gateway'
    rete "il gateway ignora i ping, ma la rete va" gateway-muto 0 $'rotta: 192.0.2.1\ngateway: muto\ninternet: risponde\nnomi: risolti\nguasto: nessuno'
    rete "il guasto è oltre il gateway" isolata 3 $'rotta: 192.0.2.1\ngateway: risponde\ninternet: muto\nguasto: internet'
    rete "i nomi non si risolvono" senza-dns 4 $'rotta: 192.0.2.1\ngateway: risponde\ninternet: risponde\nnomi: non risolti\nguasto: nomi'
    rete "il nome si risolve, ma quella macchina ignora i ping" nome-muto 0 $'rotta: 192.0.2.1\ngateway: risponde\ninternet: risponde\nnomi: risolti\nguasto: nessuno'
    codice "un argomento solo: 5" 5 "$X" 8.8.8.8
    codice "senza argomenti: 5" 5 "$X"
}

# ---- Avvio -----------------------------------------------------------------

scrivi_guardie

n=${1:-}
if [[ -z $n ]]; then
    echo "Uso: $0 NN [PROBLEMA] | stato" >&2
    exit 2
fi

# stato: per ogni lezione già preparata, prova tutti i problemi in silenzio e
# stampa una riga con l'esito di ciascuno. Serve ad aggiornare la mappa.
if [[ $n == stato ]]; then
    echo "Stato della palestra ($PALESTRA). Può richiedere qualche minuto."
    echo "✅ passa   ❌ non passa   · non ancora iniziato"
    for c in $(declare -F | awk '{print $3}' | sed -n 's/^p_\([^_]*\)_.*/\1/p' | sort -u); do
        L=$PALESTRA/l$c
        [[ $c == a* ]] && L=$PALESTRA/$c
        [[ -d $L/dati ]] || continue
        riga=
        for p in $(declare -F | awk '{print $3}' | grep "^p_${c}_" | sort -t_ -k3,3n); do
            esito=$(cd "$L" && "$p" 2>&1)
            if grep -qE 'manca .*(\.sh|\.txt)|o non è eseguibile' <<<"$esito" && ! grep -q '^  ok' <<<"$esito"; then
                segno="·"
            elif grep -q '^  NO' <<<"$esito"; then
                segno="❌"
            else
                segno="✅"
            fi
            riga+=" ${p##*_}$segno"
        done
        printf '%-4s%s\n' "$c" "$riga"
    done
    exit 0
fi
L=$PALESTRA/l$n
[[ $n == a* ]] && L=$PALESTRA/$n
if [[ ! -d $L/dati ]]; then
    echo "Manca $L/dati: lancia prima ./prepara.sh $n" >&2
    exit 2
fi

mapfile -t PROVE < <(declare -F | awk '{print $3}' | grep "^p_${n}_" | sort -t_ -k3,3n)
if [[ -n ${2:-} ]]; then
    if ! declare -F "p_${n}_$2" >/dev/null; then
        echo "Il problema $2 della lezione $n si controlla a mano: vedi la lezione." >&2
        exit 2
    fi
    PROVE=("p_${n}_$2")
fi

cd "$L" || exit 2
for p in "${PROVE[@]}"; do
    printf '\n== Lezione %s, problema %s ==\n' "$n" "${p##*_}"
    "$p"
done

printf '\nPassate: %d   Non passate: %d\n' "$PASSATE" "$FALLITE"
((FALLITE == 0))
