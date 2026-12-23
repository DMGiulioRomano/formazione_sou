---
tags:
  - lezione
aliases:
  - Lezione — awk
---
# Lezione — awk

Preparazione all'[esercizio AWK della track extra](../../esercizi/track-extra/bash/6/README.md): un programma che legge un CSV e stampa il terzo campo delle righe che contengono `banana`. Qui si impara `awk` sui suoi pezzi, l'esercizio lo scrivo da solo alla fine.

## Come si lavora

Modalità lezione: una domanda per passo, poi la spiegazione, poi il comando da lanciare sulla VM (`lab-rocky`, utente `remoto`). I comandi li lancio io e incollo l'output.

File di prova: [`frutta.csv`](../../esercizi/track-extra/bash/6/frutta.csv), nel repo. Sulla VM si lavora in `~/formazione_sou/esercizi/track-extra/bash/6/`:

```text
apple,banana,strawberry
pear,peach,lemon
banana,kiwi,orange
```

## La mappa

| # | Passo | Stato |
|---|---|---|
| 1 | Cos'è `awk`: il nome e il ciclo sulle righe | ✅ |
| 2 | Record e campi: `$0`, `$1`, `NF` | ✅ |
| 3 | Il separatore: `-F` e il CSV | ⏳ |
| 4 | Il programma: `condizione { azione }` | ✅ |
| 5 | Le regex come condizione: `/…/` e `~` | ✅ |
| 6 | `BEGIN`, `END` e `NR` | ✅ |
| 7 | Il programma in un file: `awk -f` e lo shebang | ✅ |
| 8 | L'esercizio, scritto da me | ✅ |

## Passi

### Passo 1 — Cos'è `awk`

> **D1.** Cosa stampa `awk '{ print }' frutta.csv`, e perché?
> **R.** Tutto il file: `print` senza argomenti stampa la riga intera (`$0`). Completamento: stampa *tutte* le righe perché `awk` esegue il programma una volta per ogni riga letta. ✅

- **Il nome:** le iniziali degli autori, Alfred **A**ho, Peter **W**einberger e Brian **K**ernighan, Bell Labs, 1977.
- **Il concetto:** un linguaggio per scorrere il testo e agire sulle righe che interessano (*pattern scanning and processing*). Il ciclo sulle righe è implicito: si scrive solo cosa fare a ogni riga.
- **Le virgolette singole:** il programma è un argomento per `awk`; senza apici la shell espanderebbe `$1` prima di passarlo.

```sh
awk '{ print }' frutta.csv
awk '{ print; print "---" }' frutta.csv
```

> **D2.** Dove compaiono i `---` del secondo comando?
> **R.** Dopo ogni riga, su una riga a sé: il programma gira per ogni riga, e ogni `print` chiude con un a capo (`ORS`). Prima risposta «alla fine di tutto il file» ❌, poi «alla fine della riga» ◐, poi «alla riga sotto» ✅

Output confermato: ogni riga seguita da `---`.

### Passo 2 — Record e campi

> **D3.** Cosa stampa `awk '{ print $1 }' frutta.csv`?
> **R.** Tutta la riga: il separatore predefinito (`FS = " "`) sono spazi e tabulazioni, e in `frutta.csv` non ce ne sono, quindi ogni riga è un campo solo. Per dividere sulle virgole serve `-F ','`. Prima risposta «la prima colonna» ❌, poi giusta dopo l'indizio sul separatore delle colonne di `ps` e `ls -l`. ✅

- **Record:** l'unità letta a ogni giro, di default una riga (separatore `RS`, *Record Separator*, `"\n"`). Tutto il record è `$0`.
- **Campo** (*field*): un pezzo del record; `$1`, `$2`, … `$NF`. `$` in awk è un operatore: «il campo numero…».
- **`NF`** (*Number of Fields*): quanti campi ha il record corrente.
- **`FS`** (*Field Separator*): di default `" "`, che vale «una o più fra spazi e tabulazioni, ignorando quelle a inizio e fine riga».

```sh
awk '{ print NF, $1 }' frutta.csv
```

Output confermato: `1` e la riga intera, per tutte e tre le righe. Lo spazio fra `1` e la riga lo mette la virgola di `print`: separa gli argomenti di `print` con `OFS` (*Output Field Separator*, di default `" "`). `print NF $1`, senza virgola, li attaccherebbe (concatenazione).

### Passo 3 — Il separatore: `-F` e il CSV

