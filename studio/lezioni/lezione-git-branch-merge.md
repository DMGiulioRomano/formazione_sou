---
tags:
  - lezione
  - git
aliases:
  - Lezione — Git, branch e merge
---
# Lezione — Git, branch e merge

Prepara l'esercizio 1 di [Git track extra](../../esercizi/track-extra/git/README.md): provocare un conflitto di merge e risolverlo. Si lavora in un repository di prova, fuori da `formazione_sou`. Alla fine rifaccio tutto da solo, in un repository nuovo, per l'esercizio.

Libro: *Pro Git* (Chacon, Straub, versione 2.1.449), pagine 14-16 e 63-79.

## La mappa

| # | Passo | Lacuna da chiudere | Stato |
|---|---|---|---|
| 0 | Test sui prerequisiti | — | ✅ |
| 1 | Com'è fatta `.git` e cosa contiene un commit | struttura di `.git` non immaginata; commit creduto un insieme di differenze | ✅ |
| 2 | Cosa contiene un branch, e `HEAD` | creduto una copia o un elenco di commit | ✅ |
| 3 | Far divergere due branch e vederlo nel grafo | trovare l'antenato comune | ✅ |
| 4 | Due merge senza conflitto: *fast-forward* e a tre vie | quando nasce un commit nuovo | ✅ |
| 5 | Un conflitto: leggerlo, risolverlo, chiudere il merge | file finale e passi di chiusura, non saputi | ✅ |

## 0. Test sui prerequisiti

Sapevo già: `git add` fissa il contenuto in quel momento; avanza solo il branch su cui sono; `HEAD` indica il branch corrente; cambiando branch cambiano i file nella working tree.

> **D1.** Che cosa registra Git in un commit?
> **R.** Avevo detto le righe cambiate: no. Un'istantanea (*snapshot*) di tutti i file tracciati, più autore, messaggio e riferimento al commit genitore. Le differenze Git le calcola confrontando due commit. ✅ al secondo tentativo

> **D2.** Che cos'è un branch?
> **R.** Avevo detto una copia dei commit, poi un elenco. È un puntatore mobile a un solo commit, l'ultimo; la storia si ricostruisce risalendo di genitore in genitore. Il punto da cui diverge non è scritto nel branch. ✅ con indizi

> **D3.** Quali commit confronta un merge fra due branch che sono andati avanti entrambi?
> **R.** Avevo indicato solo i due ultimi. Serve anche il commit da cui parte la divergenza, l'antenato comune: senza, non si sa chi ha modificato la riga. ✅ con un caso più piccolo

> **D4.** Con antenato `porta=80`, cosa dà il merge se cambia un lato, l'altro, tutti e due in modo diverso, tutti e due allo stesso modo?
> **R.** Vince il lato cambiato nei primi due casi; conflitto nel terzo; nessun conflitto nel quarto. ✅

> **D5.** Se su `master` non ci sono commit nuovi dopo la divergenza, dove finisce `master` e può nascere un conflitto?
> **R.** Sull'ultimo commit di `testing`, senza conflitto, perché su `master` non c'è niente di nuovo rispetto all'antenato. Da aggiungere: nessun commit nuovo, si sposta solo il puntatore (*fast-forward*). ✅

> **D6.** Che cosa indicano le due parti separate da `=======` in un file in conflitto?
> **R.** Le due versioni della stessa riga: sopra quella del branch corrente (`HEAD`), sotto quella del branch che si unisce. Da correggere: non si è obbligati a sceglierne una, il contenuto finale lo decido io. ✅

Restava aperto cosa deve contenere il file salvato e come si chiude il merge: chiuso con la D25.

## 1. Com'è fatta `.git` e cosa contiene un commit

Il repository è la cartella `.git`, fatta di file normali; i file su cui lavoro stanno fuori, nella working tree.

| In `.git` | Cosa contiene |
|---|---|
| `objects/` | i contenuti salvati, compresi i commit; ogni oggetto ha per nome un hash calcolato dal contenuto |
| `refs/heads/` | un file per ogni branch |
| `HEAD` | dove sono adesso: `ref: refs/heads/main` |
| `index` | la staging area; nasce con il primo `git add` |

