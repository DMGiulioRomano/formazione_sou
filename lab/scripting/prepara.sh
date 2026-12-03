#!/usr/bin/env bash
# Prepara la palestra di una lezione di scripting: crea palestra/lNN/dati/ con
# dati finti ma realistici e, dove serve, gli script rotti da riparare.
#
#   ./prepara.sh 04        prepara la lezione 04
#   ./prepara.sh tutte     prepara tutte le lezioni
#   ./prepara.sh a3        prepara l'area a3 degli allenamenti
#
# Rilanciarlo rigenera dati/ da zero, ma non tocca mai i tuoi script.
# Gira su Linux con i soli pacchetti di "base" (bash, coreutils, gawk, tar, gzip).
set -euo pipefail

RADICE=$(cd "$(dirname "$0")" && pwd)
PALESTRA=${PALESTRA:-$RADICE/palestra}
LEZIONI=(01 02 03 04 05 06 07 08 09 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 a1 a2 a3 a4 a5 a6 a7 a8)

# Giorni trascorsi dal 1970 per il giorno di riferimento dei dati di /etc/shadow.
# È fisso, così i risultati attesi non cambiano col passare del tempo.
GIORNO_ZERO=20760 # 2026-11-03

# Copia uno script rotto solo se manca: le tue riparazioni non si sovrascrivono.
script_rotto() {
    local nome=$1
    if [[ -e $nome ]]; then
        cat >/dev/null
    else
        cat >"$nome"
    fi
}

scrivi_passwd() {
    cat >"$1" <<'EOF'
root:x:0:0:root:/root:/bin/bash
bin:x:1:1:bin:/:/sbin/nologin
daemon:x:2:2:daemon:/:/sbin/nologin
nobody:x:65534:65534:Kernel Overflow User:/:/sbin/nologin
sshd:x:74:74:OpenSSH:/var/empty:/sbin/nologin
mario:x:1000:1000:Mario Rossi:/home/mario:/bin/bash
marta:x:1001:1001:Marta:/home/marta:/bin/zsh
zeno:x:1002:1002::/home/zeno:/bin/bash
anna:x:1003:1003:Anna Bianchi,Stanza 4:/home/anna:/bin/bash
backup:x:1004:1004:Utente tecnico:/srv/backup:/sbin/nologin
ex:x:1005:1005:Ex dipendente:/home/ex:/bin/false
gianni:x:999:999:Servizio:/var/lib/gianni:/bin/bash
EOF
}

# Log di un server web: 370 richieste, ordinate per ora. I numeri sono
# pseudocasuali ma riproducibili, perché il generatore è scritto qui.
scrivi_access_log() {
    awk 'function rnd(n) { seme = (seme * 16807) % 2147483647; return seme % n }
    BEGIN {
        seme = 12345
        n = split("203.0.113.7:120 198.51.100.23:85 192.0.2.44:60 203.0.113.9:40 198.51.100.5:25 192.0.2.10:25 203.0.113.200:10 10.0.0.5:5", ip, " ")
        np = split("/index.html /login /api/stato /static/app.js /static/logo.png /admin /wp-login.php", url, " ")
        i = 0
        for (k = 1; k <= n; k++) {
            split(ip[k], b, ":")
            for (j = 0; j < b[2]; j++) {
                i++
                st = 200
                if (i % 37 == 0) st = 500
                else if (i % 11 == 0) st = 404
                else if (i % 13 == 0) st = 301
                else if (i % 17 == 0) st = 304
                dim = (st == 304) ? "-" : 200 + rnd(5000)
                r = rnd(100)
                h = (r < 40) ? 9 : (r < 70) ? 14 : rnd(24)
                ora = sprintf("%02d:%02d:%02d", h, rnd(60), rnd(60))
                printf "%s\t%s - - [02/Nov/2026:%s +0100] \"GET %s HTTP/1.1\" %d %s\n", ora, b[1], ora, url[rnd(np) + 1], st, dim
            }
        }
    }' | LC_ALL=C sort -s -t "$(printf '\t')" -k1,1 | cut -f2- >"$1"
}

# Log di sshd, con le stesse righe che si trovano davvero su un server esposto.
scrivi_auth_log() {
    awk 'function rnd(n) { seme = (seme * 16807) % 2147483647; return seme % n }
    function riga(testo) {
        ora = sprintf("%02d:%02d:%02d", rnd(24), rnd(60), rnd(60))
        printf "%s\tNov  2 %s web01 %s\n", ora, ora, testo
    }
    function ripeti(quante, testo,    q) {
        for (q = 0; q < quante; q++) riga("sshd[" (1000 + rnd(9000)) "]: " testo " port " (30000 + rnd(30000)) " ssh2")
    }
    BEGIN {
        seme = 777
        ripeti(30, "Failed password for root from 203.0.113.7")
        ripeti(12, "Failed password for invalid user admin from 203.0.113.7")
        ripeti(9,  "Failed password for invalid user test from 198.51.100.23")
        ripeti(4,  "Failed password for root from 192.0.2.44")
        ripeti(6,  "Failed password for invalid user from from 198.51.100.66")
        ripeti(20, "Accepted publickey for mario from 192.0.2.10")
        ripeti(1,  "Accepted password for anna from 203.0.113.7")
        for (q2 = 0; q2 < 5; q2++) riga("sshd[" (1000 + rnd(9000)) "]: Connection closed by 198.51.100.23 port " (30000 + rnd(30000)))
        for (q2 = 0; q2 < 24; q2++) riga("CRON[" (1000 + rnd(9000)) "]: pam_unix(cron:session): session opened for user root")
    }' | LC_ALL=C sort -s -t "$(printf '\t')" -k1,1 | cut -f2- >"$1"
}

l01() {
    printf 'riga %s\n' {1..12} >"dati/nome con spazi.log"
    printf 'unica riga\n' >dati/corto.log
    printf '[rete]\nporta = 8080\n' >"dati/conf di prova.ini"
    script_rotto conta-righe.sh <<'EOF'
#!/usr/bin/env bash
# Conta le righe del file passato come primo argomento.
file = $1
righe=wc -l < $file
echo '$file: $righe righe'
EOF
}

l02() {
    scrivi_passwd dati/passwd
    cat >dati/df.txt <<'EOF'
Filesystem     1024-blocks      Used Available Capacity Mounted on
/dev/sda1         18350080   7707033  10643047      42% /
/dev/sda3          1048576     94372    954204       9% /boot
/dev/sda4          8388608   7130317   1258291      85% /var
/dev/sda5          2097152   2034237     62915      97% /var/log
/dev/sda6         41943040  40265318   1677722      96% /home
tmpfs              2097152         0   2097152       0% /run/user/1000
EOF
    mkdir -p dati/contenuto/sito
    printf 'benvenuti\n' >dati/contenuto/sito/index.html
    printf 'nota di servizio\n' >dati/nota.txt
    (
        cd dati/contenuto
        tar -cf ../pacchetto.tar sito
        tar -czf ../pacchetto.tar.gz sito
        tar -czf ../pacchetto.tgz sito
    )
    gzip -c dati/nota.txt >dati/nota.txt.gz
    printf 'non sono un archivio\n' >dati/strano.rar
    rm -f dati/nota.txt
}

l03() {
    mkdir -p dati/nomi-difficili/una_cartella dati/vuota dati/vecchi/log dati/vecchi/cache
    (
        cd dati/nomi-difficili
        : >uno.txt
        : >"due parole.txt"
        : >-inizia-col-trattino.txt
        : >"asterisco*.txt"
        : >gia.bak
    )
    (
        cd dati/vecchi
        head -c 1000 /dev/zero >log/app.log.1
        head -c 2000 /dev/zero >"log/app log.2"
        head -c 500 /dev/zero >log/app.log
        head -c 300 /dev/zero >cache/x.tmp
        head -c 100 /dev/zero >cache/recente.tmp
        touch -d '40 days ago' log/app.log.1
        touch -d '60 days ago' "log/app log.2"
        touch -d '35 days ago' cache/x.tmp
        touch -d '2 days ago' cache/recente.tmp
        touch -d '90 days ago' log cache
    )
    cat >dati/instabile.sh <<'EOF'
#!/usr/bin/env bash
# Simula un servizio che si riprende: fallisce le prime due chiamate che usano lo
# stesso file contatore, poi riesce.
contatore=${1:?serve il file contatore}
n=$(( $(cat "$contatore" 2>/dev/null || echo 0) + 1 ))
echo "$n" >"$contatore"
(( n >= 3 ))
EOF
    chmod +x dati/instabile.sh
}

