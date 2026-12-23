# positional-parameters.sh

ABS Guide, [Example 4-5](https://tldp.org/LDP/abs/html/othertypesv.html): i parametri posizionali.

## L'idea

Gli argomenti scritti dopo il nome dello script arrivano nei **parametri posizionali**: `$1` il primo, `$2` il secondo, e così via. Si chiamano così perché li identifica la posizione, non un nome. Insieme a loro:

| Parametro | Cosa contiene |
|---|---|
| `$0` | il nome dello script, **come è stato scritto** per lanciarlo |
| `$#` | quanti argomenti ci sono |
| `$*` | tutti gli argomenti; tra virgolette (`"$*"`) diventano una stringa sola, separati da uno spazio |

## Riga per riga

```bash
MINPARAMS=10
```

Il numero minimo di argomenti, in una variabile con nome in maiuscolo (convenzione per le costanti).

```bash
echo "The name of this script is \"$0\"."
echo "The name of this script is \"`basename $0`\"."
```

- `$0` è il nome usato per il lancio: con `bash positional-parameters.sh` è `positional-parameters.sh`, con `./positional-parameters.sh` è `./positional-parameters.sh`. Il commento «Adds ./ for current directory» vale solo nel secondo caso.
- `` `basename $0` `` è una sostituzione di comando (forma vecchia di `$(basename "$0")`): `basename` toglie il percorso e lascia l'ultimo pezzo.

```bash
if [ -n "$1" ]
then
 echo "Parameter #1 is $1"
fi
```

`-n` (*non-zero length*) è vero se la stringa non è vuota: il parametro viene stampato solo se c'è. La variabile è tra virgolette: senza, con `$1` vuoto `[ -n ]` riceverebbe un argomento solo e sarebbe sempre vero.

```bash
if [ -n "${10}" ]
```

Dal decimo in poi servono le **graffe**. Senza, `$10` è `$1` seguito dal carattere `0`: con gli argomenti `a b c … j` stamperebbe `a0`. Con gli argomenti `1 2 … 10` l'errore non si vede, perché `$1` più `0` dà proprio `10`.

```bash
echo "All the command-line parameters are: "$*""
```

Le virgolette si chiudono prima di `$*` e `""` è una stringa vuota: `$*` resta **senza virgolette** e viene diviso in parole. Con l'argomento `'a   b'` stampa `a b`, con uno spazio solo. Corretto: `echo "All the command-line parameters are: $*"`.

```bash
if [ $# -lt "$MINPARAMS" ]
```

`-lt` (*less than*) confronta numeri: se gli argomenti sono meno di 10 stampa l'avviso. Lo script però non si ferma e chiude comunque con `exit 0`.

## Prove su `lab-rocky`

Senza argomenti, con `bash`: le due righe del nome sono identiche, nessun `Parameter #N`, `$*` vuoto e l'avviso.

```
The name of this script is "positional-parameters.sh".
The name of this script is "positional-parameters.sh".

-----------------------------------
All the command-line parameters are:

This script needs at least 10 command-line arguments!
```

Con `chmod +x` e `./`, dieci argomenti:

```
[remoto@lab-rocky 4-5-positional-parameters]$ ./positional-parameters.sh 1 2 3 4 5 6 7 8 9 10

The name of this script is "./positional-parameters.sh".
The name of this script is "positional-parameters.sh".

Parameter #1 is 1
Parameter #2 is 2
Parameter #3 is 3
Parameter #10 is 10
-----------------------------------
All the command-line parameters are: 1 2 3 4 5 6 7 8 9 10

[remoto@lab-rocky 4-5-positional-parameters]$
```

Con `./` il file lo esegue il kernel, che legge lo shebang e lo passa a `bash`: per questo serve la `x`. Con `bash file` invece `bash` apre il file in lettura e la `x` non conta.

## Osservazioni

- Dati di prova troppo regolari nascondono gli errori: `$10` al posto di `${10}` passa con `1 … 10` e salta fuori con `a … j`.
- I parametri dal 4 al 9 non vengono stampati (il `# ...` nel codice): lo script è un esempio, non un elenco completo. Per scorrerli tutti si usa `for p in "$@"`.