```bash
mkdir ~/prova-git && cd ~/prova-git
git init
ls -F .git
cat .git/HEAD
find .git/objects .git/refs -type f
```

Appena creato, il repository non ha nessun file in `objects` e `refs`: `git init` prepara solo la struttura. `HEAD` rimanda a `refs/heads/main`, che ancora non esiste.

> **D7.** Perché dopo `git init` il file `refs/heads/main` non può esistere, e cosa lo fa nascere?
> **R.** Lo fa nascere il primo commit. ✅ Il perché, da aggiungere: il file contiene l'hash di un commit, e senza commit non c'è niente da scriverci. Fino ad allora `main` è un branch non ancora nato (*unborn branch*): esiste solo come nome dentro `HEAD`.

> **D8.** Primo commit con `a.txt` e `b.txt`; nel secondo cambia solo `a.txt`. Quali file elenca il secondo commit, e perché?
> **R.** Avevo detto solo `a.txt`, perché `b.txt` non è cambiato: no, è di nuovo l'idea del commit come insieme di differenze. Li elenca tutti e due: il commit è un'istantanea di tutti i file tracciati. ✅ al secondo tentativo, pensando a cosa trova nella cartella chi clona il repository

`git add` salva il contenuto di ogni file in un **blob** (senza nome) e scrive nell'`index` percorso, permessi e hash. `git commit` trasforma l'`index` in un **tree**, crea il commit che lo indica e scrive l'hash del commit in `refs/heads/main`.

```bash
git add a.txt b.txt
find .git/objects .git/refs -type f   # due blob, nessun riferimento
git ls-files --stage                  # contenuto dell'index
git commit -m "primo"
git cat-file -p HEAD                  # tree, autore, messaggio
```

> **D9.** Dopo il primo commit, quali file ci sono in più in `.git/objects` e in `.git/refs`?
> **R.** Avevo detto l'oggetto del commit e `refs/heads/main`: giusti, ma mancava il tree, che conserva i nomi dei file con gli hash dei blob. In tutto quattro oggetti: due blob, un tree, un commit. ✅ visto con `git cat-file -p HEAD`

La catena, seguita con `git cat-file -t` (tipo) e `-p` (contenuto): `refs/heads/main` → commit → tree → blob. Ogni anello contiene l'hash del successivo, non l'oggetto stesso.

> **D10.** `refs/heads/main` è un oggetto di Git? (domanda mia)
> **R.** No, è un riferimento (*ref*): un file di testo con l'hash di un commit, fuori da `objects/`. Un oggetto ha per nome l'hash del suo contenuto e non cambia mai; il riferimento cambia contenuto a ogni commit.

> **D11.** Nel secondo commit cambia solo `a.txt`. Quanti oggetti nuovi compaiono in `objects`?
> **R.** Avevo detto due blob, un tree e un commit: tree e commit giusti, ma il blob nuovo è uno solo. `b.txt` contiene ancora `fisso`, quindi ha lo stesso hash: è lo stesso blob, e il nuovo tree lo indica di nuovo. In tutto tre. ✅ con un indizio

Verificato: sette oggetti; i due tree elencano entrambi `a.txt` e `b.txt`. Il secondo commit ha una riga `parent`, con l'hash del primo.

## 2. Cosa contiene un branch, e `HEAD`

| Cosa | Dal punto di vista della programmazione |
|---|---|
| Oggetto (blob, tree, commit) | un record immutabile, in un dizionario che ha per chiave l'hash del contenuto |
| Riferimento (`refs/heads/main`) | una variabile che contiene l'hash di un commit |
| `HEAD` | un puntatore a puntatore: contiene il nome di un riferimento (*symbolic ref*) |
| `HEAD~1` | un'espressione, non un file: Git risolve `HEAD` e risale di un genitore |

> **D12.** Che cos'è `HEAD`? (domanda mia)
> **R.** Avevo intuito la «testa», cioè il branch su cui sono: giusto. Da precisare: `parent` è scritto nel commit, non in `HEAD`, che contiene solo `ref: refs/heads/main`. ✅