l04() {
    scrivi_passwd dati/passwd
    scrivi_access_log dati/access.log
    scrivi_auth_log dati/auth.log
    cat >dati/group <<'EOF'
root:x:0:
wheel:x:10:mario,anna
mario:x:1000:
marta:x:1001:
zeno:x:1002:
anna:x:1003:
sviluppo:x:2000:zeno,mario,zeno
vuoto:x:2001:
backup:x:1004:
ex:x:1005:
gianni:x:999:
EOF
}

l05() {
    scrivi_access_log dati/access.log
    cat >dati/sito.conf.tmpl <<'EOF'
server {
    server_name {{DOMINIO}};
    root {{ROOT}};
    add_header X-Titolo "{{TITOLO}}";
    # {{DOMINIO}} gestito da {{ADMIN}}
}
EOF
    cat >dati/sshd_config <<'EOF'
# Configurazione di esempio del demone SSH
#Port 22
PermitRootLogin yes
#PasswordAuthentication yes
PasswordAuthenticationExtra no
# PermitRootLogin va disattivato in produzione
#UsePAM yes
UsePAM yes
EOF
}

l06() {
    cat >dati/consumi.txt <<'EOF'
nginx 120
postgres 2048
redis 64
cron 9
sshd 12
test-app 5
test-db 700
php-fpm 350
EOF
    script_rotto pulisci-rotto.sh <<'EOF'
#!/usr/bin/env bash
# Svuota la cartella passata come argomento.
# ATTENZIONE: non lanciarlo. Il problema 1 chiede di capire perché.
DIR=$1
cd $DIR
rm -rf *
echo "Pulita $DIR"
EOF
}

l07() {
    scrivi_passwd dati/passwd
    cat >dati/group <<'EOF'
root:x:0:
wheel:x:998:mario
staff:x:50:
mario:x:1000:
EOF
    cat >dati/nuovi-utenti.csv <<'EOF'
# nome;gruppo;shell;scadenza
luca;sviluppo;/bin/bash;2027-06-30
sara;sviluppo;/bin/zsh;

mario;sviluppo;/bin/bash;2027-06-30
Nome Sbagliato;sviluppo;/bin/bash;
teo;ops;/sbin/nologin;31-12-2027
piero;ops;/bin/bash;2027-01-31
dana;staff;/bin/bash;
EOF
    local z=$GIORNO_ZERO
    cat >dati/shadow <<EOF
root:\$6\$sale\$hash:$((z - 100)):0:99999:7:::
bin:*:$((z - 500))::::::
mario:\$6\$sale\$hash:$((z - 85)):0:90:7:::
anna:\$6\$sale\$hash:$((z - 80)):0:90:7:::
zeno:\$6\$sale\$hash:$((z - 100)):0:90:7:::
marta:\$6\$sale\$hash:$((z - 10)):0:90:7:::
ex:!\$6\$sale\$hash:$((z - 200)):0:90:7:::
backup:*:$((z - 300)):0:90:7:::
gianni:\$6\$sale\$hash:$((z - 50)):0::7:::
teo:\$6\$sale\$hash:0:0:90:7:::
EOF
    mkdir -p dati/albero/dir-aperta dati/albero/tmp-ok dati/albero/sotto
    (
        cd dati/albero
        : >normale
        : >suid.bin
        : >sgid.bin
        : >aperto.txt
        : >"nome con spazi.txt"
        : >sotto/segreto
        ln -sf /etc/passwd link-innocuo
        chgrp "$(id -g)" sgid.bin
        chmod 644 normale
        chmod 4755 suid.bin
        chmod 2755 sgid.bin
        chmod 666 aperto.txt "nome con spazi.txt"
        chmod 777 dir-aperta
        chmod 1777 tmp-ok
        chmod 600 sotto/segreto
    )
}

l08() {
    mkdir -p "dati/sito web/immagini" dati/backup
    (
        cd "dati/sito web"
        printf '<h1>home</h1>\n' >index.html
        printf 'porta=8080\n' >"conf server.ini"
        head -c 2048 /dev/zero >immagini/logo.png
    )
    local d
    for d in 20261028 20261029 20261030 20261031 20261101; do
        : >"dati/backup/web_$d-020000.tar.gz"
        : >"dati/backup/web_$d-020000.tar.gz.sha256"
    done
    : >dati/backup/web2_20260101-020000.tar.gz
    : >dati/backup/db_20260101-020000.tar.gz
}

l09() {
    cat >dati/ps.txt <<'EOF'
USER         PID STAT %CPU %MEM COMMAND
root           1 Ss    0.1  0.5 systemd
root         200 Ss    0.0  2.5 systemd-journal
mario       1000 Sl   12.0 20.5 firefox
mario       1010 R    30.0  4.0 python3
postgres     800 Ss    1.0 15.2 postgres
postgres     801 Ss    0.5  7.3 postgres
anna        1200 Z     0.0  0.0 defunct
anna        1300 S     0.0  2.0 bash
root         300 Z+    0.0  0.0 defunct
EOF
}

l10() {
    mkdir -p dati/bin uscita
    cat >dati/bin/misura <<'EOF'
#!/bin/sh
echo "misura: ok"
EOF
    chmod +x dati/bin/misura
    printf 'INFO avvio\nERRORE disco\nINFO controllo\nERRORE rete\nERRORE rete\n' >dati/eventi.log
    script_rotto rapporto.sh <<'EOF'
#!/usr/bin/env bash
# Scrive lo stato del sistema in uscita/stato.txt. Pensato per girare ogni notte.
export PATH="$PATH:dati/bin"
misura > uscita/stato.txt
grep -c ERRORE dati/eventi.log >> uscita/stato.txt
echo "generato da $USER il $(date +%F)" >> uscita/stato.txt
EOF
    chmod +x rapporto.sh
    # Esportazione di journalctl -o json: un evento per riga.
    cat >dati/journal.json <<'EOF'
{"__REALTIME_TIMESTAMP": "1793663400123456", "PRIORITY": "3", "SYSLOG_IDENTIFIER": "backup", "MESSAGE": "disco pieno", "_HOSTNAME": "lab-rocky", "_SYSTEMD_UNIT": "backup.service"}
{"__REALTIME_TIMESTAMP": "1793664000123456", "PRIORITY": "3", "SYSLOG_IDENTIFIER": "backup", "MESSAGE": "disco pieno", "_HOSTNAME": "lab-rocky", "_SYSTEMD_UNIT": "backup.service"}
{"__REALTIME_TIMESTAMP": "1793664900123456", "PRIORITY": "6", "SYSLOG_IDENTIFIER": "sshd", "MESSAGE": "Accepted publickey", "_HOSTNAME": "lab-rocky", "_SYSTEMD_UNIT": "sshd.service"}
{"__REALTIME_TIMESTAMP": "1793667720123456", "PRIORITY": "3", "SYSLOG_IDENTIFIER": "httpd", "MESSAGE": "AH00072: make_sock: could not bind", "_HOSTNAME": "lab-rocky", "_SYSTEMD_UNIT": "httpd.service"}
{"__REALTIME_TIMESTAMP": "1793667780123456", "PRIORITY": "2", "SYSLOG_IDENTIFIER": "httpd", "MESSAGE": "critico", "_HOSTNAME": "lab-rocky", "_SYSTEMD_UNIT": "httpd.service"}
{"__REALTIME_TIMESTAMP": "1793673000123456", "PRIORITY": "3", "SYSLOG_IDENTIFIER": "backup", "MESSAGE": "tar: errore di scrittura", "_HOSTNAME": "lab-rocky", "_SYSTEMD_UNIT": "backup.service"}
{"__REALTIME_TIMESTAMP": "1793675400123456", "PRIORITY": "4", "SYSLOG_IDENTIFIER": "crond", "MESSAGE": "avviso", "_HOSTNAME": "lab-rocky", "_SYSTEMD_UNIT": "crond.service"}
{"__REALTIME_TIMESTAMP": "1793675460123456", "PRIORITY": "3", "SYSLOG_IDENTIFIER": "kernel", "MESSAGE": "I/O error, dev sda", "_HOSTNAME": "lab-rocky"}
{"__REALTIME_TIMESTAMP": "1793678400123456", "PRIORITY": "0", "SYSLOG_IDENTIFIER": "systemd-logind", "MESSAGE": "emergenza", "_HOSTNAME": "lab-rocky", "_SYSTEMD_UNIT": "systemd-logind.service"}
{"__REALTIME_TIMESTAMP": "1793685540123456", "PRIORITY": "3", "SYSLOG_IDENTIFIER": "postgres", "MESSAGE": "connessione persa", "_HOSTNAME": "lab-rocky", "_SYSTEMD_UNIT": "postgresql.service"}
{"__REALTIME_TIMESTAMP": "1793685600123456", "PRIORITY": "3", "SYSLOG_IDENTIFIER": "postgres", "MESSAGE": "fuori finestra", "_HOSTNAME": "lab-rocky", "_SYSTEMD_UNIT": "postgresql.service"}
{"__REALTIME_TIMESTAMP": "1793691000123456", "PRIORITY": "3", "SYSLOG_IDENTIFIER": "httpd", "MESSAGE": "fuori finestra", "_HOSTNAME": "lab-rocky", "_SYSTEMD_UNIT": "httpd.service"}
EOF
}

