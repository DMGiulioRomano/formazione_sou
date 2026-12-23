# Esercizi GIT track extra

Assegnati da: Paolo Tassotti (pagina aggiornata il 2025-05-27).

## Esercizio 1

### Consegna

Simulare un merge conflict tra due branch. Dare evidenza dall'intera sessione Git, l'errore riscontrato e risoluzione del conflitto.

### Implementazione

Repository di prova `~/conflitto-git`, sul Mac. La sessione intera, registrata con `script`, è in [sessione-conflitto.txt](./sessione-conflitto.txt).

`server.conf` nasce su `main` con `porta=80`. Poi un commit su ciascun branch cambia la stessa riga: `porta=8443` su `testing`, `porta=8080` su `main`.

```text
$ git log --oneline --graph --all
* 91cb766 (HEAD -> main) porta 8080 su main
| * d133beb (testing) porta 8443 su testing
|/
* 78243fc configurazione iniziale
```

#### L'errore

```text
$ git merge testing
Auto-merging server.conf
CONFLICT (content): Merge conflict in server.conf
Automatic merge failed; fix conflicts and then commit the result.

$ echo $?
1
```

```text
$ cat server.conf
host=localhost
<<<<<<< HEAD
porta=8080
=======
porta=8443
>>>>>>> testing
```

#### La risoluzione

```text
$ printf "host=localhost\nporta=8443\n" > server.conf

$ git add server.conf

$ git status
On branch main
All conflicts fixed but you are still merging.
  (use "git commit" to conclude merge)

Changes to be committed:
	modified:   server.conf


$ git commit -m "merge di testing: tenuta la porta 8443"
[main dc90a44] merge di testing: tenuta la porta 8443

$ cat server.conf
host=localhost
porta=8443

$ git log --oneline --graph --all
*   dc90a44 (HEAD -> main) merge di testing: tenuta la porta 8443
|\
| * d133beb (testing) porta 8443 su testing
* | 91cb766 porta 8080 su main
|/
* 78243fc configurazione iniziale
```

### Resoconto

Di git usavo solo `add`, `commit`, `push`, `pull` e `branch`, e un conflitto non sapevo come si chiudesse. Prima dell'esercizio ho seguito una lezione in un repository di prova, guardando cosa cambia dentro `.git` a ogni comando.

L'errore che mi portavo dietro era credere che un commit contenesse solo le righe cambiate. Contiene invece l'istantanea di tutti i file, e senza questo non capivo il merge. Git confronta tre istantanee: i due ultimi commit e quello da cui i branch si sono separati, l'antenato comune. Conta chi ha cambiato qualcosa rispetto a lui. Se ha cambiato un lato solo, vince quello.

Qui l'antenato ha `porta=80`. Su `testing` è diventata 8443 e su `main` 8080, sulla stessa riga. Git non ha un criterio per scegliere, scrive le due versioni nel file fra i marcatori e si ferma con codice 1. Il commit di merge a quel punto non esiste ancora, e `git status` lo dice.

Per chiudere ho deciso il contenuto finale, `porta=8443`, e ho tolto i marcatori. Per Git sono testo qualsiasi: se restano, finiscono nel commit senza errori. Poi `git add`, che durante un conflitto vuol dire «questo file è risolto», e `git commit`. Il commit di merge ha due genitori. Io avevo detto che il genitore era l'antenato comune, ma così risalendo la storia i due commit sulla porta non si incontrerebbero più.

Il conflitto l'ho provocato e risolto a mano nel repository della lezione. La sessione allegata è una seconda esecuzione, con uno script preparato da Claude e registrata con `script`.

## Esercizio 2

### Consegna

Supponiamo di aver committato un file su un branch Git e tale commit non sia l'ultima. Trovare il rimuovere tale file non solo dal nostro branch, ma anche dall'intera history delle commit.

### Implementazione

### Resoconto

## Esercizio 3

### Consegna

Trovare il modo per forzare la sovrascrittura di un branch sopra un altro mentre si fa la merge.

### Implementazione

### Resoconto

## Esercizio 4

### Consegna

Supponiamo di avere 2 branch divergenti con il file "foo.yaml" indentato in maniera diversa, nel branch master:

```yaml
fruit:
  apple:
    macintosh:
  pear:
```

Nel branch devel:

```yaml
fruit:
    apple:
  macintosh:
  pear:
```

Si richiede di generare il conflitto con la merge e di trovare l'opzione da linea di comando per risolvere automaticamente tale conflitto.

E' pratica raccomandabile evitare tali conflitti ? In quali condizioni ? Motivare la risposta.

### Implementazione

### Resoconto
