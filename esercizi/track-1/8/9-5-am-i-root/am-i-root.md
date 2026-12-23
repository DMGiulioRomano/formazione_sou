# am-i-root.sh

ABS Guide, [Example 9-5](https://tldp.org/LDP/abs/html/internalvariables.html): sono root o no?

## L'idea

Per il kernel un utente è un numero, l'**UID** (*User IDentifier*). I privilegi di amministratore non dipendono dal nome `root`, ma dall'UID **0**: ogni volta che un processo chiede di fare qualcosa di riservato, il kernel controlla se il suo UID è 0. Il nome è solo un'etichetta che `/etc/passwd` associa al numero, per comodità delle persone.

Per questo il primo metodo, che confronta il numero, è quello giusto. Non perché l'UID sia univoco: in `/etc/passwd` due nomi possono avere lo stesso UID, e alcuni sistemi hanno un secondo account `toor` con UID 0. Conta che è **il numero che il kernel controlla**: un account `toor` con UID 0 è root a tutti gli effetti, e il confronto sul nome lo direbbe «utente normale».

## Riga per riga

```bash
ROOT_UID=0
```

Una costante con un nome parlante, invece di uno `0` nudo dentro l'`if`.

```bash
if [ "$UID" -eq "$ROOT_UID" ]
```

- `$UID` è una variabile che **bash** imposta da sola all'avvio, chiedendo al kernel l'UID reale del processo (la chiamata di sistema `getuid()`). È in sola lettura: `UID=0` dà errore. Non è una variabile d'ambiente: `sh` (dash) non la definisce.
- `[` è un comando, sinonimo di `test`: per questo vuole gli spazi attorno e la `]` finale come ultimo argomento.
- `-eq` (*equal*) confronta **numeri**. Per le stringhe si usa `=`, come nel secondo metodo.
- Le virgolette proteggono il caso di una variabile vuota: senza, `[ -eq 0 ]` dà errore di sintassi invece di un falso.

```bash
exit 0
```

Lo script finisce qui con successo. Tutto quello che segue non viene mai eseguito: l'autore lo tiene come esempio.

## Il secondo metodo (mai eseguito)

```bash
username=`id -nu`
if [ "$username" = "$ROOTUSER_NAME" ]
```

- Gli apici inversi `` `…` `` sono la **sostituzione di comando**: la shell esegue `id -nu` e mette il suo output al posto dell'espressione. La forma moderna è `$(id -nu)`, che si annida senza dover fare l'escape degli apici inversi interni.
- `id` stampa le identità del processo. `-u` (*user*) l'UID, `-n` (*name*) il nome invece del numero. Va con `-u`, `-g` o `-G`: da solo `id -n` dà errore.
- `whoami` (*who am I*) fa la stessa cosa.
- `=` confronta **stringhe**: è giusto per un nome, ma è il nome sbagliato da controllare, per quanto detto nell'idea.

## UID ed EUID

Bash ha anche `$EUID`, l'UID **effettivo**. Di solito coincidono; si separano quando un programma ha il bit *setuid* (come `passwd`), che lo fa girare con i diritti del proprietario del file. Il kernel decide i permessi sull'**effettivo**, quindi per uno script che deve controllare se ha i diritti di root la forma più corretta è `[ "$EUID" -eq 0 ]`. In pratica con `sudo` diventano 0 tutti e due, e Linux ignora il bit setuid sugli script, quindi qui il risultato non cambia. Anche `id -u` stampa l'effettivo.

## Output atteso

```
$ bash am-i-root.sh
You are just an ordinary user (but mom loves you just the same).

$ sudo bash am-i-root.sh
You are root.
```