l11() {
    cat >dati/sentinella.conf <<'EOF'
# tipo   parametri
disco    /  80 90
disco    /var 80 90
file     /etc/passwd
processo systemd
comando  true
EOF
    cat >dati/regola.txt <<'EOF'
report.txt: a.txt b.txt
	cat a.txt b.txt > report.txt
	echo fatto
EOF
}

l12() {
    mkdir -p dati/bin
    # Finto VBoxManage: stesso formato di quello vero, con VM scelte per mettere alla prova.
    cat >dati/bin/VBoxManage <<'EOF'
#!/usr/bin/env bash
case ${1:-} in
    list)
        printf '"%s" {0000-%s}\n' lab-arch 1 "lab rocky" 2 "senza rete" 3 web 4
        ;;
    showvminfo)
        echo "name=\"$2\""
        case $2 in
            lab-arch)
                echo 'Forwarding(0)="ssh,tcp,127.0.0.1,2222,,22"'
                ;;
            "lab rocky")
                echo 'Forwarding(0)="ssh,tcp,127.0.0.1,2223,,22"'
                echo 'Forwarding(1)="http,tcp,127.0.0.1,8080,,80"'
                ;;
            "senza rete")
                echo 'description="Forwarding da configurare"'
                ;;
            web)
                echo 'Forwarding(0)="https,tcp,,8443,,443"'
                ;;
            *)
                echo "VBoxManage: error: Could not find a registered machine named '$2'" >&2
                exit 1
                ;;
        esac
        ;;
    *)
        echo "VBoxManage: comando non previsto da questa finta" >&2
        exit 2
        ;;
esac
EOF
    # Finto ssh: come quello vero, legge lo stdin che eredita.
    cat >dati/bin/remoto <<'EOF'
#!/usr/bin/env bash
cat >/dev/null
if [[ $1 == spento ]]; then
    echo "remoto: $1: connessione rifiutata" >&2
    exit 255
fi
echo "[$1] $2"
EOF
    # Finto programma di esportazione: il database "rotto" si interrompe a metà.
    cat >dati/bin/dump <<'EOF'
#!/usr/bin/env bash
echo "-- esportazione di $1"
echo "INSERT INTO clienti VALUES (1);"
if [[ $1 == rotto ]]; then
    echo "dump: errore di lettura a metà tabella" >&2
    exit 3
