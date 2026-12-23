# Track 1, step 6: scadenza delle password, utenti, chiavi ssh

Assegnato da: … il AAAA-MM-GG. Consegna: AAAA-MM-GG.

## Consegna

Scegliere una delle VM installate nello step 5 ed eseguire i seguenti step

Impostare le scadenze delle password e degli account utilizzando il file /etc/login.defs prima di aggiungere qualsiasi account utente.
Utilizzare i seguenti requisiti per le password: Le password devono scadere dopo 90 giorni, con un periodo di preavviso di cinque giorni
Utilizzate la riga di comando per creare cinque account utente da utilizzare nelle attività successive. Con questi account si sperimenteranno i permessi e la proprietà. Assegnate a ogni utente un nome unico, ma impostateli tutti con la stessa password (per una maggiore sicurezza).
Creare coppia di chiavi RSA tramite ssh-keygen
Riuscire ad autenticasi tramite chiavi ssh sul server

## Stato

| # | Punto | Stato |
|---|---|---|
| 1 | Scelta della VM | ✅ `rock_clone`, il server con Apache |
| 2 | Scadenze in `/etc/login.defs` (90 giorni, preavviso 5) | ✅ `PASS_MAX_DAYS 90`, `PASS_WARN_AGE 5` |
| 3 | Cinque utenti da riga di comando, stessa password | ✅ `user1`-`user5`, hash SHA-512, 90/5 in `shadow`, login via ssh |
| 4 | Coppia di chiavi RSA con `ssh-keygen` | ✅ RSA 4096 sul Mac, `~/.ssh/id_rsa`, senza passphrase |
| 5 | Accesso al server con le chiavi | ✅ `user1`-`user5` entrano dal Mac senza password |

## Implementazione

VM: `rock_clone` (Rocky Linux 9), `ssh -p 2225 remoto@127.0.0.1`. È il server dello step 5, quello con Apache.

### Scadenze in `/etc/login.defs`

Modificato con `sudo vi /etc/login.defs`, prima di creare qualsiasi utente:

```
131:PASS_MAX_DAYS       90
132:PASS_MIN_DAYS       0
133:PASS_WARN_AGE       5
```

- `PASS_MAX_DAYS` da `99999` (circa 273 anni, cioè mai) a `90`: giorni di validità della password dall'ultimo cambio.
- `PASS_WARN_AGE` da `7` a `5`: giorni di preavviso prima della scadenza.
- `PASS_MIN_DAYS` lasciato a `0`: la consegna non lo chiede.

`login.defs` lo legge `useradd` alla creazione e copia i valori nella riga dell'utente in `/etc/shadow`. Gli utenti già esistenti (`remoto`) non cambiano: per questo va fatto prima.

### Cinque utenti con la stessa password

Senza `passwd` interattivo: `useradd -p` vuole l'hash, non la password in chiaro, quindi l'hash si genera prima con `openssl passwd -6` (SHA-512, lo stesso `$6$` di `remoto`).

```
for i in {1..5}; do ash=$(openssl passwd -6 1234); useradd -p "$ash" user${i}; done
```

(lanciato con i privilegi di root). L'hash è calcolato dentro il ciclo: un sale diverso per ogni utente.

Verifica in `/etc/shadow`:

```
user1:$6$kN2sQe4v…:20802:0:90:5:::
```

Campo 3 `20802` = 2026-12-15 (ultimo cambio), 4 `0`, 5 `90`, 6 `5`: le regole di `login.defs` sono arrivate. Campi 7 e 8 (inattività e scadenza dell'account) vuoti.

Prova: `ssh -p 2225 user1@127.0.0.1` dal Mac, entrato con la password.

Scadenza dell'account (campo 8, `usermod -e`) e inattività (campo 7, `-f`) lasciate vuote, per scelta: la scadenza dell'account è una data assoluta che non si ripete e chiude l'account finché root non la sposta, adatta a un contratto a termine. Quella che si ripete ogni 90 giorni è la password, già impostata.

### Coppia di chiavi RSA

Generata sul Mac, il client: la privata resta lì, la pubblica va sul server.

```
ssh-keygen -t rsa -b 4096
```

- `~/.ssh/id_rsa` (privata, `600`) e `~/.ssh/id_rsa.pub` (pubblica, `644`); il nome di default era libero, sul Mac c'era solo `id_ed25519`.
- Fingerprint `SHA256:eWKhAQQbxnCUN7fE/VhA4aUUBp/pdXJ63pJ9pOsyQF0`, 4096 bit.
- Senza passphrase: chi copia `id_rsa` può usarla.

### Accesso con la chiave

La pubblica nell'`authorized_keys` di ogni utente, dal Mac (una password per utente, l'ultima volta):