> **D4.** Cosa stampa `awk -F ',' '{ print NF, $3 }' frutta.csv`, riga per riga?
> **R.** `3 strawberry`, `3 lemon`, `3 orange`. Prima risposta generica, «il numero totale di campi e il terzo campo» ◐: `NF` non è un totale, è il numero di campi del record corrente, ricalcolato a ogni riga. Poi i valori concreti ✅

- **`-F`** (*Field separator*): opzione della riga di comando, non del programma; assegna `FS` prima del primo record. Equivale a `-v FS=','` (`-v`, *variable*).
- Con `FS` di un solo carattere ogni occorrenza chiude un campo: `a,,b` ha 3 campi, il secondo vuoto. Con `FS` di più caratteri, è una regex: `-F '[,;]'`.

```sh
awk -F ',' '{ print NF, $3 }' frutta.csv
```

### Passo 4 — Il programma: `condizione { azione }`

> **D5.** Cosa stampa `awk -F ',' '$1 == "banana"' frutta.csv`?
> **R.** Solo il terzo record, `banana,kiwi,orange`: è l'unico in cui la condizione è vera, e senza azione awk esegue quella predefinita, `print` (cioè `print $0`). Prima chiesto a cosa servono le graffe, poi «fa un test di confronto» ◐; ridotta la domanda al primo e al terzo record (`0` e `1`), arrivato alla risposta ✅

- **Graffe:** delimitano l'**azione** (*action*), il blocco di istruzioni eseguito sul record.
- **Condizione** (*pattern*): l'espressione davanti all'azione; l'azione gira solo sui record dove è vera (diversa da `0` e dalla stringa vuota).
- **Regola** (*rule*): la coppia `condizione { azione }`. Un programma awk è una sequenza di regole, provate in ordine su ogni record.
- Le due metà sono facoltative, non entrambe: senza condizione l'azione gira su ogni record; senza azione vale `{ print }`.
- In awk vero e falso sono numeri: un confronto vale `1` o `0`.

```sh
awk -F ',' '$1 == "banana"' frutta.csv
awk -F ',' '$1 == "pear" { print "trovata:", $2 }' frutta.csv
```

> **D6.** Cosa stampa la regola `$1 == "pear" { print "trovata:", $2 }`?
> **R.** `trovata: peach`, solo per il secondo record, l'unico con la condizione vera; lo spazio dopo i due punti è l'`OFS` messo dalla virgola. ✅

Output confermato.

### Passo 5 — Le regex come condizione

> **D7.** Cosa stampa `awk '/an/' frutta.csv`?
> **R.** Il primo e il terzo record: basta un'occorrenza di `an` in un punto qualsiasi del record (`banana`, e nel terzo anche `orange`). Prima chiesto se fra le barre va la regex: sì, una **costante regex**; «pattern regex» è ambiguo, perché in awk *pattern* è la condizione. Lessico: «ricorrenza» → **occorrenza**. ✅

- **Costante regex** (*regexp constant*): `/…/`, una regex scritta nel programma. Da sola, come condizione, vale `$0 ~ /…/`.
- **`~`** (tilde): operatore di corrispondenza (*match*), vero se la stringa a sinistra contiene un'occorrenza della regex a destra; `!~` è la negazione. Serve per cercare in un campo: `$2 ~ /an/`.
- La regex non è ancorata: cerca in qualsiasi punto. Per l'inizio e la fine servono `^` e `$`.

```sh
awk '/an/' frutta.csv
awk -F ',' '$2 ~ /an/' frutta.csv
```

> **D8.** Cosa stampa `awk -F ',' '$2 ~ /an/' frutta.csv`?
> **R.** Solo `apple,banana,strawberry`: nel terzo record `an` è nel terzo campo (`orange`), non nel secondo (`kiwi`). Lessico: a cercare è l'operatore `~`, non la regex; awk **stampa**, non «restituisce». ✅ Output confermato.

### Passo 6 — `BEGIN`, `END` e `NR`

> **D9.** Come stampare qualcosa una volta sola, prima di tutti i record o alla fine?
> **R.** Con una condizione speciale, vera una volta sola prima del primo record (`BEGIN`) o dopo l'ultimo (`END`). Prima risposta «scrivere fuori dalle graffe» ◐: fuori dalle graffe c'è solo la condizione, le azioni stanno sempre dentro. Lessico: «riga» → **record**; «azione iterata» → **azione eseguita per ogni record**. Con l'indizio della condizione speciale ✅

