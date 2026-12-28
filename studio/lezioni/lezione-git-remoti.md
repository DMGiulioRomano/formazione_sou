---
tags:
  - lezione
  - git
aliases:
  - Lezione — Git, i remoti
---
# Lezione — Git, i remoti

Prepara l'esercizio 5 di [Git track extra](../../esercizi/track-extra/git/README.md): due remoti, pull e push verso ciascuno, un conflitto, il mirroring. Riparte da [[lezione-git-branch-merge|Git, branch e merge]] e dagli esercizi 1-4.

Si lavora in `lab-rocky`, in una cartella di prova: i remoti sono altre cartelle della stessa VM, senza GitHub. L'esercizio poi lo rifaccio da solo, in repository nuovi.

## Da dove parto

| So già | Mi serve qui per |
|---|---|
| Un branch è un riferimento, un file con l'hash di un commit | capire come Git ricorda i branch di un altro repository |
| Un commit appartiene a un branch se ci si arriva risalendo i `parent` | sapere quali commit mancano da una parte e dall'altra |
| Fast-forward e merge a tre vie | capire quando un push passa e cosa fa un pull |
| Il conflitto e come si chiude | risolvere quello fra due remoti |
| Riscrivere la storia cambia gli hash | capire perché certi push vengono rifiutati |

## La mappa

| # | Passo | Stato |
|---|---|---|
| 1 | Che cos'è un remoto e dove è scritto | ✅ |
| 2 | Il repository che riceve: com'è fatto | ✅ |
| 3 | `fetch`: cosa arriva e dove finisce | ✅ |
| 4 | `push`: quando passa e quando viene rifiutato | ✅ |
| 5 | `pull` e il branch *upstream* | ✅ |
| 6 | Due remoti nello stesso repository | ✅ |
| 7 | Un conflitto che arriva da un remoto | ✅ |
| 8 | Il mirroring: cosa copia e cosa cancella | ✅ |

## 1. Che cos'è un remoto e dove è scritto

Un **remoto** è un altro repository, completo, con cui il mio può scambiare commit. «Lontano» vuol dire solo diverso dal mio: può stare su GitHub o in un'altra cartella. I due si parlano solo quando lancio un comando.

> **D1.** Come fa Git a sapere dove mandare i commit con `git push`?
> **R.** Avevo detto un riferimento, in `refs`: no. Un riferimento contiene solo l'hash di un commit, cioè dice quale commit, non dove si trova un altro repository. Serve un indirizzo (URL o percorso). ✅ con un indizio

> **D2.** In quale file di `.git` sta l'indirizzo?
> **R.** In `config`: è un'impostazione di questo repository. Da correggere: è un file, non una cartella. ✅

`config` è diviso in sezioni (`[core]`) con righe `chiave = valore`; il nome completo di un'impostazione è `sezione.chiave`, come `core.bare`.

> **D3.** Con due remoti, che cosa serve oltre all'indirizzo?
> **R.** Un nome per ciascuno, per richiamarlo nei comandi. ✅ `origin` è solo il nome che dà `git clone`.

> **D4.** `git remote add` con l'indirizzo di una cartella che non esiste dà errore?
> **R.** No, perché scrive solo nel file di configurazione; al massimo l'errore lo dà il push. ✅

```bash
git remote add ufficio /home/remoto/lezione-remoti/ufficio
git remote -v             # nomi e indirizzi, uno per fetch e uno per push
git push ufficio master   # fallisce: does not appear to be a git repository
```

Verificato: in `config` nasce la sezione `[remote "ufficio"]` con `url` e `fetch`, senza errori; l'errore arriva con il push, quando i due repository si devono parlare.

## 2. Il repository che riceve: com'è fatto

> **D5.** Un repository è fatto di `.git` e working tree. Quale parte serve a chi riceve soltanto?
> **R.** `.git`: commit, tree e blob sono lì, la working tree è solo una copia estratta per lavorarci. ✅

Un repository senza working tree è **bare** («spoglio»). Se non lo è, Git rifiuta il push sul branch dove si trova `HEAD`: il branch si sposterebbe e i file estratti resterebbero vecchi.

> **D6.** Che cosa si vede con `ls -F` dentro un repository bare?
> **R.** Avevo detto `.git`: no, direttamente il suo contenuto (`HEAD`, `config`, `objects/`, `refs/`), perché non ci sono file di lavoro da tenere separati. ✅ con un indizio

> **D7.** Che cosa compare in `ufficio` dopo il push di `master`, con un commit e un file?
> **R.** In `refs` il branch `master`; in `objects` il blob di `a.txt`, il tree e il commit. ✅

```bash
git init --bare /home/remoto/lezione-remoti/ufficio
git push ufficio master
```

