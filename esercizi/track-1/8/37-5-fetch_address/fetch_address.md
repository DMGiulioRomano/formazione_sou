# fetch_address.sh

ABS Guide, [Example 37-5](https://tldp.org/LDP/abs/html/bashver4.html): una piccola rubrica di indirizzi con un array associativo.

## L'idea

Un **array associativo** lega ogni valore a una **chiave** (*key*), come un dizionario di Python: invece di chiedere «l'elemento in posizione 1» chiedi «l'indirizzo di Charles». È arrivato con bash 4 (2009), per questo l'esempio sta nel capitolo sulle novità di quella versione.

## Riga per riga

```bash
#!/bin/bash4
```

Lo shebang indica `/bin/bash4`, un file che non esiste: l'autore voleva ricordare che serve bash 4. Con `./fetch_address.sh` il kernel non trova l'interprete e si ottiene `bad interpreter: No such file or directory`. Funziona con `bash fetch_address.sh`, oppure correggendo lo shebang in `#!/bin/bash`.

```bash
declare -A address
```

- `declare` è il comando interno di bash che dichiara una variabile e i suoi attributi.
- `-A` sta per *Associative*: le chiavi sono stringhe. Il minuscolo `-a` dichiara un array indicizzato con i numeri.
- Dentro bash l'array associativo è una **tabella hash**: dalla chiave calcola dove sta il valore e lo prende direttamente, senza scorrere una fila. Per questo **l'ordine delle chiavi non è garantito**.

```bash
address[Charles]="414 W. 10th Ave., Baltimore, MD 21236"
address[John]="202 E. 3rd St., New York, NY 10009"
address[Wilma]="1854 Vermont Ave, Los Angeles, CA 90023"
```

Tre coppie chiave-valore. Le virgolette tengono insieme l'indirizzo, che contiene spazi e virgole.

```bash
echo "Charles's address is ${address[Charles]}."
```

`${address[Charles]}` legge il valore della chiave `Charles`. Le graffe servono: senza, `$address[Charles]` sarebbe `$address` (cioè l'elemento `0`, che qui non c'è) seguito dal testo `[Charles]`.

```bash
echo "${!address[*]}"
```

Il `!` davanti al nome chiede **le chiavi**, non i valori: `Charles John Wilma`, in un ordine non garantito. `${address[*]}` senza `!` darebbe i tre indirizzi.

## Senza `declare -A`

Se si toglie la dichiarazione, bash non dà errore: tratta `address` come un array **indicizzato**. Lì quello che sta tra le quadre è un'**espressione aritmetica**, come dentro `$(( ))`, e una parola è un nome di variabile. `Charles`, `John` e `Wilma` non esistono, quindi valgono `0`: le tre assegnazioni scrivono tutte nella casella `0`, e ognuna sovrascrive la precedente. Resta solo l'ultima:

```
Charles's address is 1854 Vermont Ave, Los Angeles, CA 90023.
Wilma's address is 1854 Vermont Ave, Los Angeles, CA 90023.
John's address is 1854 Vermont Ave, Los Angeles, CA 90023.

0
```

È un errore silenzioso: lo script gira, ma i dati sono sbagliati. Per questo `declare -A` è obbligatorio, mentre un array indicizzato si può creare anche senza dichiararlo.

## Output atteso

```
$ bash fetch_address.sh
Charles's address is 414 W. 10th Ave., Baltimore, MD 21236.
Wilma's address is 1854 Vermont Ave, Los Angeles, CA 90023.
John's address is 202 E. 3rd St., New York, NY 10009.

Charles John Wilma
```

L'ultima riga può uscire in un altro ordine: dipende dalla tabella hash, non dall'ordine di inserimento.
