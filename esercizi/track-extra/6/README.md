# Esercizio AWK track extra

## Consegna

AWK: Scrivere un programma AWK che prende in input un file .csv e stampa il terzo campo solo se viene matchata la stringa "banana".

File di input di esempio:

```text
apple,banana,strawberry
pear,peach,lemon
banana,kiwi,orange
```

Output desiderato:

```text
strawberry
orange
```

Prima dell'esercizio: [[lezione-awk|Lezione — awk]].

## Implementazione

VM: `lab-rocky` (Rocky Linux 9), utente `remoto`, `ssh -p 2222 remoto@127.0.0.1`. awk è GNU Awk 5.1.0.

Due versioni dello stesso programma:

- [script_es6.awk](./script_es6.awk): il programma awk in un file, eseguibile da solo.

  ```awk
  #!/usr/bin/awk -f
  BEGIN { FS = "," }
  /(^|,)banana(,|$)/ {print $3}
  ```

- [script_es6.sh](./script_es6.sh): lo stesso programma sulla riga di comando di awk, dentro uno script bash che prende il file come primo argomento.

  ```bash
  #!/usr/bin/env bash
  awk -F, '/(^|,)banana(,|$)/ {print $3}' "$1"
  ```

[frutta.csv](./frutta.csv) è il file di esempio della consegna. [prova.awk](./prova.awk) è la prova di `BEGIN`, `END` e `NR` fatta durante la lezione, non fa parte della soluzione.

### Come si usa

```text
./script_es6.awk FILE.csv
./script_es6.sh FILE.csv
```

### Come funziona

- **Il separatore:** il CSV divide i campi con la virgola, mentre awk di default li divide su spazi e tabulazioni. Nel file lo imposto con `BEGIN { FS = "," }`, che gira prima di leggere il primo record; nello script bash con l'opzione `-F,`.
- **La regola:** `condizione { azione }`. La condizione è una costante regex, che awk confronta con il record intero (`$0`); l'azione stampa il terzo campo.
- **La regex:** `(^|,)banana(,|$)` vuol dire `banana` preceduta dall'inizio del record o da una virgola, e seguita da una virgola o dalla fine del record. Cioè `banana` come campo intero, in qualunque colonna: `bananas` non passa.
- **Lo shebang:** `#!/usr/bin/awk -f`. Il kernel lancia `/usr/bin/awk -f ./script_es6.awk FILE.csv`, e `-f` dice ad awk che il programma sta in quel file.

### Prove

| Input | `script_es6.awk` | `script_es6.sh` | Codice |
|---|---|---|---|
| `frutta.csv` | `strawberry`, `orange` | `strawberry`, `orange` | 0 |
| `bananas,x,NO` / `kiwi,banana,SI` / `banana,y,SI` | `SI`, `SI` | `SI`, `SI` | 0 |

La seconda riga è la trappola: `bananas` contiene `banana` ma non è il campo `banana`, e non viene stampata.

## Resoconto

Prima dell'esercizio ho seguito la lezione su awk, perché non l'avevo mai usato. Ho fatto due versioni, un file `.awk` eseguibile e uno script bash che chiama awk, per vedere la differenza fra il programma scritto in un file e quello passato sulla riga di comando. Ci ho sbattuto contro più di una volta.

Nel file `.awk` avevo lasciato gli apici singoli intorno al programma, come quando lo scrivo nel terminale, e awk rispondeva `invalid char ''' in expression`. Gli apici servono alla shell, che li toglie prima di avviare awk. Con `-f` il file lo legge awk direttamente, la shell non c'è, e per awk l'apice è un carattere che non conosce. Prima ancora avevo scritto la regex fra barre rovesciate invece che fra barre, e in una prova avevo dato ad awk come input il file del programma al posto di `frutta.csv`.

Poi ho scritto `-F ,` dentro il file per impostare la virgola come separatore. Non dava errori e non stampava niente, ed è stato l'errore più strano. Nel file tutto è codice. awk ha letto `-F` come il meno di una variabile vuota, che vale 0 ed è falsa, e la virgola come una condizione di intervallo, che comincia solo quando la prima condizione diventa vera, cioè mai. `-F` è un'opzione della riga di comando, non del linguaggio; dentro il programma il separatore si imposta con `BEGIN { FS = "," }`. Nello shebang non si può aggiungere, perché Linux passa all'interprete un solo argomento dopo il percorso, e lì c'è già `-f`.

Nello script bash avevo scritto condizione e azione come due argomenti separati, ognuno fra i suoi apici. awk prende come programma solo il primo argomento, quindi cercava `{print $NF}` come file di input e dava `cannot open file`. Le due parti vanno in un argomento solo. Nella stessa riga usavo `$NF`, l'ultimo campo, al posto di `$3`: sul file di esempio coincidono, ma con un record di quattro campi stamperebbe il quarto. La consegna chiede il terzo, quindi ho messo `$3`.

L'ultima cosa è stata la condizione. All'inizio avevo scritto `/^banana$/`, che non stampava niente: le ancore `^` e `$` si riferiscono al record intero, e nessun record è solo `banana`. Con `/banana/` l'esempio passa, ma passerebbe anche `bananas`. Ho letto «matchata la stringa banana» come banana in uno dei campi, e ho scritto `(^|,)banana(,|$)`, banana preceduta dall'inizio o da una virgola e seguita da una virgola o dalla fine. L'ho provata con un file in cui `bananas` sta nel primo campo, e quella riga non esce.
