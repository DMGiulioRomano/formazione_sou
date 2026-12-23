# naked-variables.sh

ABS Guide, [Example 4-2](https://tldp.org/LDP/abs/html/varassignment.html): quando una variabile è «nuda».

## L'idea

Una variabile è *naked* (nuda), *i.e.* (*id est*, «cioè») senza il `$` davanti, quando le si **assegna** un valore. Il `$` serve per **leggerla** (*parameter expansion*): `a=879` scrive, `$a` legge. Lo script mostra quattro modi di assegnare, e in tutti la `a` è nuda.

## Riga per riga

```bash
#!/bin/bash
# Naked variables

echo
```

Lo shebang sceglie `bash` come interprete. L'`echo` senza argomenti stampa solo un a capo: una riga vuota.

### 1. Assegnazione semplice

```bash
a=879
echo "The value of \"a\" is $a."
```

`a=879`, senza spazi attorno all'`=`: con gli spazi la shell cercherebbe un comando `a`. Nell'`echo`, `\"` toglie alla virgoletta il significato speciale (senza `\` chiuderebbe la stringa) e la stampa: `The value of "a" is 879.` Il `$a` dentro le virgolette doppie viene espanso.

### 2. Assegnazione con `let`

```bash
let a=16+5
echo "The value of \"a\" is now $a."
```

`let` valuta l'argomento come espressione **aritmetica**: `a` vale `21`. Senza `let`, `a=16+5` metterebbe in `a` il testo `16+5`, perché per bash le variabili sono stringhe. La forma moderna è `(( a = 16 + 5 ))` o `a=$(( 16 + 5 ))`.

### 3. Il `for`, un'assegnazione travestita

```bash
echo -n "Values of \"a\" in the loop are: "
for a in 7 8 9 11
do
  echo -n "$a "
done

echo
echo
```

- `echo -n` non stampa l'a capo finale: i valori restano sulla stessa riga.
- Ogni giro del `for` è un'assegnazione: `a=7`, `a=8`, `a=9`, `a=11`.
- Finito il ciclo, `a` **vale ancora `11`**: in bash il `for` non ha uno spazio di variabili suo, il `21` di prima è perso. Prova: `x=prima; for x in 1 2 3; do :; done; echo "$x"` stampa `3`. (Le sole variabili locali sono quelle dichiarate `local` in una funzione.)
- Il primo `echo` chiude la riga dei valori (che finisce con uno spazio dopo `11`), il secondo stampa una riga vuota.

### 4. Il `read`, un'altra assegnazione

```bash
echo -n "Enter \"a\" "
read a
echo "The value of \"a\" is now $a."

echo

exit 0
```

`read` legge una riga dallo stdin e la assegna ad `a`. Con più nomi divide la riga in parole secondo `IFS` (spazio, tab, a capo) e l'ultima variabile prende il resto: con `read a b` e `uno due tre`, `a=uno` e `b="due tre"`. Con un solo nome, tutta la riga va in `a`.

`exit 0` chiude lo script con successo.

## Prova su `lab-rocky`

Scritto `ciao mondo` al prompt:

```
[remoto@lab-rocky 8]$ cd 4-2-naked-variables/ && bash naked-variables.sh

The value of "a" is 879.
The value of "a" is now 21.

Values of "a" in the loop are: 7 8 9 11

Enter "a" ciao mondo
The value of "a" is now ciao mondo.

[remoto@lab-rocky 4-2-naked-variables]$
```

Nella previsione mancavano la prima e l'ultima riga vuota, quelle dei due `echo` isolati.

## Osservazioni

- `read a` senza `-r` tratta il `\` come carattere di escape e lo toglie: per leggere il testo così com'è si scrive `read -r a`.
- I `$a` sono tutti tra virgolette: senza, un valore come `ciao   mondo` verrebbe diviso in parole e gli spazi multipli sparirebbero.