fi
echo "INSERT INTO clienti VALUES (2);"
echo "-- fine"
EOF
    chmod +x dati/bin/*
    printf '# macchine del laboratorio\nalfa\n\nbeta\nspento\ngamma' >dati/macchine.txt
    printf 'vim\nbash\ngit\nbash\ncurl\n' >dati/pacchetti-a.txt
    printf 'git\nzsh\nbash\nnginx\n' >dati/pacchetti-b.txt
    mkdir -p "dati/progetti/sito web" dati/progetti/api dati/progetti/vuoto
    echo "note del sito" >"dati/progetti/sito web/nota.txt"
    echo "note delle api" >dati/progetti/api/nota.txt
}

l13() {
    mkdir -p dati/vetrina
    touch dati/vetrina/a.txt dati/vetrina/b.txt "dati/vetrina/file con spazi.txt"
    cat >dati/spazio.txt <<'DATI'
# utente;home;megabyte;quota
anna;/home/anna;512;12.5

mario;/home/mario;20480;85
utentelungone;/home/utente prova;7;0.3
DATI
}

l14() {
    # Questa lezione non ha bisogno di dati: gli ingressi sono numeri.
    printf 'Gli ingressi di questa lezione sono numeri: non servono file.\n' >dati/LEGGIMI
}

l15() {
    printf '%s\n' 'login ok user=mario password=Segreta1 from 203.0.113.7' \
        'DB_PASSWORD:  abc  porta=5432' 'passwordless=yes' 'carta 4111111111111111 scade' \
        '  	rientro con \\ barre e password=' 'Secret=a secret=b apiToken=xyz;tokens=3' \
        '' 'numero 41111111111111112 troppo lungo' 'Il campo password non va' >dati/assistenza.log
    printf 'ultima riga token=senza-a-capo' >>dati/assistenza.log
    printf '%s\n' 'https://example.com' 'HTTPS://mario:segreta@Example.COM:8443/a/b?x=1' \
        'ssh://git@[2001:db8::1]:2222/repo.git' 'redis://cache:6379' >dati/servizi.txt
}

l16() {
    printf '%s\n' '# host;ruolo;ambiente' 'web01;web;prod' 'web02;Web;prod' 'db01;db;prod' '' \
        'web03;web;test' 'db02;db;prod' 'web01;web;test' 'mail01;posta' >dati/macchine.txt
    printf 'cache01;cache;test' >>dati/macchine.txt
    cat >dati/app.ini <<'DATI'
; configurazione dell'app
nome = demo
[db]
host = db.interno
porta=5432
password = a;b=c#d
[ cache ]
host    =   cache.interno
  # commento rientrato
porta = 6379
[db]
porta = 6432
DATI
    sed 's/$/\r/' dati/app.ini >dati/app-windows.ini
    mkdir -p dati/foto/vacanze dati/foto/vecchie dati/foto/doc
    (
        cd dati/foto
        printf 'JPEG del mare\n' | tee vacanze/mare.jpg "copia di mare.jpg" "vecchie/mare (1).jpg" >/dev/null
        printf 'relazione annuale\n' | tee doc/relazione.txt "doc/relazione finale.txt" >/dev/null
        printf 'contenuto unico\n' >unico.txt
        printf 'contenuto diver\n' >"stessa dimensione.txt"
        printf 'nome strano\n' | tee f.txt $'a capo\nqui.txt' >/dev/null
        : >vuoto1
        : >vuoto2
        ln -s vacanze/mare.jpg link-mare.jpg
    )
    cat >dati/app.conf <<'DATI'
# configurazione
NOME=demo
PORTA=8080
  RIENTRO=si
MESSAGGIO="ciao a tutti"
SINGOLE='$HOME resta così'
COMANDO=$(touch pwned)
URL=http://host/?a=1&b=2
1SBAGLIATA=x
CON SPAZIO=x
VUOTA=
DATI
}

l17() {
    # regex.txt è il tuo file: si crea solo se manca.
    script_rotto regex.txt <<'DATI'
# Un nome per riga, poi uno spazio e la tua espressione ERE (quella di grep -E).
# Il correttore la prova con grep -Ex: non servono ^ e $.
cifre
intero
colore
ipv4
mac
data
ora
utente
email
semver
assoluto
vuota
porta
host
DATI
    cat >dati/app.log <<'DATI'
2026-11-03 02:14:00 INFO avvio del servizio
2026-11-03 02:14:07 ERROR connessione al database fallita
java.net.ConnectException: Connection refused
    at db.Pool.connect(Pool.java:42)
    at app.Main.main(Main.java:7)
2026-11-03 02:14:30 WARN coda lenta
    at app.ErrorHandler.handle(ErrorHandler.java:3)
  2026-11-03 02:14:35 ERROR rientrata, fa parte dell'avviso
2026-11-03 02:14:31 ERRORE messaggio da un modulo italiano
2026-11-03 02:15:00 ERROR timeout sulla coda
2026-11-03 02:16:00 INFO ripresa
2026-11-03 02:17:00 ERROR disco pieno
DATI
    printf 'Caused by: java.io.IOException: No space left on device' >>dati/app.log
    cat >dati/access.log <<'DATI'
203.0.113.7 - - [02/Nov/2026:09:14:03 +0100] "GET /index.html HTTP/1.1" 200 5120 "-" "Mozilla/5.0 (X11; Linux)"
198.51.100.23 - mario [02/Nov/2026:09:15:10 +0100] "POST /login HTTP/1.1" 302 - "https://sito/" "curl/8.0, test"
192.0.2.44 - - [02/Nov/2026:10:00:00 +0100] "-" 400 0 "-" "-"
192.0.2.10 - - [03/Dec/2026:23:59:59 +0100] "GET /cerca?q=a,b HTTP/1.1" 200 99 "-" "Bot \"strano\" 1.0"
questa riga non è un log
10.0.0.5 - - [04/Jan/2027:00:00:01 +0000] "HEAD / HTTP/1.0" 200 0 "-" "Wget"
DATI
}

l18() {
    # Un comando che parla su entrambi i canali, per provare con-log.sh a mano.
    cat >dati/chiacchierone <<'DATI'
#!/usr/bin/env bash
echo "inizio"
for i in 1 2 3; do echo "passo $i"; echo "avviso $i" >&2; sleep 0.2; done
printf 'ultima riga senza a capo'
exit 3
DATI
    chmod +x dati/chiacchierone
    printf 'sì\n' >dati/risposta-si.txt
}

l19() {
    mkdir -p dati/bin "dati/grandi/cartella con spazi/sotto" "dati/da archiviare/sito web" dati/log
    # Il collega lo ha salvato da Windows: ogni riga finisce con \r\n.
    sed 's/$/\r/' <<'DATI' | script_rotto somma-usato.sh
#!/usr/bin/env bash
# Somma la colonna Used di un output di df -P salvato in un file.
tot=0
while read -r fs blocchi usati resto; do
    [[ $usati =~ ^[0-9]+$ ]] || continue
    tot=$((tot + usati))
done <"$1"
echo "usati: $tot"
DATI
    script_rotto stato-servizio.sh <<'DATI'
#!/usr/bin/env bash
# Dice se un servizio è attivo: codice 0 se lo è, 1 se no.
controlla() {
    local stato=$(servizio is-active "$1")
    if [ $? -ne 0 ]; then
        echo "$1: fermo ($stato)"
        return 1
    fi
    echo "$1: attivo"
}
controlla "$1"
DATI
    script_rotto trova-grandi.sh <<'DATI'
#!/usr/bin/env bash
# Elenca i file più grandi di MB megabyte (10 se manca) sotto CARTELLA.
if [ -n $2 ]; then
    soglia=$2
else
    soglia=10
fi
if [ $1 = "" ]; then
    echo "uso: $0 CARTELLA [MB]" >&2
    exit 2
fi
find $1 -type f -size +${soglia}M | sort
DATI
    script_rotto archivia.sh <<'DATI'
#!/usr/bin/env bash
# Archivia la cartella SORGENTE in DEST/archivio.tar.gz.
SORGENTE=$1
DEST=$2
cd $DEST
tar -czf archivio.tar.gz -C "$(dirname $SORGENTE)" "$(basename $SORGENTE)"
echo "$DEST/archivio.tar.gz"
DATI
    script_rotto ha-errori.sh <<'DATI'
#!/usr/bin/env bash
# Stampa i file che contengono ERROR. Codice 1 se ce n'è almeno uno.
trovati=0
for f in "$@"; do
    grep -q ERROR "$f"
    echo "controllato: $f" >&2
    if [ $? -eq 0 ]; then
        echo "$f"
        trovati=1
    fi
done
exit $trovati
DATI
    script_rotto fine-mese.sh <<'DATI'
#!/usr/bin/env bash
# Quanti giorni mancano alla fine del mese di una data AAAA-MM-GG.
anno=$(date -d "$1" +%Y)
mese=$(date -d "$1" +%m)
giorno=$(date -d "$1" +%d)
prossimo=$((mese + 1))
if [ $prossimo -eq 13 ]; then prossimo=1; anno=$((anno + 1)); fi
ultimo=$(date -d "$anno-$prossimo-01 -1 day" +%d)
echo $((ultimo - giorno))
DATI
    cat >dati/lento-originale.sh <<'DATI'
#!/usr/bin/env bash
# Conta le richieste fallite (4xx e 5xx) per IP e stampa le dieci peggiori.
declare -A falliti
while read -r riga; do
    ip=$(echo "$riga" | cut -d' ' -f1)
    stato=$(echo "$riga" | awk '{print $9}')
    if [[ $stato == [45]?? ]]; then
        falliti[$ip]=$(( ${falliti[$ip]:-0} + 1 ))
    fi
done <"$1"
for ip in "${!falliti[@]}"; do
    echo "${falliti[$ip]} $ip"
done | sort -k1,1nr -k2,2 | head -n 10
DATI
    chmod +x dati/lento-originale.sh
    script_rotto lento.sh <dati/lento-originale.sh
    chmod +x ./*.sh
    cat >dati/bin/servizio <<'DATI'
#!/usr/bin/env bash
# Finto systemctl is-active: stessi codici di quello vero.
[[ $1 == is-active ]] || exit 2
case $2 in
    sshd | crond) echo active ;;
    httpd) echo inactive; exit 3 ;;
    *) echo unknown; exit 4 ;;
esac
DATI
    chmod +x dati/bin/servizio
    cat >dati/df.txt <<'DATI'
Filesystem     1024-blocks    Used Available Capacity Mounted on
/dev/sda1         18350080 7707033  10643047      42% /
/dev/sda3          1048576   94372    954204       9% /boot
tmpfs              2097152       0   2097152       0% /run/user/1000
DATI
    truncate -s 11M "dati/grandi/cartella con spazi/grande.img"
    truncate -s 1M "dati/grandi/cartella con spazi/piccolo.img"
    truncate -s 30M "dati/grandi/cartella con spazi/sotto/enorme.img"
    echo "pagina" >"dati/da archiviare/sito web/index.html"
    printf 'INFO ok\nERROR rotto\n' >dati/log/a.log
    printf 'INFO ok\n' >dati/log/b.log
    printf 'WARN quasi\nERROR di nuovo\n' >"dati/log/c con spazi.log"
    awk 'function rnd(n) { seme = (seme * 16807) % 2147483647; return seme % n }
    BEGIN {
        seme = 4242
        split("200 200 200 200 200 301 304 404 403 500 502 503", st, " ")
        for (i = 0; i < 100000; i++) {
            ip = (rnd(3) ? "203.0.113." : "198.51.100.") (rnd(40) + 1)
            printf "%s - - [02/Nov/2026:%02d:%02d:%02d +0100] \"GET /p%d HTTP/1.1\" %s %d \"-\" \"agente\"\n", ip, int(i / 4200), rnd(60), rnd(60), rnd(50), st[rnd(12) + 1], rnd(9000)
        }
    }' >dati/grande.log
}

l20() {
    mkdir -p dati/bin
    printf '%s\n' '# macchine da controllare' alfa beta '' gamma spenta delta epsilon >dati/macchine.txt
    cat >dati/bin/controlla <<'DATI'
#!/usr/bin/env bash
# Finto controllo di una macchina: impiega un secondo e parla su entrambi i canali.
echo "controllo $1"
sleep 1
if [[ $1 == spenta ]]; then echo "$1: non risponde" >&2; exit 1; fi
echo "$1: ok"
DATI
    chmod +x dati/bin/controlla
    printf '2026-11-03 02:00:00 INFO avvio\n' >dati/app.log
}

l21() {
    mkdir -p dati/bin
    # Finto curl: capisce le opzioni più comuni e simula pochi siti immaginari.
    cat >dati/bin/curl <<'DATI'
#!/usr/bin/env bash
silenzio=0 mostra=0 fallisci=0 segui=0 testa=0 uscita=- formato= max= url=
while (($#)); do
    case $1 in
        -s | --silent) silenzio=1 ;;
        -S | --show-error) mostra=1 ;;
        -f | --fail) fallisci=1 ;;
        -L | --location) segui=1 ;;
        -I | --head) testa=1 ;;
        -sS | -Ss) silenzio=1 mostra=1 ;;
        -fsS | -sSf | -fs | -sf) silenzio=1 fallisci=1; [[ $1 == *S* ]] && mostra=1 ;;
        -sL | -Ls) silenzio=1 segui=1 ;;
        -o | --output) uscita=$2; shift ;;
        -o*) uscita=${1#-o} ;;
        -w | --write-out) formato=$2; shift ;;
        --write-out=*) formato=${1#*=} ;;
        -m | --max-time) max=$2; shift ;;
        -m*) max=${1#-m} ;;
        --max-time=*) max=${1#*=} ;;
        --connect-timeout | --retry | -A | --user-agent | -H | --header) shift ;;
        -*) ;;
        *) url=$1 ;;
    esac
    shift
done
errore() { if ((!silenzio || mostra)); then echo "curl: ($1) $2" >&2; fi; }
scrivi() {
    local f=${formato//'%{http_code}'/$1}
    f=${f//'%{response_code}'/$1}
    f=${f//'%{time_total}'/$2}
    printf '%b' "$f"
}
host=${url#*://}; host=${host%%/*}; percorso=/${url#*://*/}; [[ $url == *://*/* ]] || percorso=/
case $host in
    giu) errore 7 "Failed to connect to giu port 80: Connection refused"; scrivi 000 0.001000; exit 7 ;;
    lento)
        if [[ -n $max ]] && ((${max%%.*} < 30)); then
            sleep "$max"; errore 28 "Operation timed out after ${max} seconds with 0 bytes received"; scrivi 000 "$max"; exit 28
        fi
        sleep 30; exit 0 ;;
    sito) ;;
    *) errore 6 "Could not resolve host: $host"; scrivi 000 0.002000; exit 6 ;;