- **`BEGIN` / `END`:** condizioni speciali (*special patterns*); l'azione di `BEGIN` gira prima di leggere l'input, quella di `END` dopo l'ultimo record. Vogliono sempre l'azione.
- **`NR`** (*Number of Records*): quanti record sono stati letti finora, contando tutti i file; `FNR` (*File NR*) riparte da 1 a ogni file. In `END`, `NR` è il totale.
- `BEGIN { FS = "," }` equivale a `-F ','`, scritto dentro il programma.

```sh
awk 'BEGIN { print "--- frutta ---" } { print NR, $0 } END { print "record:", NR }' frutta.csv
```

Output previsto e confermato: l'intestazione, i tre record numerati, `record: 3`.

### Passo 7 — Il programma in un file

> **D10.** Cosa scrivere nella prima riga di un programma awk in un file, per lanciarlo con `./prova.awk frutta.csv`?
> **R.** `#!/usr/bin/awk -f`. Il kernel lancia `interprete percorso-script argomenti`, cioè `/usr/bin/awk -f ./prova.awk frutta.csv`; senza `-f` awk prenderebbe la stringa `./prova.awk` come testo del programma (per awk il primo argomento è il programma, per bash è un file). Prima risposta «lo shebang di bash» ❌, poi `#!/usr/bin/awk` ◐, poi risposta chiesta ❌

- **Shebang:** da *sharp* (`#`) e *bang* (`!`); il kernel (`execve`) legge `#!` e lancia l'interprete indicato, con il percorso dello script come argomento.
- **`-f`** (*file*): legge il programma da un file invece che dal primo argomento.
- In awk `#` apre un commento: la riga dello shebang serve al kernel, awk la ignora.

```sh
chmod +x prova.awk
./prova.awk frutta.csv
awk prova.awk frutta.csv
```

Primo tentativo incollato con due spazi davanti a ogni riga: il here-doc non si chiudeva (`  EOF` non è il delimitatore, che deve stare da solo a inizio riga) e lo shebang non sarebbe stato nei primi due byte. Controllo con `head -c 2 prova.awk`.

Output: `./prova.awk` stampa come nel passo 6; `awk prova.awk frutta.csv` dà `awk: cmd. line:1: prova.awk … syntax error`: senza `-f` il nome del file è preso come testo del programma (`cmd. line`, *command line*).

### Passo 8 — L'esercizio

Si lavora in [esercizi/track-extra/bash/6](../../esercizi/track-extra/bash/6/README.md), con le regole degli esercizi dei tutor.

Errori nel programma, e cosa me li ha fatti capire:

- Barre rovesciate al posto delle barre della costante regex (`\…\`).
- Apici singoli nel file: `invalid char ''' in expression`. Gli apici servono alla shell, che li toglie; in un file letto con `-f` la shell non c'è e awk non li conosce (indizio: chi toglie gli apici nel passo 1). Passato poi `prova.awk` come input invece di `frutta.csv`.
- `-F ,` scritto dentro il file: nessun errore e nessun output, perché awk lo legge come codice (`-F` meno unario di una variabile vuota, la virgola come [[manipolare-testo#3.6 awk: la condizione di intervallo|condizione di intervallo]] che non comincia mai). `-F` è un'opzione della riga di comando, non del linguaggio; da dentro il programma serve `BEGIN { FS = "," }`. Risposta chiesta. Nello shebang non si può: Linux passa all'interprete un solo argomento. Lessico: «flag» → **opzione con argomento**.

- Condizione e azione passate come due argomenti nel `.sh`: awk prendeva `{print $NF}` come file di input.
- `$NF` al posto di `$3`: coincidono solo se il record ha tre campi.

Esercizio concluso il 2026-12-21: condizione `(^|,)banana(,|$)` provata con la trappola `bananas`, Implementazione e Resoconto nel README.

## Sintesi

- awk legge l'input un **record** alla volta (`RS`, di default la riga) e lo spezza in **campi** secondo `FS` (di default spazi e tabulazioni; `-F` o `BEGIN { FS = … }` per cambiarlo).
- Un programma è una sequenza di **regole** `condizione { azione }`; senza condizione l'azione vale per ogni record, senza azione vale `print`.
- Una costante regex `/…/` è una condizione su `$0`; per un campo si usa `~`. La regex non è ancorata.
- `BEGIN` ed `END` girano una volta, prima e dopo i record; `NR` conta i record, `NF` i campi del record corrente.
- In un file: shebang `#!/usr/bin/awk -f`. Apici e opzioni sono della riga di comando, non del programma.