```
ssh-copy-id -i ~/.ssh/id_rsa.pub -p 2225 user1@127.0.0.1
for i in {2..5}; do ssh-copy-id -i ~/.ssh/id_rsa.pub -p 2225 user${i}@127.0.0.1; done
```

`-i` sceglie la chiave: sul Mac ci sono anche `id_ed25519` e un default avrebbe potuto copiare quella. Basta una coppia: identifica me, e la stessa pubblica sta nell'`authorized_keys` di tutti e cinque.

Prova: `ssh -p 2225 user1@127.0.0.1` entra senza chiedere la password. Per gli altri:

```
$ for i in {2..5}; do ssh -p 2225 user${i}@127.0.0.1 whoami; done
user2
user3
user4
user5
```

Approfondimento: [[ssh|Come funziona SSH]].

Approfondimento: [[password-shadow|Password e scadenze]].

## Resoconto

Ho scelto la Rocky, perché è il server dello step 5, quello con Apache, e l'ultimo punto chiede di autenticarsi con le chiavi sul server.

Le scadenze le ho impostate in `/etc/login.defs` prima di creare gli utenti: `PASS_MAX_DAYS` da `99999`, che in pratica vuol dire mai, a `90`, e `PASS_WARN_AGE` da `7` a `5`. All'inizio avevo letto `PASS_MIN_DAYS` e `PASS_MAX_DAYS` come un intervallo da cui scegliere quando si crea l'utente, ma sono due regole diverse: la durata massima della password e il tempo minimo fra due cambi. Per il preavviso avevo pensato a `PASS_ALWAYS_WARN`, che però nel file è segnato come non supportato. L'ordine conta perché `login.defs` lo legge `useradd` nel momento in cui crea l'utente, e copia i valori nella sua riga di `/etc/shadow`: l'utente `remoto`, che esisteva già, è rimasto senza scadenza.

Volevo creare i cinque utenti con un ciclo, senza digitare la password cinque volte con `passwd`. `useradd -p` però vuole la password già trasformata in hash, nella forma `$id$sale$hash` che ho visto nella riga di `remoto`: con la password in chiaro nel file il login non riesce mai, perché il sistema confronta l'hash di quello che digito con la stringa salvata. Ho cercato un programma con `man -k password` e ho trovato `openssl passwd`. Ho usato `-6`, cioè SHA-512, lo stesso algoritmo degli altri utenti della Rocky (`ENCRYPT_METHOD SHA512` in `login.defs`). L'hash lo calcolo dentro il ciclo, così ogni utente ha un sale diverso anche se la password è la stessa.

Ho verificato in `/etc/shadow` e non in `/etc/passwd`, che ha solo una `x` al posto della password. Per tutti e cinque il campo 5 vale `90`, il 6 vale `5` e il 3, la data dell'ultimo cambio contata in giorni dal 1970, è il giorno della creazione. Poi sono entrato via ssh dal Mac come `user1` con la password. Ho controllato anche così perché `su` lanciato da root non chiede la password e quindi non dimostra che funzioni.

La consegna parla anche di scadenza degli account. Ho lasciato vuoti i campi dell'inattività e della scadenza dell'account: la scadenza dell'account è una data fissa, che non si ripete e chiude l'account finché root non la sposta, e serve per esempio per un contratto a termine. Quella che si ripete ogni 90 giorni è la scadenza della password, che è già impostata.

La coppia di chiavi RSA da 4096 bit l'ho generata sul Mac con `ssh-keygen -t rsa -b 4096`, senza passphrase: la privata resta sul Mac, la pubblica va sul server. Sul Mac avevo già una chiave ed25519, quindi con `ssh-copy-id` ho indicato con `-i` quale pubblica copiare nell'`authorized_keys` dell'utente. Basta una sola coppia per tutti gli utenti, perché la chiave identifica me e non l'account del server. L'ho copiata su tutti e cinque, inserendo per ognuno la password un'ultima volta, e ho verificato con un ciclo di `ssh … whoami` che entrano tutti senza password.