esac
case $percorso in
    /mancante) codice=404 ;;
    /errore) codice=500 ;;
    /sposta) if ((segui)); then codice=200; else codice=301; fi ;;
    *) codice=200 ;;
esac
if ((testa)); then corpo="HTTP/1.1 $codice"$'\n'; else corpo="<html>pagina $percorso</html>"$'\n'; fi
if ((fallisci && codice >= 400)); then
    errore 22 "The requested URL returned error: $codice"; scrivi "$codice" 0.031000; exit 22
fi
if [[ $uscita == - ]]; then printf '%s' "$corpo"; else printf '%s' "$corpo" >"$uscita"; fi
scrivi "$codice" 0.042517
DATI
    chmod +x dati/bin/curl
    cat >dati/ip-addr.json <<'DATI'
[{"ifindex":1,"ifname":"lo","flags":["LOOPBACK","UP","LOWER_UP"],"mtu":65536,"qdisc":"noqueue","operstate":"UNKNOWN","group":"default","txqlen":1000,"link_type":"loopback","address":"00:00:00:00:00:00","broadcast":"00:00:00:00:00:00","addr_info":[{"family":"inet","local":"127.0.0.1","prefixlen":8,"scope":"host","label":"lo","valid_life_time":4294967295,"preferred_life_time":4294967295},{"family":"inet6","local":"::1","prefixlen":128,"scope":"host","valid_life_time":4294967295,"preferred_life_time":4294967295}]},{"ifindex":2,"ifname":"enp0s3","flags":["BROADCAST","MULTICAST","UP","LOWER_UP"],"mtu":1500,"qdisc":"fq_codel","operstate":"UP","group":"default","txqlen":1000,"link_type":"ether","address":"08:00:27:3a:1b:2c","broadcast":"ff:ff:ff:ff:ff:ff","addr_info":[{"family":"inet","local":"10.0.2.15","prefixlen":24,"broadcast":"10.0.2.255","scope":"global","dynamic":true,"noprefixroute":true,"label":"enp0s3","valid_life_time":86313,"preferred_life_time":86313},{"family":"inet6","local":"fe80::a00:27ff:fe3a:1b2c","prefixlen":64,"scope":"link","noprefixroute":true,"valid_life_time":4294967295,"preferred_life_time":4294967295}]},{"ifindex":3,"ifname":"enp0s8","flags":["BROADCAST","MULTICAST","UP","LOWER_UP"],"mtu":1500,"qdisc":"fq_codel","operstate":"UP","group":"default","txqlen":1000,"link_type":"ether","address":"08:00:27:4d:5e:6f","broadcast":"ff:ff:ff:ff:ff:ff","addr_info":[{"family":"inet","local":"192.168.56.10","prefixlen":24,"broadcast":"192.168.56.255","scope":"global","noprefixroute":true,"label":"enp0s8","valid_life_time":4294967295,"preferred_life_time":4294967295},{"family":"inet","local":"192.168.56.11","prefixlen":24,"broadcast":"192.168.56.255","scope":"global","secondary":true,"label":"enp0s8","valid_life_time":4294967295,"preferred_life_time":4294967295}]},{"ifindex":4,"ifname":"docker0","flags":["NO-CARRIER","BROADCAST","MULTICAST","UP"],"mtu":1500,"qdisc":"noqueue","operstate":"DOWN","group":"default","link_type":"ether","address":"02:42:ac:11:00:01","broadcast":"ff:ff:ff:ff:ff:ff","addr_info":[{"family":"inet","local":"172.17.0.1","prefixlen":16,"broadcast":"172.17.255.255","scope":"global","label":"docker0","valid_life_time":4294967295,"preferred_life_time":4294967295}]},{"ifindex":5,"ifname":"wg0","flags":["POINTOPOINT","NOARP","UP","LOWER_UP"],"mtu":1420,"qdisc":"noqueue","operstate":"UNKNOWN","group":"default","txqlen":1000,"link_type":"none","addr_info":[{"family":"inet6","local":"fd00::2","prefixlen":64,"scope":"global","valid_life_time":4294967295,"preferred_life_time":4294967295}]}]
DATI
}

l22() {
    mkdir -p dati/bin dati/home/mario dati/home/anna dati/albero/doc "dati/albero/foto vecchie" dati/albero/.config
    scrivi_passwd dati/passwd
    head -c 20000 /dev/zero >dati/home/mario/dati.bin
    cat >dati/spazio-home.sh <<'DATI'
#!/usr/bin/env bash
# Pensato per sudo: mostra quanto occupa la home di un utente.
# Da leggere, non da eseguire: ha difetti voluti.
BASE=${BASE:-/home}
eval "spazio=\$(du -sk $BASE/$1 | cut -f1)"
echo "$1: $spazio KB"
DATI
    cat >dati/bin/dbclient <<'DATI'
#!/usr/bin/env bash
# Finto client di database. Registra in DBLOG argomenti e ambiente.
attesa=$(head -n 1 "${FINTO_ATTESO_FILE:-$(dirname "$0")/../atteso.txt}" 2>/dev/null)
{ printf 'argomenti:'; printf ' [%s]' "$@"; echo; echo "ambiente:"; env; } >>"${DBLOG:-/dev/null}"
utente= pw= stdin=0
while (($# > 1)); do
    case $1 in
        -u) utente=$2; shift ;;
        -p) pw=$2; shift ;;
        --password-stdin) stdin=1 ;;
    esac
    shift
done
((stdin)) && IFS= read -r pw
[[ -z $pw && -n ${DBPASS:-} ]] && pw=$DBPASS
if [[ $pw != "$attesa" ]]; then echo "dbclient: accesso negato per $utente" >&2; exit 5; fi
echo "risultato di: $1"
DATI
    chmod +x dati/bin/dbclient
    printf '%s\n' 'S3gr3t0 con spazi & $imboli!' >dati/atteso.txt
    touch dati/albero/doc/relazione.PDF dati/albero/doc/note.txt dati/albero/doc/README \
        "dati/albero/foto vecchie/mare 1.jpg" "dati/albero/foto vecchie/mare 2.JPG" \
        dati/albero/archivio.tar.gz dati/albero/.config/.bashrc dati/albero/script.sh dati/albero/altro.sh
    cat >dati/conta-estensioni.sh <<'DATI'