> **D13.** Con il secondo commit, quale file ha cambiato contenuto, `.git/HEAD` o `.git/refs/heads/main`?
> **R.** `refs/heads/main`, che ora contiene l'hash del nuovo commit; `HEAD` indica sempre `main`, quindi resta uguale. ✅

`git cat-file -p HEAD` equivale a `git cat-file -p <hash del commit>`: prima Git risolve il nome in un hash. `git rev-parse HEAD` mostra il risultato.

I tipi di oggetto sono solo quattro: blob, tree, commit e tag (quello annotato, `git tag -a`). `git cat-file --batch-all-objects --batch-check` elenca tutti gli oggetti del repository con tipo e dimensione.

> **D14.** Cosa cambia in `objects/`, `refs/heads/` e `HEAD` con `git branch testing`?
> **R.** Nasce solo `refs/heads/testing`, con l'hash del commit corrente. Nessun oggetto nuovo, perché un branch è un riferimento; `HEAD` resta su `main` e cambia solo con `git switch testing`. ✅

In `git log --oneline --graph --all` ogni `*` è un commit e fra parentesi ci sono i riferimenti che lo indicano: `(HEAD -> testing, main)` vuol dire che `HEAD` indica `testing`, e che anche `main` è su quel commit.

> **D15.** Sono su `testing` e faccio un terzo commit: dove puntano `main`, `testing` e `HEAD`, e qual è il `parent`?
> **R.** `main` resta al secondo, `testing` va al terzo, il `parent` è il secondo. `HEAD` arriva al terzo attraverso `testing`: il suo contenuto non cambia. ✅

## 3. Far divergere due branch e vederlo nel grafo

```bash
echo "tre" > a.txt; git add a.txt; git commit -m "terzo"        # su testing
git switch main
echo "cambiato" > b.txt; git add b.txt; git commit -m "quarto"  # su main
git log --oneline --graph --all
git merge-base main testing
```

Due branch divergono quando ognuno ha almeno un commit che l'altro non ha.

> **D16.** Il quarto commit è su `main`, dopo il terzo su `testing`. Qual è il suo `parent`, e qual è l'antenato comune dei due branch?
> **R.** Il secondo commit, in tutti e due i casi. ✅ al primo colpo: ieri e stamattina l'antenato comune mi sfuggiva

## 4. Due merge senza conflitto

| | Antenato (`secondo`) | `main` (`quarto`) | `testing` (`terzo`) |
|---|---|---|---|
| `a.txt` | `due` | `due` | `tre` |
| `b.txt` | `fisso` | `cambiato` | `fisso` |

> **D17.** Su `main`, cosa contengono `a.txt` e `b.txt` dopo `git merge testing`?
> **R.** `tre` e `cambiato`, senza conflitto. Per `b.txt` avevo detto conflitto, leggendo male la tabella: l'ha cambiato solo `main`. Per `a.txt` avevo detto «la versione aggiornata»: non conta quale è più recente, ma chi ha cambiato il file rispetto all'antenato. ✅ al secondo tentativo

Nessuno dei quattro commit contiene `tre` e `cambiato` insieme, quindi il merge a tre vie crea un commit nuovo, il **commit di merge**.

> **D18.** Quale o quali `parent` ha il commit di merge?
> **R.** Avevo detto l'antenato comune: no, quello serve solo a calcolare il risultato. Ne ha due, il quarto e il terzo, altrimenti uno dei due rami sparirebbe dalla storia. Il primo `parent` è quello del branch su cui ero. ✅ con un indizio

```text
*   326e466 (HEAD -> main) Merge branch 'testing'
|\
| * bf0d122 (testing) terzo
* | 475930b quarto
|/
* a66a979 secondo
* 75fc008 primo,
```

`ort` è l'algoritmo che esegue il merge a tre vie: *Ostensibly Recursive's Twin*, «il presunto gemello di *recursive*», quello che ha sostituito come predefinito (Git 2.34).

> **D19.** Dopo `git merge testing` lanciato da `main`, quale branch si è spostato?
> **R.** `main`, perché il merge scrive sul branch corrente; `testing` resta sul terzo commit. ✅