> **D8.** I due file `refs/heads/master`, in `casa` e in `ufficio`, contengono lo stesso hash?
> **R.** Sì. ✅ L'hash è calcolato dal contenuto del commit, e il push copia l'oggetto senza cambiarlo.

Verificato: in `ufficio` tre oggetti e `refs/heads/master`, con lo stesso hash di `casa`. Il push copia gli oggetti che all'altro mancano, poi scrive il riferimento nel repository remoto. In `master -> master` il primo è il branch locale, il secondo quello remoto.

## 3. `fetch`: cosa arriva e dove finisce

Dopo il push in `casa` c'è `.git/refs/remotes/ufficio/master`: è un **remote-tracking branch**, la memoria di dov'era il `master` di `ufficio` l'ultima volta che i due si sono parlati. Lo sposta Git, non io, e può essere vecchio.

> **D9.** Un secondo commit in `casa` senza push: dove stanno `master`, `ufficio/master` e il `master` di `ufficio`?
> **R.** `master` su `secondo`; gli altri due restano su `primo`. ✅

Un collega clona `ufficio`, fa `terzo` e lo pubblica; in `casa` lancio `git fetch ufficio`:

```text
                 ufficio (bare)
                 primo ── secondo ── terzo
                                     master
casa  (remoto "ufficio")             collega  (remoto "origin")
primo ── secondo ── terzo            primo ── secondo ── terzo
            ▲         ▲                                    ▲
         master   ufficio/master                 master, origin/master
```

`git clone` vuole un indirizzo: `git clone ufficio collega` funziona perché `ufficio` è il percorso relativo della cartella, non il nome del remoto. Quello esiste solo nel `config` di `casa`; in `collega` il remoto si chiama `origin`.

**`fetch`** («andare a prendere») scarica gli oggetti che mancano e sposta `ufficio/master`. Non tocca il mio branch né i miei file.

> **D10.** Dopo il fetch, come porto `terzo` nel mio `master`, e nasce un commit nuovo?
> **R.** È un fast-forward, nessun commit nuovo. ✅ Il comando più diretto è `git merge ufficio/master`; avevo detto `git rebase`, che qui dà lo stesso risultato ma con i branch divergenti riscrive i miei commit.

> **D11.** Senza rete, funzionano `git merge ufficio/master` e `git fetch ufficio`?
> **R.** Il merge sì, perché `terzo` è già stato scaricato; il fetch no. ✅

## 4. `push`: quando passa e quando viene rifiutato

> **D12.** Il collega ha pubblicato `quarto`; io, senza fetch, ho fatto `quinto` (`parent`: `terzo`) e lancio il push. Che cosa succede?
> **R.** Non può accettare: serve un commit di merge con due genitori. ✅ Da aggiungere: il merge non lo fa `ufficio`, lo faccio io in `casa`; `ufficio` rifiuta e basta. Se accettasse, `quarto` non sarebbe più raggiungibile da `master`.

Regola: un push passa solo se per il branch remoto è un **fast-forward**, cioè se il mio commit ha fra gli antenati quello su cui sta il branch remoto.

```text
 ! [rejected]        master -> master (fetch first)
```