#!/usr/bin/env bash
# Conta i file per estensione, dal più frequente.
declare -A n
while IFS= read -r -d '' f; do
    b=${f##*/}
    if [[ $b == *.* && $b != .* ]]; then e=${b##*.}; e=${e,,}; else e=senza; fi
    n[$e]=$(( ${n[$e]:-0} + 1 ))
done < <(find "${1:-.}" -type f -print0)
for e in "${!n[@]}"; do printf '%s %s\n' "${n[$e]}" "$e"; done | LC_ALL=C sort -k1,1nr -k2,2
DATI
    chmod +x dati/conta-estensioni.sh
}

l23() {
    mkdir -p dati/backup dati/backup-vuoto "dati/altra cartella"
    touch dati/backup/web_20261101-020000.tar.gz dati/backup/web_20261102-020000.tar.gz \
        dati/backup/web2_20261102-020000.tar.gz dati/backup/db_20261102-023000.sql.gz dati/backup/leggimi.txt
}

l24() {
    mkdir -p dati/bin dati/pacchetti
    # Tre pacchetti da rilasciare: il terzo ha un controllo che fallisce.
    local v d
    for v in 1 2 3 4; do
        d=$(mktemp -d)
        echo "versione $v" >"$d/index.html"
        if [[ $v == 3 ]]; then printf '#!/bin/sh\necho "manca la configurazione" >&2\nexit 1\n' >"$d/controllo.sh"; fi
        if [[ $v == 2 ]]; then printf '#!/bin/sh\ntest -f index.html\n' >"$d/controllo.sh"; fi
        [[ -e $d/controllo.sh ]] && chmod +x "$d/controllo.sh"
        tar -czf "dati/pacchetti/sito-$v.tar.gz" -C "$d" .
        rm -rf "$d"
    done
    # Comandi di sistema finti: lavorano sotto la RADICE data con -R, --root o --installroot.
    cat >dati/bin/_finti <<'DATI'
# Funzioni comuni dei comandi finti.
radice() {
    R= ARGS=()
    while (($#)); do
        case $1 in
            -R | --root | --installroot) R=$2; shift ;;
            --installroot=* | --root=*) R=${1#*=} ;;
            *) ARGS+=("$1") ;;
        esac
        shift
    done
    [[ -d $R/etc ]] || { echo "$NOME: radice non valida: '$R'" >&2; exit 2; }
}
registra() { printf '%s' "$NOME" >>"$R/comandi.log"; printf ' [%s]' "$@" >>"$R/comandi.log"; echo >>"$R/comandi.log"; }
DATI
    cat >dati/bin/groupadd <<'DATI'
#!/usr/bin/env bash
NOME=groupadd; source "$(dirname "$0")/_finti"; radice "$@"; registra "${ARGS[@]}"
g=${ARGS[-1]}
grep -q "^$g:" "$R/etc/group" && { echo "groupadd: group '$g' already exists" >&2; exit 9; }
echo "$g:x:$((2000 + $(wc -l <"$R/etc/group"))):" >>"$R/etc/group"
DATI
    cat >dati/bin/useradd <<'DATI'
#!/usr/bin/env bash
NOME=useradd; source "$(dirname "$0")/_finti"; radice "$@"; registra "${ARGS[@]}"
u=${ARGS[-1]} g=
for ((i = 0; i < ${#ARGS[@]}; i++)); do [[ ${ARGS[i]} == -g ]] && g=${ARGS[i + 1]}; done
gid=$(awk -F: -v g="$g" '$1 == g { print $3 }' "$R/etc/group")
[[ -n $gid ]] || { echo "useradd: group '$g' does not exist" >&2; exit 6; }
grep -q "^$u:" "$R/etc/passwd" && { echo "useradd: user '$u' already exists" >&2; exit 9; }
echo "$u:x:$((3000 + $(wc -l <"$R/etc/passwd"))):$gid::/home/$u:/bin/bash" >>"$R/etc/passwd"
mkdir -p "$R/home/$u"
DATI
    cat >dati/bin/usermod <<'DATI'
#!/usr/bin/env bash
NOME=usermod; source "$(dirname "$0")/_finti"; radice "$@"; registra "${ARGS[@]}"
u=${ARGS[-1]} g=
for ((i = 0; i < ${#ARGS[@]}; i++)); do [[ ${ARGS[i]} == -g ]] && g=${ARGS[i + 1]}; done
gid=$(awk -F: -v g="$g" '$1 == g { print $3 }' "$R/etc/group")
[[ -n $gid ]] || { echo "usermod: group '$g' does not exist" >&2; exit 6; }
grep -q "^$u:" "$R/etc/passwd" || { echo "usermod: user '$u' does not exist" >&2; exit 6; }
awk -F: -v OFS=: -v u="$u" -v gid="$gid" '$1 == u { $4 = gid } { print }' "$R/etc/passwd" >"$R/etc/passwd.nuovo" && mv "$R/etc/passwd.nuovo" "$R/etc/passwd"
DATI
    cat >dati/bin/rpm <<'DATI'
#!/usr/bin/env bash
NOME=rpm; source "$(dirname "$0")/_finti"; radice "$@"
p=${ARGS[-1]}
if grep -qx -- "$p" "$R/var/lib/pacchetti" 2>/dev/null; then echo "$p-1.0-1.el9.x86_64"; else echo "package $p is not installed"; exit 1; fi
DATI
    cat >dati/bin/dnf <<'DATI'
#!/usr/bin/env bash
NOME=dnf; source "$(dirname "$0")/_finti"; radice "$@"; registra "${ARGS[@]}"
p=${ARGS[-1]}
[[ $p == inesistente* ]] && { echo "Error: Unable to find a match: $p" >&2; exit 1; }
mkdir -p "$R/var/lib"; echo "$p" >>"$R/var/lib/pacchetti"
echo "Complete!"
DATI
    chmod +x dati/bin/groupadd dati/bin/useradd dati/bin/usermod dati/bin/rpm dati/bin/dnf
    mkdir -p dati/radice/etc dati/radice/var/lib dati/radice/home/mario
    printf 'root:x:0:0:root:/root:/bin/bash\nmario:x:1000:1000::/home/mario:/bin/bash\n' >dati/radice/etc/passwd
    printf 'root:x:0:\nmario:x:1000:\n' >dati/radice/etc/group
    printf 'bash\nvim-minimal\n' >dati/radice/var/lib/pacchetti
    printf 'Benvenuto\n' >dati/radice/etc/motd
    cat >dati/config.txt <<'DATI'
# stato voluto del laboratorio
gruppo sviluppo
gruppo mario
utente luca sviluppo
utente mario sviluppo
pacchetto vim-minimal
pacchetto git
riga etc/motd Benvenuto  in lab
riga etc/ssh/sshd_config.d/50-lab.conf PermitRootLogin no
cartella srv/progetti 2775
DATI
}

l25() {
    # Due schermate per file, come le dà "top -b -n 2": quella che conta è l'ultima.
    cat >dati/top-calma.txt <<'DATI'
top - 09:12:01 up 41 days,  2:15,  3 users,  load average: 0.42, 0.95, 1.80
Tasks: 143 total,   2 running, 141 sleeping,   0 stopped,   0 zombie
%Cpu(s): 96.0 us,  4.0 sy,  0.0 ni,  0.0 id,  0.0 wa,  0.0 hi,  0.0 si,  0.0 st
MiB Mem :   3688.8 total,    209.2 free,   1339.6 used,   2140.0 buff/cache
MiB Swap:   2048.0 total,   2048.0 free,      0.0 used.   2149.1 avail Mem

    PID USER      PR  NI    VIRT    RES    SHR S  %CPU  %MEM     TIME+ COMMAND
   8120 mario     20   0  108624  16560  11092 R  96.0   0.4   0:02.50 gzip
      1 root      20   0  108624  16560  11092 S   0.0   0.4   1:02.50 systemd

top - 09:12:04 up 41 days,  2:15,  3 users,  load average: 0.39, 0.94, 1.79
Tasks: 142 total,   1 running, 141 sleeping,   0 stopped,   0 zombie
%Cpu(s):  0.0 us,  0.0 sy,  0.0 ni,100.0 id,  0.0 wa,  0.0 hi,  0.0 si,  0.0 st
MiB Mem :   3688.8 total,    209.2 free,   1339.6 used,   2140.0 buff/cache
MiB Swap:   2048.0 total,   2048.0 free,      0.0 used.   2149.1 avail Mem

    PID USER      PR  NI    VIRT    RES    SHR S  %CPU  %MEM     TIME+ COMMAND
      1 root      20   0  108624  16560  11092 S   0.0   0.4   1:02.50 systemd
DATI
    cat >dati/top-calcolo.txt <<'DATI'
top - 11:40:10 up 3 min,  1 user,  load average: 10.21, 6.40, 2.75
Tasks: 160 total,  12 running, 148 sleeping,   0 stopped,   0 zombie
%Cpu(s):  2.0 us,  1.0 sy,  0.0 ni, 97.0 id,  0.0 wa,  0.0 hi,  0.0 si,  0.0 st
MiB Mem :   7688.8 total,   4209.2 free,   1339.6 used,   2140.0 buff/cache
MiB Swap:   2048.0 total,   2048.0 free,      0.0 used.   6149.1 avail Mem

    PID USER      PR  NI    VIRT    RES    SHR S  %CPU  %MEM     TIME+ COMMAND
   2201 anna      20   0  908624 116560  11092 R  99.0   1.5   1:12.50 python3

top - 11:40:13 up 3 min,  1 user,  load average: 10.35, 6.49, 2.80
Tasks: 160 total,  12 running, 148 sleeping,   0 stopped,   0 zombie
%Cpu(s): 93.1 us,  5.2 sy,  0.0 ni,  0.4 id,  0.3 wa,  0.5 hi,  0.5 si,  0.0 st
MiB Mem :   7688.8 total,   4209.2 free,   1339.6 used,   2140.0 buff/cache
MiB Swap:   2048.0 total,   2048.0 free,      0.0 used.   6149.1 avail Mem

    PID USER      PR  NI    VIRT    RES    SHR S  %CPU  %MEM     TIME+ COMMAND
   2201 anna      20   0  908624 116560  11092 R  99.0   1.5   1:15.50 python3
DATI
    cat >dati/top-disco.txt <<'DATI'
top - 03:05:10 up 12 days, 17 min,  0 users,  load average: 6.02, 5.80, 4.11
Tasks: 151 total,   1 running, 150 sleeping,   0 stopped,   0 zombie
%Cpu(s):  1.0 us,  1.0 sy,  0.0 ni, 97.0 id,  1.0 wa,  0.0 hi,  0.0 si,  0.0 st
MiB Mem :   3688.8 total,    109.2 free,   1339.6 used,   2240.0 buff/cache
MiB Swap:   2048.0 total,   2048.0 free,      0.0 used.   2149.1 avail Mem

    PID USER      PR  NI    VIRT    RES    SHR S  %CPU  %MEM     TIME+ COMMAND
   9001 root      20   0   12624   6560   1092 D   1.3   0.2   0:12.50 tar

top - 03:05:13 up 12 days, 17 min,  0 users,  load average: 6.18, 5.84, 4.13
Tasks: 151 total,   1 running, 150 sleeping,   0 stopped,   0 zombie
%Cpu(s):  2.1 us,  3.4 sy,  0.0 ni,  6.2 id, 87.3 wa,  0.5 hi,  0.5 si,  0.0 st
MiB Mem :   3688.8 total,    109.2 free,   1339.6 used,   2240.0 buff/cache
MiB Swap:   2048.0 total,   2048.0 free,      0.0 used.   2149.1 avail Mem

    PID USER      PR  NI    VIRT    RES    SHR S  %CPU  %MEM     TIME+ COMMAND
   9001 root      20   0   12624   6560   1092 D   1.3   0.2   0:12.54 tar
DATI
}

l26() {
    cat >dati/free-cache.txt <<'DATI'
               total        used        free      shared  buff/cache   available
Mem:            7688        2105          96          41        5486        5240
Swap:           2047           0        2047
DATI
    cat >dati/free-piena.txt <<'DATI'
               total        used        free      shared  buff/cache   available
Mem:            3688        3301         141          12         245         166
Swap:           2047        1890         157
DATI
    cat >dati/free-vecchio.txt <<'DATI'
             total       used       free     shared    buffers     cached
Mem:          1877       1802         74          0        141       1355
-/+ buffers/cache:        305       1571
Swap:         2047          0       2047
DATI
    cat >dati/lsblk.txt <<'DATI'
NAME="/dev/sda" TYPE="disk" SIZE="100G" FSTYPE="" MOUNTPOINT="" PKNAME=""
NAME="/dev/sda1" TYPE="part" SIZE="1G" FSTYPE="xfs" MOUNTPOINT="/boot" PKNAME="/dev/sda"
NAME="/dev/sda2" TYPE="part" SIZE="99G" FSTYPE="LVM2_member" MOUNTPOINT="" PKNAME="/dev/sda"
NAME="/dev/mapper/rl-root" TYPE="lvm" SIZE="97G" FSTYPE="xfs" MOUNTPOINT="/" PKNAME="/dev/sda2"
NAME="/dev/mapper/rl-swap" TYPE="lvm" SIZE="2G" FSTYPE="swap" MOUNTPOINT="[SWAP]" PKNAME="/dev/sda2"
NAME="/dev/sdb" TYPE="disk" SIZE="500G" FSTYPE="" MOUNTPOINT="" PKNAME=""
NAME="/dev/sdb1" TYPE="part" SIZE="500G" FSTYPE="" MOUNTPOINT="" PKNAME="/dev/sdb"
NAME="/dev/sdc" TYPE="disk" SIZE="200G" FSTYPE="ext4" MOUNTPOINT="" PKNAME=""
NAME="/dev/sdd" TYPE="disk" SIZE="50G" FSTYPE="" MOUNTPOINT="" PKNAME=""
NAME="/dev/zram0" TYPE="disk" SIZE="1.8G" FSTYPE="" MOUNTPOINT="[SWAP]" PKNAME=""
NAME="/dev/sr0" TYPE="rom" SIZE="1024M" FSTYPE="" MOUNTPOINT="" PKNAME=""
DATI
    # Una /var in miniatura: cartelle nascoste, nomi con spazi, un file sparso.
    mkdir -p dati/var/log "dati/var/copie vecchie" dati/var/.cache dati/var/vuota
    head -c 6000000 /dev/zero >dati/var/log/messages
    head -c 2500000 /dev/zero >"dati/var/copie vecchie/sito.tar"
    head -c 11000000 /dev/zero >dati/var/.cache/pacchetti.db
    head -c 900000 /dev/zero >dati/var/nota.txt
    truncate -s 2G dati/var/disco-vm.img
}

l27() {
    mkdir -p dati/bin
    cat >dati/rotte-portatile.txt <<'DATI'
default via 192.168.1.1 dev wlp2s0 proto dhcp src 192.168.1.50 metric 600
default via 10.20.0.1 dev enp0s31f6 proto dhcp src 10.20.0.44 metric 1024
default via 10.20.0.254 dev enp0s31f6 proto static metric 90
10.20.0.0/24 dev enp0s31f6 proto kernel scope link src 10.20.0.44 metric 100
172.17.0.0/16 dev docker0 proto kernel scope link src 172.17.0.1 linkdown
192.168.1.0/24 dev wlp2s0 proto kernel scope link src 192.168.1.50 metric 600
DATI
    cat >dati/rotte-vpn.txt <<'DATI'
default dev tun0 scope link
default via 192.168.1.1 dev wlp2s0 proto dhcp src 192.168.1.50 metric 600
192.168.1.0/24 dev wlp2s0 proto kernel scope link src 192.168.1.50 metric 600
DATI
    cat >dati/rotte-isolata.txt <<'DATI'
192.168.56.0/24 dev enp0s8 proto kernel scope link src 192.168.56.10 metric 101
DATI
    # Finto ping: stesse opzioni, stesso formato e stessi codici di quello di
    # iputils, su poche macchine immaginarie. RETE sceglie il guasto da simulare.
    cat >dati/bin/ping <<'DATI'
#!/usr/bin/env bash
export LC_ALL=C
RETE=${RETE:-sana}
quanti= attesa= scadenza= passo=1 zitto=0 host=
uso() { echo "ping: usage error: Destination address required" >&2; exit 1; }
intero() {
    [[ $1 =~ ^[0-9]+$ && $1 -ge 1 ]] && return
    echo "ping: invalid argument: '$1': out of range: 1 <= value <= 9223372036854775807" >&2
    exit 1
}
while getopts ':c:W:w:i:s:t:I:qn46OD' o; do
    case $o in
        c) intero "$OPTARG"; quanti=$OPTARG ;;
        W) attesa=$OPTARG ;;
        w) intero "$OPTARG"; scadenza=$OPTARG ;;
        i) passo=$OPTARG ;;
        q) zitto=1 ;;
        n | 4 | 6 | O | D | s | t | I) ;;
        *) echo "ping: invalid option -- '$OPTARG'" >&2; exit 2 ;;
    esac
done
shift $((OPTIND - 1))
# Come il ping vero, accetta le opzioni anche dopo il nome.
if (($# > 1)); then
    h=$1
    shift
    set -- "$@" "$h"
    if [[ $1 == -* ]]; then
        opz=()
        [[ -n $quanti ]] && opz+=(-c "$quanti")
        [[ -n $attesa ]] && opz+=(-W "$attesa")
        [[ -n $scadenza ]] && opz+=(-w "$scadenza")
        ((zitto)) && opz+=(-q)
        exec "$0" "${opz[@]}" -i "$passo" "$@"
    fi
fi
host=${1:-}
[[ -n $host ]] || uso

# modo: ok = risponde sempre, muto = silenzio, irraggiungibile = errori,
# a-tratti = una risposta persa ogni tre, disturbato = una su due con errori
ip=$host modo=muto
case $host in
    127.* | localhost) ip=127.0.0.1 modo=ok ;;
    web01) ip=198.51.100.11 modo=ok ;;
    db01) ip=198.51.100.12 modo=a-tratti ;;
    nas) ip=198.51.100.13 modo=muto ;;
    vecchio) ip=198.51.100.14 modo=irraggiungibile ;;
    ufficio) ip=198.51.100.15 modo=disturbato ;;
    192.0.2.1) case $RETE in gateway-giu | gateway-muto) modo=muto ;; *) modo=ok ;; esac ;;
    8.8.8.8 | 1.1.1.1 | 9.9.9.9) case $RETE in sana | gateway-muto | senza-dns | nome-muto) modo=ok ;; esac ;;
    example.com | example.org)
        case $RETE in
            sana | gateway-muto) ip=203.0.113.80 modo=ok ;;
            nome-muto) ip=203.0.113.80 modo=muto ;;
            *) echo "ping: $host: Temporary failure in name resolution" >&2; exit 2 ;;
        esac ;;
    *[a-zA-Z]*) echo "ping: $host: Name or service not known" >&2; exit 2 ;;
