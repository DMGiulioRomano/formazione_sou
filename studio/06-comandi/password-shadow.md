---
tags:
  - comandi
  - nota
aliases:
  - Password e scadenze
---
# Password e scadenze: `login.defs`, `shadow`, `useradd -p`

Dove vivono le password degli utenti locali e le loro scadenze, e come si crea un utente con una password senza `passwd` interattivo. Nata dal [[../../esercizi/track-1/6/README|track 1, step 6]].

## `/etc/login.defs`: i default, letti alla creazione

- **Nome:** *login definitions*, le definizioni di default per gli strumenti degli account (`useradd`, `passwd`, `login`).
- **Cosa fa:** `useradd` legge `PASS_MAX_DAYS`, `PASS_MIN_DAYS`, `PASS_WARN_AGE` e li **copia** nella riga del nuovo utente in `/etc/shadow`.
- **Conseguenza:** cambiarlo non tocca gli utenti già esistenti. Le regole vanno messe prima di creare gli utenti; per quelli vecchi si cambia `shadow` (con `chage`).

| Variabile | Significato |
|---|---|
| `PASS_MAX_DAYS` | giorni di validità dall'ultimo cambio; `99999` (circa 273 anni) vuol dire mai |
| `PASS_MIN_DAYS` | giorni minimi fra due cambi; `0` permette di rimettere subito la vecchia |
| `PASS_WARN_AGE` | giorni di preavviso prima della scadenza |

Non sono un intervallo da cui si sceglie: ognuno è un valore unico. Le voci marcate «not supported» nei commenti (`PASS_MIN_LEN`, `PASS_ALWAYS_WARN`, …) vengono ignorate.

## `/etc/shadow`: nove campi

Esempio: `user1:$6$kN2s…:20802:0:90:5:::`

| # | Campo | Esempio |
|---|---|---|
| 1 | nome | `user1` |
| 2 | hash della password | `$6$sale$hash`; `!!` = bloccata (appena creato da `useradd`) |
| 3 | ultimo cambio, in giorni dal 1970-01-01 | `20802` = 2026-12-15 |
| 4 | minimo | `0` |
| 5 | massimo | `90` |
| 6 | preavviso | `5` |
| 7 | inattività dopo la scadenza | vuoto |
| 8 | scadenza dell'account (data assoluta) | vuoto |
| 9 | riservato | |

`/etc/passwd` ha una `x` al posto della password: è leggibile da tutti, quindi l'hash sta in `shadow`, leggibile solo da root.

## L'hash: `$id$sale$hash`

- **Hash, non cifratura:** il man dice *encrypted* per ragioni storiche, ma è un'impronta a senso unico. Al login si calcola l'hash di ciò che si digita, con l'algoritmo e il sale presi dal prefisso, e si confronta.
- **id:** `5` SHA-256, `6` SHA-512, `y` yescrypt. Rocky 9 usa `ENCRYPT_METHOD SHA512` in `login.defs`.
- **Sale:** stringa casuale per ogni password; la stessa password dà hash diversi.

## `useradd -p` vuole l'hash

`useradd -p` scrive in `shadow` la stringa così com'è. Con `-p 1234` finisce `1234` in chiaro, il confronto fallisce sempre e non si entra. L'hash si genera con `openssl passwd -6` (il man è `openssl-passwd`, ma `passwd` è un sottocomando di `openssl`).

## `su` da root non prova la password

`su utente` da un utente normale controlla la password come il login. Da root (`sudo su - utente`) no: `pam_rootok` in `/etc/pam.d/su` lo fa passare. Per provare una password si entra da utente normale, per esempio via ssh.

---

↑ [[mappa-comandi|Comandi]]