> **D13.** Quali comandi servono perché il push passi?
> **R.** Avevo detto pull e poi push: giusto. Pull è una scorciatoia per due comandi; avevo detto fetch e rebase, ma di base sono **fetch e merge** (`git pull --rebase` fa l'altra coppia). ✅ con un indizio

| | Con i branch divergenti |
|---|---|
| merge | un commit nuovo con due `parent`; i miei commit restano com'erano |
| rebase | i miei commit riscritti sopra quelli del remoto, con altri hash; solo su commit non ancora pubblicati |

```bash
git fetch ufficio
git merge ufficio/master   # nessun conflitto: quarto tocca b.txt, quinto c.txt
git push ufficio master    # ora passa: 13cac4c..8f6f989
```

## 5. `pull` e il branch *upstream*

> **D14.** Quale sezione ha il `config` di `collega` e quello di `casa` no?
> **R.** `[branch "master"]`, con `remote = origin` e `merge = refs/heads/master`. L'ha scritta `git clone`. ✅

È l'**upstream** («a monte») di `master`: il branch remoto collegato a quello locale. Con l'upstream basta `git pull`; senza, si scrive `git pull ufficio master`. Si imposta con `git push -u ufficio master`. Un branch ha un solo upstream: con due remoti, l'altro va sempre nominato.

Verificato: `git pull` in `collega` è un fast-forward da `quarto` al commit di merge, senza commit nuovi, perché il collega non aveva commit propri.

## 6. Due remoti nello stesso repository

> **D15.** Quali comandi servono per avere un secondo remoto, `riserva`, e pubblicarci `master`?
> **R.** Scritti da me, uno alla volta: ✅

```bash
git init --bare /home/remoto/lezione-remoti/riserva
git remote add riserva /home/remoto/lezione-remoti/riserva   # dentro casa
git push riserva master
```

Verificato: nel log compare `riserva/master` accanto a `ufficio/master`, tutti su `8f6f989`. Ogni remoto ha la sua memoria, e un push ne aggiorna una sola. I due remoti non si conoscono: li tiene insieme solo il `config` di `casa`.

## 7. Un conflitto che arriva da un remoto

> **D16.** Che cos'è `ufficio/HEAD` nel log? (domanda mia)
> **R.** La memoria del branch predefinito di `ufficio`: un riferimento simbolico a `ufficio/master`. Lo scrive il fetch (o il clone), non il push: per questo `riserva/HEAD` non c'è.

> **D17.** Come faccio ad avere un conflitto su `a.txt` con `git pull ufficio master`?
> **R.** Una modifica in `casa` e una diversa del collega, pubblicata su `ufficio`. ✅ Da aggiungere: vanno committate, e quella di `casa` va pubblicata solo su `riserva`, così i due remoti hanno il file differente.

```bash
git pull --no-rebase ufficio master   # --no-rebase: con i branch divergenti Git vuole la scelta
```

Il pull fa prima il fetch, che riesce, poi il merge, che si ferma: il conflitto è un merge locale come gli altri. Sotto `=======` c'è un hash e non il nome del branch, perché `pull` unisce `FETCH_HEAD`, il riferimento temporaneo a ciò che ha appena scaricato.

```text
          5a6f54f   master (casa)
          /      \
   4ff057b        32f8c53
   riserva/master ufficio/master
```

> **D18.** Chiuso il merge, perché passano i push verso tutti e due i remoti?
> **R.** Il commit di merge `5a6f54f` unisce `32f8c53` e `4ff057b`, cioè proprio i commit su cui stanno i due remoti. ✅ Per ciascuno è un fast-forward.

Errore di copia utile: con parole in più dopo `git push origin master`, Git le prende per altri branch da inviare e non invia niente. Quella parte del comando è il **refspec**.

## 8. Il mirroring: cosa copia e cosa cancella

> **D19.** Con un branch `prova` e un tag `v1` in `casa`, `git push riserva master` li porta su `riserva`?
> **R.** No, perché sto inviando `master`. ✅ Vale anche per il tag.

Il **refspec** per intero è `quale, da me:dove, là`, per esempio `master:vecchio`. La riga `fetch = +refs/heads/*:refs/remotes/ufficio/*` del `config` si legge allo stesso modo.

*Mirror* vuol dire «specchio»: B diventa uguale ad A, con **tutto ciò che sta sotto `refs/`**.

> **D20.** Se faccio il mirror da `casa`, che cosa finisce in `riserva` che non dovrebbe?
> **R.** I `refs/remotes`, la memoria privata di `casa`. ✅ Per questo si passa da una copia di A fatta apposta.

```text
          1. clone --mirror                2. push --mirror
ufficio  ───────────────────> specchio.git ───────────────────> riserva
   A                          copia di A, bare                     B
```

```bash
git clone --mirror ufficio specchio.git
git -C specchio.git push --mirror /home/remoto/lezione-remoti/riserva
```

> **D21.** In `riserva` c'è un branch `vecchio` che in `ufficio` non esiste. Che fine fa con lo specchio?
> **R.** Non deve esserci più: B diventa uguale ad A, quindi viene cancellato. ✅

Verificato: nel push `[deleted] vecchio`, `[new branch] prova`, `[new tag] v1`; `master` non compare perché era già uguale.

> **D22.** Se in `riserva` `master` ha un commit che in `ufficio` non c'è, dove sta dopo lo specchio?
> **R.** Sullo stesso commit di A. ✅ Quindi il commit in più esce dal branch: `--mirror` forza l'aggiornamento (`forced update`) invece di rifiutarlo come un push normale.

I comandi in breve: [[git-remoti|Remoti in Git]].

## Sintesi

- Un remoto è un nome associato a un indirizzo, in `.git/config`. Chi riceve soltanto è un repository bare.
- `ufficio/master` è la memoria del branch remoto: la aggiornano fetch e push, e può essere vecchia.
- `fetch` scarica e aggiorna la memoria, senza toccare branch e file; `pull` è fetch più merge.
- Il push passa solo se è un fast-forward. Se viene rifiutato: ricevo, unisco, invio.
- Con due remoti ogni push ne aggiorna uno solo. Il conflitto nasce in locale, durante il merge del pull.
- Il mirroring rende B uguale ad A: aggiunge, cancella e forza.

**Lezione conclusa il 2026-12-28.** Lo stesso giorno ho svolto l'esercizio 5.
