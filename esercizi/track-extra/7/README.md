# Esercizio EXTENDED REGEX track extra

## Consegna

EXTENDED REGEX: Utilizzare il comando egrep per risolvere i seguenti esercizi (dando esempi di possibili input):

1. Matchare sequenze alfabetiche di almeno un carattere, sia maiuscole che minuscole
2. Togliere tutte le righe di commento di uno script Bash matchando le righe che iniziano con '#'
3. Matchare in un file le righe che contengono sequenze di 'a' ripetute da 3 a 6 volte
4. Matchare in un file tutte le righe che contengono una delle seguenti parole: apple, pear, orange

Prima dell'esercizio: [[regex|Espressioni regolari]].

## Implementazione

VM: `lab-rocky` (Rocky Linux 9), utente `remoto`, `ssh -p 2222 remoto@127.0.0.1`. grep è GNU grep 3.6.

Uso `grep -E`: `egrep` è il suo vecchio nome, e dalla versione 3.8 GNU grep avvisa che è obsoleto. Le regex sono le stesse.

File di prova: [prova.sh](./prova.sh) per il punto 2, [aaa.txt](./aaa.txt) per il punto 3, [frutta.txt](./frutta.txt) per il punto 4.

### 1. Sequenze alfabetiche

```bash
printf '12345\n---\nabc123DEF\nciao\n' | grep -E '[a-zA-Z]+'
```

```text
abc123DEF
ciao
```

`[a-zA-Z]` è una lettera, minuscola o maiuscola, e `+` la ripete una o più volte. `grep` stampa la riga intera se ne contiene almeno una. Con `-o` stampa solo le sequenze, una per riga: `abc`, `DEF`, `ciao`.

### 2. Righe di commento

```bash
grep -Ev '^[[:space:]]*#([^!]|$)' prova.sh
```

Input:

```text
#!/bin/bash
# stampa un saluto
#
echo "ciao"
#$HOME va impostata
      # commento rientrato
echo "fine" # commento in coda
	# rientrato con un tab
```

Output:

```text
#!/bin/bash
echo "ciao"
echo "fine" # commento in coda
```

`-v` stampa le righe che non corrispondono. La regex descrive un commento: inizio della riga, eventuali spazi o tab, `#`, poi un carattere diverso da `!` oppure la fine della riga. Così lo shebang resta.

### 3. Da 3 a 6 `a`

Input: `a`, `baab`, `baaab`, `baaaaaab`, `baaaaaaab`, `ciao`, `aaa`, `aaab`, `baaa`, uno per riga.

```bash
grep -E 'a{3,6}' aaa.txt
```

```text
baaab
baaaaaab
baaaaaaab
aaa
aaab
baaa
```

La terza riga dell'output ha sette `a`: esce perché ne contiene sei di fila. Per prendere solo le sequenze lunghe in tutto da 3 a 6:

```bash
grep -E '([^a]|^)a{3,6}([^a]|$)' aaa.txt
```

```text
baaab
baaaaaab
aaa
aaab
baaa
```

Prima e dopo le `a` ci deve essere un altro carattere, oppure il bordo della riga.

### 4. apple, pear, orange

```bash
grep -wE '[aA]pple|pear|orange' frutta.txt
```

Input:

```text
I like apple pie
a pear and a kiwi
orange juice
banana split
pineapple juice
two pears
Apple is red
```

Output:

```text
I like apple pie
a pear and a kiwi
orange juice
Apple is red
```

`|` separa le alternative. `-w` accetta solo parole intere, quindi `pineapple` e `pears` restano fuori. `Apple` con la maiuscola l'ho aggiunto io, la consegna scrive le parole in minuscolo.

## Resoconto

Prima di questo esercizio non avevo mai usato le regex, solo i glob della shell. All'inizio li ho confusi, perché i simboli sono gli stessi: in un glob `*` sta per qualunque sequenza di caratteri, in una regex ripete il pezzo che ha davanti. Al punto 1 avevo scritto `+[a-z]`, con il quantificatore prima della classe invece che dopo.

Il punto 2 mi ha preso più tempo. `grep -Ev '^#'` toglie i commenti, ma toglie anche lo shebang, che comincia con lo stesso carattere. Con `^#[^!]` lo shebang resta, però resta anche la riga con il solo `#`, perché `[^!]` vuole comunque un carattere. Mi serviva «oppure fine riga» e avevo due versioni in mente, `[^!|$]` e `([^!]|$)`. Funziona la seconda: dentro le quadre `|` e `$` sono caratteri come gli altri.

La consegna parla di righe che iniziano con `#`, ma ho voluto prendere anche i commenti rientrati. Ho provato a togliere `^`, e così spariva anche `echo "fine" # commento in coda`, che è codice. Allora ho rimesso l'ancora e ho aggiunto gli spazi, `^ *#`. Un commento rientrato con il tab restava ancora, e per quello ho usato `[[:space:]]`.

Al punto 3 mi aspettavo che `a{3,6}` prendesse anche sette `a`, ed è stato così. La consegna si può leggere in due modi e ho lasciato tutte e due le soluzioni. Per escludere le sette ho provato `a{3,6}b`, che non basta: `grep` salta la prima `a` e prende le altre sei. Con `[^a]a{3,6}[^a]` le sette restano fuori, ma si perdono le righe che cominciano o finiscono con le `a`. Ho rimediato come al punto 2, aggiungendo `^` e `$` come alternative.

Al punto 4 ho letto «parole» come parole intere. I bordi li avevo scritti a mano, con `(^| )` prima e `( |$)` dopo, e su `frutta.txt` andava bene. Ma `apple,` e `(pear)` non le prende, perché vicino alla parola non c'è uno spazio. L'opzione `-w` risolve anche questi casi.