esac
if [[ $RETE == senza-rotta && $ip != 127.* ]]; then
    echo "ping: connect: Network is unreachable" >&2
    exit 2
fi

echo "PING $host ($ip) 56(84) bytes of data."
mandati=0 ricevuti=0 errori=0 inizio=$(date +%s%N)
finito() {
    local perse riga tempo
    tempo=$((($(date +%s%N) - inizio) / 1000000))
    perse=$(awk -v m="$mandati" -v r="$ricevuti" 'BEGIN { printf "%g", m ? (m - r) * 100 / m : 0 }')
    riga="$mandati packets transmitted, $ricevuti received,"
    ((errori)) && riga+=" +$errori errors,"
    printf '\n--- %s ping statistics ---\n%s %s%% packet loss, time %dms\n' "$host" "$riga" "$perse" "$tempo"
    if ((ricevuti)); then echo "rtt min/avg/max/mdev = 11.204/12.345/14.020/0.871 ms"; else echo; fi
    if ((ricevuti == 0)) || { [[ -n $scadenza && -n $quanti ]] && ((ricevuti < quanti)); }; then exit 1; fi
    exit 0
}
trap finito INT
while :; do
    ((mandati++))
    esito=no
    case $modo in
        ok) esito=si ;;
        a-tratti) ((mandati % 3 == 2)) || esito=si ;;
        irraggiungibile) esito=errore ;;
        disturbato) if ((mandati % 2)); then esito=si; else esito=errore; fi ;;
    esac
    if [[ $esito == si ]]; then
        ((ricevuti++))
        ((zitto)) || echo "64 bytes from $ip: icmp_seq=$mandati ttl=64 time=12.3 ms"
    elif [[ $esito == errore ]]; then
        ((errori++))
        ((zitto)) || echo "From 198.51.100.1 icmp_seq=$mandati Destination Host Unreachable"
    fi
    if [[ -n $quanti ]] && ((mandati >= quanti)); then break; fi
    if [[ -n $scadenza ]] && (($(date +%s%N) - inizio >= scadenza * 1000000000)); then break; fi
    sleep "$passo"
