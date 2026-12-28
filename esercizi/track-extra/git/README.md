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

Il conflitto l'ho provocato e risolto a mano nel repository della lezione.

## Esercizio 2

### Consegna

Supponiamo di aver committato un file su un branch Git e tale commit non sia l'ultima. Trovare il rimuovere tale file non solo dal nostro branch, ma anche dall'intera history delle commit.

### Implementazione

Repository di prova `~/pulizia-git`, sul Mac. La sessione intera, registrata con `script`, è in [sessione-rimozione.txt](./sessione-rimozione.txt).

`segreti.env` contiene una password ed entra per errore nel secondo commit, insieme a `limiti.conf`, che invece deve restare. Sopra ci sono altri due commit.

#### Il tentativo con `git rm`

```text
$ git rm segreti.env
rm 'segreti.env'

$ git commit -m "tolto segreti.env"
[main 0c0fd3c] tolto segreti.env
 1 file changed, 1 deletion(-)
 delete mode 100644 segreti.env

$ git ls-tree HEAD
100644 blob f1a26f991f47bd6a59c9caa3f4ea9aeac085a8fd	limiti.conf
100644 blob edb95f014203de38df27b49d3288fd8ca9c9655c	server.conf

$ git ls-tree HEAD~1
100644 blob f1a26f991f47bd6a59c9caa3f4ea9aeac085a8fd	limiti.conf
100644 blob c4f402ccf22e4bf968508f9849d0cb2f8d6a9d06	segreti.env
100644 blob edb95f014203de38df27b49d3288fd8ca9c9655c	server.conf
```

Il file manca solo dall'ultimo commit.

#### La riscrittura

```text
$ git filter-branch --tree-filter 'rm -f segreti.env' main
...
Ref 'refs/heads/main' was rewritten

$ git show c9d2a75:segreti.env
password=segreta

$ git log --oneline --graph --all
* 79be3ce (HEAD -> main) tolto segreti.env
* 5638997 max 50
* 1669cb3 porta 8080
* fa3a443 limiti e accesso al database
| * 0c0fd3c tolto segreti.env
| * a081c7d max 50
| * e04c7ab porta 8080
| * c9d2a75 limiti e accesso al database
|/
* 10cc043 configurazione iniziale
```

`main` è pulito, ma i vecchi commit esistono ancora: li raggiungono `refs/original/refs/heads/main`, la copia di riserva di `filter-branch`, e il reflog.

#### L'eliminazione dei vecchi commit

```text
$ git update-ref -d refs/original/refs/heads/main

$ git reflog expire --expire=now --all

$ git gc --prune=now
```

#### La verifica

```text
$ git show c9d2a75:segreti.env
fatal: invalid object name 'c9d2a75'.

$ git log --oneline --all -- segreti.env

$ git log --oneline --graph --all
* 79be3ce (HEAD -> main) tolto segreti.env
* 5638997 max 50
* 1669cb3 porta 8080
* fa3a443 limiti e accesso al database
* 10cc043 configurazione iniziale

$ cat server.conf limiti.conf
porta=8080
max=50
```

### Resoconto

Ho provato prima con `git rm`. Pensavo che togliesse il file da tutti i commit in cui compariva, blob compreso. `git ls-tree` mi ha mostrato che non è così: il file sparisce dall'ultimo commit, in quello prima c'è ancora.

Un commit già fatto non si può modificare, perché il suo nome è l'hash del contenuto. Se tolgo `segreti.env` nasce un tree nuovo, quindi un commit nuovo. All'inizio credevo di poter tenere i commit successivi così com'erano. Ma ognuno ha scritto dentro l'hash del genitore, e quello di `porta 8080` punta al commit con la password. Vanno rifatti tutti, a catena, e resta identico solo quello che viene prima dell'errore.

Per farlo avevo pensato a `git cherry-pick`, che però riapplica i commit uno alla volta e si porterebbe dietro anche il file. `git filter-branch` lavora sul branch intero. Con `--tree-filter` lancia un comando nella cartella di ogni commit e registra i file che restano, quindi basta un `rm`. Serve `-f` perché nel primo commit `segreti.env` non esiste ancora: senza, `rm` fallirebbe e la riscrittura si fermerebbe lì.

Credevo di aver finito, invece `git show` sul vecchio commit stampava ancora la password. Ho pensato a una cache, ma erano gli oggetti originali. `filter-branch` conserva un riferimento alla vecchia storia, e anche il reflog ne tiene traccia. Finché qualcosa li raggiunge, Git non li elimina. I tre comandi finali vengono dal manuale di `filter-branch` e vanno dati in quell'ordine: `git gc` lanciato per primo non avrebbe tolto niente.