> **D20.** Dopo il merge, `testing` ha qualche commit che `main` non ha?
> **R.** Avevo detto `terzo`, «mai entrato in `main`»: no, ci è entrato con il merge. Un commit appartiene a un branch se ci si arriva risalendo i `parent`, non se è stato creato lì. Da `main` si raggiungono tutti e cinque, da `testing` solo `terzo`, `secondo` e `primo`. ✅ con un indizio

> **D21.** Da `testing`, `git merge main` crea un commit nuovo? Dove finisce `testing`?
> **R.** Non lo sapevo, spiegazione chiesta. Nessun commit nuovo: l'antenato comune è `terzo`, cioè proprio il commit su cui sta `testing`, quindi da quel lato non c'è niente da unire. Git scrive in `refs/heads/testing` l'hash di `main`: è un *fast-forward*. ❌

| | Fast-forward | A tre vie |
|---|---|---|
| Quando | il branch corrente non ha commit propri: è lui stesso l'antenato comune | i branch divergono |
| Commit nuovo | no | sì, con due `parent` |
| Conflitto possibile | no | sì |

```bash
git switch testing
git merge main     # Updating bf0d122..326e466, Fast-forward
```

> **D22.** Da cosa si capisce che è stato un fast-forward?
> **R.** Il messaggio dice `Fast-forward` e nel grafo non c'è nessun commit nuovo: `testing` e `main` stanno sullo stesso. ✅

## 5. Un conflitto

> **D23.** Con `main` e `testing` sullo stesso commit, cosa serve perché il merge finisca in conflitto?
> **R.** Un commit su ciascun branch che cambia lo stesso file in modo diverso. ✅ Da aggiungere: la stessa parte del file; in punti ben separati Git unisce le due modifiche da solo.

```text
CONFLICT (content): Merge conflict in a.txt
Automatic merge failed; fix conflicts and then commit the result.
```

Durante il conflitto l'`index` (`git ls-files --stage`) conserva tre versioni di `a.txt`: stage 1 l'antenato, 2 il branch corrente (*ours*), 3 il branch che si unisce (*theirs*). Un file senza conflitto ha stage 0.

> **D24.** Quando Git si ferma per il conflitto, il commit di merge esiste già?
> **R.** No, va ancora fatto, ed è quello che chiude il merge: lo dice `git status` con `(fix conflicts and run "git commit")`. ✅

> **D25.** Quali passi portano dal conflitto al merge chiuso, e cosa contiene `a.txt` quando lo salvo?
> **R.** Modifico il file, `git add`, `git commit`. Nel file resta solo il contenuto finale, `da main e da testing`: via tutti e tre i marcatori. ✅ Meglio `git add a.txt` di `git add .`, che dichiara risolti tutti i file insieme.

```bash
vim a.txt                # solo il contenuto finale, senza marcatori
git add a.txt            # dichiara il file risolto: torna a stage 0
git commit -m "settimo"  # crea il commit di merge
```

`git merge --abort` annulla il merge e torna a com'era prima.

Per far vincere un lato senza risolvere a mano: [[git-strategie-merge|Strategie di merge]]. Per togliere un file da tutti i commit: [[git-riscrivere-storia|Riscrivere la storia]].

> **D26.** Chiuso il merge, su quale commit sono `main` e `testing`?
> **R.** `main` su `settimo`, che ha per `parent` `sesto` e `quinto`; `testing` resta su `quinto`. ✅ verificato

## Sintesi

- Un commit è un'istantanea di tutti i file tracciati; un file non cambiato riusa lo stesso blob, perché ha lo stesso hash.
- Un branch è un riferimento a un solo commit; `HEAD` indica il branch corrente. La storia si ottiene risalendo i `parent`.
- Il merge confronta i due ultimi commit con l'antenato comune: conta chi ha cambiato rispetto a lui.
- Se il branch corrente non ha commit propri, il merge è un fast-forward: si sposta solo il puntatore. Se i branch divergono, nasce un commit con due genitori.
- C'è conflitto quando i due lati cambiano la stessa parte in modo diverso. Si scrive il contenuto finale senza marcatori, poi `git add` e `git commit`.

**Lezione conclusa il 2026-12-23.** Da fare: rifare il conflitto da solo in un repository nuovo, per l'esercizio 1.