done
# Per l'ultimo pacchetto senza risposta il ping vero aspetta -W secondi, o dieci.
if [[ $esito == no ]]; then
    if [[ -n $scadenza ]]; then
        resto=$((scadenza - ($(date +%s%N) - inizio) / 1000000000))
        ((resto > 0)) && sleep "$resto"
    else
        sleep "${attesa:-10}"
    fi
fi
finito
DATI
    # Finto ip: solo "ip route" e "ip route get", sulla rete simulata da RETE.
    cat >dati/bin/ip <<'DATI'
#!/usr/bin/env bash
RETE=${RETE:-sana}
json=0
while [[ ${1:-} == -* ]]; do
    case $1 in -j | -json) json=1 ;; esac
    shift
done
case ${1:-} in
    r | ro | rou | rout | route) shift ;;
    *) echo "Questo ip finto conosce solo 'ip route'" >&2; exit 1 ;;
esac
case ${1:-show} in
    g | get)
        if [[ $RETE == senza-rotta ]]; then echo "RTNETLINK answers: Network is unreachable" >&2; exit 2; fi
        if ((json)); then
            echo "[{\"dst\":\"$2\",\"gateway\":\"192.0.2.1\",\"dev\":\"enp0s3\",\"prefsrc\":\"192.0.2.50\",\"flags\":[],\"uid\":1000,\"cache\":[]}]"
        else
            printf '%s via 192.0.2.1 dev enp0s3 src 192.0.2.50 uid 1000 \n    cache \n' "$2"
        fi
        exit 0 ;;
    s | sh | show | l | ls | list) ;;
    *) echo "Command \"$1\" is unknown, try \"ip route help\"." >&2; exit 255 ;;
esac
d='default via 192.0.2.1 dev enp0s3 proto dhcp src 192.0.2.50 metric 100 '
l='192.0.2.0/24 dev enp0s3 proto kernel scope link src 192.0.2.50 metric 100 '
jd='{"dst":"default","gateway":"192.0.2.1","dev":"enp0s3","protocol":"dhcp","prefsrc":"192.0.2.50","metric":100,"flags":[]}'
jl='{"dst":"192.0.2.0/24","dev":"enp0s3","protocol":"kernel","scope":"link","prefsrc":"192.0.2.50","metric":100,"flags":[]}'
solo=0
[[ " $* " == *" default "* ]] && solo=1
[[ $RETE == senza-rotta ]] && d= jd=
((solo)) && l= jl=
if ((json)); then
    [[ -n $jd && -n $jl ]] && jd+=,
    echo "[$jd$jl]"
else
    [[ -n $d ]] && echo "$d"
    [[ -n $l ]] && echo "$l"
fi
exit 0
DATI
    # Finto getent: per gli host risponde secondo RETE, per il resto usa quello vero.
    cat >dati/bin/getent <<'DATI'
#!/usr/bin/env bash
case ${1:-} in
    hosts | ahosts | ahostsv4)
        case ${2:-}:${RETE:-sana} in
            example.com:sana | example.com:gateway-muto | example.com:nome-muto | \
                example.org:sana | example.org:gateway-muto | example.org:nome-muto)
                echo "203.0.113.80    $2" ;;
            *) exit 2 ;;
        esac ;;
    *) exec /usr/bin/getent "$@" ;;
esac
DATI
    chmod +x dati/bin/*
}

# Allenamenti: le aree a1-a8 non hanno dati propri, salvo qualche file d'esempio.
lkata() {
    printf 'Gli esercizi di questa area sono in studio/lezioni/scripting/allenamenti.md.\n' >dati/LEGGIMI
}
la1() { lkata; }
la2() { lkata; }
la3() { lkata; }
la4() { lkata; scrivi_passwd dati/passwd; }
la5() { lkata; }
la6() { lkata; }
la7() { lkata; }
la8() { lkata; }

prepara() {
    local n=$1 cartella=$PALESTRA/l$1
    # Gli allenamenti (a1-a8) stanno in palestra/aN, le lezioni in palestra/lNN.
    [[ $n == a* ]] && cartella=$PALESTRA/$n
    if ! declare -F "l$n" >/dev/null; then
        echo "Lezione sconosciuta: $n (valide: ${LEZIONI[*]})" >&2
        return 2
    fi
    mkdir -p "$cartella"
    if [[ -d $cartella/dati ]]; then
        chmod -R u+rwx "$cartella/dati"
        rm -rf "$cartella/dati"
    fi
    mkdir "$cartella/dati"
    (cd "$cartella" && "l$n")
    echo "Pronta: $cartella"
}

case ${1:-} in
    "" | -h | --help)
        echo "Uso: $0 NN|tutte   (lezioni: ${LEZIONI[*]})" >&2
        [[ -n ${1:-} ]]
        ;;
    tutte)
        for n in "${LEZIONI[@]}"; do prepara "$n"; done
        ;;
    *)
        prepara "$1"
        ;;
esac
