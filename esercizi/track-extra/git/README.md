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

Repository di prova `~/git_ex4`, nella VM `lab-rocky` (Git 2.52.0).

La consegna non dà il contenuto di partenza. Nell'antenato comune ho messo le tre voci tutte a 2 spazi, così ogni branch cambia una riga sola:

| Riga | Antenato comune | `master` | `devel` |
|---|---|---|---|
| 1 | `fruit:` | `fruit:` | `fruit:` |
| 2 | 2 spazi, `apple:` | 2 spazi, `apple:` | 4 spazi, `apple:` |
| 3 | 2 spazi, `macintosh:` | 4 spazi, `macintosh:` | 2 spazi, `macintosh:` |
| 4 | 2 spazi, `pear:` | 2 spazi, `pear:` | 2 spazi, `pear:` |

#### Il conflitto

```text
$ git merge devel
Merge automatico di foo.yaml in corso
CONFLITTO (contenuto): conflitto di merge in foo.yaml
Merge automatico fallito; risolvi i conflitti ed esegui il commit
del risultato.

$ git diff
diff --cc foo.yaml
index 3626fce,b51de43..0000000
--- a/foo.yaml
+++ b/foo.yaml
@@@ -1,4 -1,4 +1,9 @@@
  fruit:
++<<<<<<< HEAD
 +  apple:
 +    macintosh:
++=======
+     apple:
+   macintosh:
++>>>>>>> devel
    pear:
```

#### La risoluzione automatica

Annullato il merge con `git merge --abort`, l'ho rifatto con l'opzione `ignore-space-change`:

```text
$ git merge -X ignore-space-change devel
Merge automatico di foo.yaml in corso
Merge made by the 'ort' strategy.
 foo.yaml | 4 ++--
 1 file changed, 2 insertions(+), 2 deletions(-)

$ git log --oneline --graph --all
*   0ec6e8a (HEAD -> master) Merge branch 'devel'
|\
| * 08fa5d0 (devel) mac
* | bfad4cc master
|/
* 7a281ed antenato comune
```

`foo.yaml` dopo il merge ha l'indentazione di `devel`:

```yaml
fruit:
    apple:
  macintosh:
  pear:
```

### Resoconto

Pensavo che per avere un conflitto i due branch dovessero cambiare le stesse righe. Qui `master` cambia la 3 e `devel` la 2, e non sapevo cosa aspettarmi. Il merge si ferma lo stesso, perché le due righe sono adiacenti: senza una riga invariata in mezzo, Git le tratta come un blocco solo.

Per trovare l'opzione dovevo capire che cosa ignorare. Prima ho pensato alla riga adiacente, poi ho confrontato le due versioni: le parole sono uguali, cambia solo il numero di spazi. In `man git-merge` le opzioni che ignorano gli spazi sono quattro. Due guardano solo la fine della riga, e i miei spazi sono all'inizio. Fra le altre ho scelto `ignore-space-change`, che ignora una variazione nella quantità di spazi. `ignore-all-space` li ignora del tutto e considererebbe uguali anche `nomefile` e `nome file`.

Sul risultato ho sbagliato previsione. Il manuale dice che se l'altro branch cambia solo spazi si tiene la versione del branch corrente, quindi mi aspettavo `master`. È rimasta quella di `devel`: anche `master` aveva cambiato solo spazi, e in quel caso la regola non vale.

Il file che ne esce non è YAML valido. `apple` apre sotto `fruit` un livello a 4 spazi, e `macintosh`, a 2, non appartiene a nessun livello. Git ha chiuso il merge senza avvisi, perché per lui è testo.

Quindi sì, in YAML questi conflitti conviene evitarli: lì gli spazi decidono quale chiave sta dentro quale, e la scelta automatica può cambiare il significato del file o romperlo. Dove gli spazi non cambiano il significato, come in JSON, l'opzione si può usare.

Per evitarli serve una regola comune scritta nel repository, per esempio 2 spazi e niente tabulazioni, con uno strumento che la controlli. Io l'avrei fatto partire prima del commit. Un hook `pre-commit` però non arriva con `git clone` e si salta con `--no-verify`, quindi il controllo va ripetuto nella CI, prima del merge.

## Esercizio 5

### Consegna

Individuare i comandi necessari per creare un secondo repository remoto oltre a quello principale. Eseguire pull e push puntando ai diversi remote configurati ed effettuare il mirroring completo di un repository A verso un repository B.

Precisazione: durante l'esercizio va generato un conflitto con `merge` o `pull`. Dopo il mirroring, una modifica lascia i due remoti con un file differente, e da lì nasce il conflitto.

### Implementazione

Nella VM `lab-rocky`, cartella `~/git_ex5`. La sessione intera, registrata con `script`, è in [sessione-remoti.txt](./sessione-remoti.txt).

| Cartella | Ruolo |
|---|---|
| `casa` | repository principale, con i due remoti `REMOTO_A` e `REMOTO_B` |
| `REMOTO_A`, `REMOTO_B` | repository bare, ricevono soltanto |
| `specchio.git` | copia di `REMOTO_A` usata per il mirroring |
| `lavoro` | secondo clone, da `REMOTO_B`, per provocare il conflitto |

#### Il secondo remoto