Il manuale sconsiglia `filter-branch` e indica `git filter-repo`, da installare a parte. Qui, con cinque commit, ho usato quello che c'era già.

## Esercizio 3

### Consegna

Trovare il modo per forzare la sovrascrittura di un branch sopra un altro mentre si fa la merge.

### Implementazione

Repository di prova `~/sovrascrittura-git`, sul Mac. La sessione intera, registrata con `script`, è in [sessione-sovrascrittura.txt](./sessione-sovrascrittura.txt).

`testing` deve sovrascrivere `main` per intero, non solo nelle parti in conflitto:

| | Antenato comune | `main` | `testing` | Risultato voluto |
|---|---|---|---|---|
| `server.conf` | `porta=80` | `porta=8080` | `porta=8443` | `porta=8443` |
| `limiti.conf` | `max=10` | `max=50` | `max=10` | `max=10` |

```text
$ git log --oneline --graph --all
* dd68bc1 (HEAD -> main) porta 8080 e max 50 su main
| * 464ec83 (testing) porta 8443 su testing
|/
* a614f16 configurazione iniziale
```

#### Il tentativo da `main`

```text
$ git merge -s theirs testing
Could not find merge strategy 'theirs'.
Available strategies are: octopus ours recursive resolve subtree.
```

#### La sovrascrittura

La strategia `ours` tiene tutto il contenuto del branch corrente, quindi il merge si fa da `testing`. Poi `main` lo raggiunge con un fast-forward.

```text
$ git switch testing
Switched to branch 'testing'

$ git merge --no-edit -s ours main
Merge made by the 'ours' strategy.

$ git switch main
Switched to branch 'main'

$ git merge testing
Updating dd68bc1..8b0e219
Fast-forward
 limiti.conf | 2 +-
 server.conf | 2 +-
 2 files changed, 2 insertions(+), 2 deletions(-)
```

#### La verifica

`464ec83` è l'ultimo commit di `testing` prima del merge: nessuna differenza con il risultato.

```text
$ cat server.conf limiti.conf
porta=8443
max=10

$ git diff 464ec83 HEAD

$ git log --oneline --graph --all
*   8b0e219 (HEAD -> main, testing) Merge branch 'main' into testing
|\
| * dd68bc1 porta 8080 e max 50 su main
* | 464ec83 porta 8443 su testing
|/
* a614f16 configurazione iniziale
```

### Resoconto

La consegna si può leggere in due modi: far vincere un branch solo dove c'è conflitto, oppure tenere tutto il suo contenuto. Ho scelto il secondo, perché parla di sovrascrivere un branch. Per distinguere i due casi serve `limiti.conf`, che è cambiato solo su `main`: un merge normale terrebbe `max=50` senza nessun conflitto, mentre io volevo `max=10`.

In `man git-merge` all'inizio non ho trovato niente che facesse vincere `testing`. Il manuale chiama i due lati *ours*, il branch corrente, e *theirs*, quello che si unisce, e questi nomi non li ricordavo. Cercandoli ho visto che *ours* indica due cose diverse. Come opzione della strategia `ort` decide solo i blocchi in conflitto, come strategia tiene tutto da una parte.

Ero su `main`, quindi mi è venuto naturale provare `-s theirs`. Git risponde che non esiste: fra le strategie c'è `ours` ma non la sua simmetrica. A quel punto ho pensato che *ours* dipende da dove mi trovo. Se passo su `testing` diventa lui *ours*, e da lì posso unire `main` scartandone il contenuto.

Dopo quel merge `main` è ancora fermo al suo commit. Basta tornarci e unire `testing`, che è un fast-forward: il commit di merge ha fra i genitori proprio quello su cui sta `main`, quindi si sposta solo il puntatore.

Una conseguenza non la sapevo. Se `max=50` serviva a qualcuno, rifare il merge di `dd68bc1` non lo riporta: quel commit è già nella storia di `main` e Git risponde `Already up to date.` Va ripreso a parte, per esempio con `git restore --source=dd68bc1 limiti.conf` e un commit nuovo.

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

## Esercizio 5

### Consegna

Individuare i comandi necessari per creare un secondo repository remoto oltre a quello principale. Eseguire pull e push puntando ai diversi remote configurati ed effettuare il mirroring completo di un repository A verso un repository B.

Precisazione: durante l'esercizio va generato un conflitto con `merge` o `pull`. Dopo il mirroring, una modifica lascia i due remoti con un file differente, e da lì nasce il conflitto.

### Implementazione

### Resoconto