```text
$ git remote add REMOTO_A /home/remoto/git_ex5/REMOTO_A
$ git remote add REMOTO_B /home/remoto/git_ex5/REMOTO_B

$ git -C REMOTO_A/ init --bare
$ git -C REMOTO_B/ init --bare
```

#### Push e pull

```text
$ git push REMOTO_A master
To /home/remoto/git_ex5/REMOTO_A
 * [new branch]      master -> master

$ git push REMOTO_B master
To /home/remoto/git_ex5/REMOTO_B
 * [new branch]      master -> master

$ git pull REMOTO_A master
 * branch            master     -> FETCH_HEAD
Già aggiornato.

$ git pull REMOTO_B master
 * branch            master     -> FETCH_HEAD
Già aggiornato.
```

#### Il mirroring

Prima ho pubblicato solo su `REMOTO_A` un branch, `prova`, e un tag, `v1`, così i due remoti sono diversi.

```text
$ git push REMOTO_A prova v1

$ git clone --mirror REMOTO_A specchio.git
$ git -C specchio.git push --mirror ~/git_ex5/REMOTO_B
To /home/remoto/git_ex5/REMOTO_B
 * [new branch]      prova -> prova
 * [new tag]         v1 -> v1

$ git ls-remote REMOTO_B
7e5c75a59c794a758dea8a3de1cd8fc099cadc93	HEAD
7e5c75a59c794a758dea8a3de1cd8fc099cadc93	refs/heads/master
7e5c75a59c794a758dea8a3de1cd8fc099cadc93	refs/heads/prova
7e5c75a59c794a758dea8a3de1cd8fc099cadc93	refs/tags/v1
```

`git ls-remote REMOTO_A` dà le stesse quattro righe.

#### Il conflitto

`casa` scrive `pino di montagna` in `a.txt` e pubblica su `REMOTO_A`. `lavoro` scrive `pino di collina` e pubblica su `REMOTO_B`. Poi, da `casa`:

```text
$ git pull --no-rebase REMOTO_B master
   7e5c75a..2f83a2f  master     -> REMOTO_B/master
Merge automatico di a.txt in corso
CONFLITTO (contenuto): conflitto di merge in a.txt
Merge automatico fallito; risolvi i conflitti ed esegui il commit
del risultato.

$ git log --oneline --graph --all
* 2f83a2f (REMOTO_B/master) a.txt: pino di collina
| * 00e4ab3 (HEAD -> master, REMOTO_A/master) a.txt: pino di montagna
|/
* 7e5c75a (tag: v1, REMOTO_A/prova, prova) a -- poesia naturalistica
```

#### La risoluzione

```text
$ echo "pino rupestre, di monti e di valli e vidente nel monte everest" > a.txt
$ git add a.txt
$ git commit -m "merge di REMOTO_B: risolto a.txt"
[master 77d5999] merge di REMOTO_B: risolto a.txt

$ git push REMOTO_A master
   00e4ab3..77d5999  master -> master

$ git push REMOTO_B master
   2f83a2f..77d5999  master -> master

$ git log --oneline --graph --all
*   77d5999 (HEAD -> master, REMOTO_B/master, REMOTO_A/master) merge di REMOTO_B: risolto a.txt
|\
| * 2f83a2f a.txt: pino di collina
* | 00e4ab3 a.txt: pino di montagna
|/
* 7e5c75a (tag: v1, REMOTO_A/prova, prova) a -- poesia naturalistica
```

### Resoconto

Prima dell'esercizio ho seguito una lezione sui remoti, con repository locali al posto di GitHub. Partivo da un'idea sbagliata: credevo che un remoto fosse un riferimento, dentro `refs`. Ma un riferimento contiene solo un hash, cioè dice quale commit, e con quello Git non può trovare un altro repository. Un remoto è un nome con un indirizzo, scritto in `.git/config`.

`git remote add` scrive in quel file e basta. Infatti ha accettato `REMOTO_A` e `REMOTO_B` quando erano ancora cartelle vuote. Pensavo di aver finito, invece mancava `git init --bare` in tutte e due. Sono bare, cioè senza working tree, perché ricevono soltanto.

Del mirroring non avevo idea. L'ho capito con un disegno: i due remoti non si conoscono, quindi serve una copia in mezzo, che prende tutto da A e lo porta in B. `casa` non va bene come copia, perché `--mirror` invia tutto quello che sta in `refs`, compresi i `refs/remotes`, che servono solo a lei. Nella lezione ho visto anche che lo specchio cancella: un branch che esisteva solo nella destinazione è sparito senza conferma.

Per il conflitto non bastava avere `a.txt` diverso sui due remoti. Se faccio due commit di fila da `casa` e ne pubblico uno su A e uno su B, A resta solo indietro e il pull non ha niente da unire. Serviva un secondo repository, `lavoro`, che partisse dallo stesso commit e cambiasse la stessa riga. Il pull ha scaricato il suo commit e si è fermato sul merge, che è locale come negli altri esercizi. `--no-rebase` serve perché, con i branch divergenti, Git vuole sapere se fare merge o rebase.

Dopo la risoluzione i due push sono passati, perché il commit di merge ha per genitori proprio i commit su cui stavano A e B. Ne servono due: niente tiene allineati i remoti dopo il mirroring.
