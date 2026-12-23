---
tags:
  - lezione
  - scripting
aliases:
  - Scripting 25 — Processi dal vivo
---
# Scripting 25 — Processi dal vivo

Lezione extra su **`top`** e **`jobs`**, con `ps` come termine di paragone. `ps` scatta una fotografia, `top` continua a guardare, `jobs` conosce solo ciò che hai lanciato tu da quella shell. Riferimenti: [[gestione-processi|Gestione dei processi]], [[nice-renice|nice e renice]], `man top`, `help jobs`.

Il problema 0 è un giro rapido dei comandi e si può fare subito. Gli altri chiedono la lezione 02.

```sh
./prepara.sh 25 && cd palestra/l25
```

## La mappa

| # | Problema | Stato |
|---|---|---|
| 0 | Giro rapido — previsioni su `jobs` e `top` | ⏳ |
| 1 | `perche-lenta.sh` — processore o disco? | — |
| 2 | `chi-scalda.sh` — chi consuma adesso | — |
| 3 | `conta-lavori.sh` — posso chiudere il terminale? | — |

---

## Problema 0 — Giro rapido

**Situazione.** Sei collegato a un server con un solo terminale. Un comando lungo lo tiene occupato, e la macchina sembra lenta. Devi sapere chi gira, per conto di chi, e come riprendere il controllo.

> [!info] Il contesto
> **Lo scenario.** Su un server senza grafica il terminale è la tua unica finestra. Chi lo blocca con un comando lungo apre un secondo collegamento; chi conosce i lavori della shell non ne ha bisogno.
> - **Lavoro** (in inglese *job*): una riga di comando che la shell sta seguendo, anche se è fatta di più processi. La shell gli dà un numero suo, diverso dal PID.
> - **Primo piano** e **sottofondo** (*foreground*, *background*): chi ha in mano la tastiera e chi lavora senza.
> - **Carico** (in inglese *load*): quanti processi, in media, stanno lavorando o aspettano di poterlo fare.
>
> **Perché conta.** Un lavoro dimenticato in pausa tiene occupati file e memoria, e un collegamento chiuso troppo presto può ucciderlo a metà.

**Compito, prima parte.** Per ogni riga scrivi **prima** cosa stampa, poi lanciala. Vanno lanciate in ordine, nella stessa shell.

```sh
sleep 300 &
sleep 400 &
jobs
jobs -l
bash -c jobs
fg %1                # poi premi Ctrl+Z
jobs
bg
jobs
kill %2
jobs
sleep 500            # poi premi Ctrl+Z
exit                 # una volta sola: cosa risponde la shell?
jobs
```

Alla fine chiudi ciò che resta, usando i numeri che vedi.

**Compito, seconda parte.** Accendi un processo che consuma processore, poi apri `top`:

```sh
while :; do :; done &
top
```

Rispondi guardando lo schermo. Il tasto `h` apre l'aiuto.

1. Cosa sono i tre numeri dopo `load average`? Quale dei tre si muove per primo?
2. Quanti core ha la macchina? Con un core solo, un carico di 1 è tanto o poco?
3. Nella riga `%Cpu(s)`, quale voce è salita e quale è scesa? Cosa vogliono dire `us`, `sy`, `id` e `wa`?
4. Come ordini per memoria, e come torni al processore? Come mostri solo i tuoi processi?
5. Come fai terminare il processo senza uscire da `top`?

Infine confronta i due punti di vista. Prevedi se il numero `%CPU` sarà uguale:

```sh
while :; do :; done &
sleep 20; kill -STOP $!; sleep 20
ps -o pid,stat,pcpu,comm -p $!
top -b -n 1 -p $!
kill -KILL $!
```

**Verifica.** Si controlla a mano, con Claude.

**Dopo.** Perché `bash -c jobs` non stampa niente? Cosa succede a un lavoro in sottofondo quando chiudi il terminale, e cosa cambia con `disown`? Cosa vuol dire il `+` accanto a un lavoro?

---

## Problema 1 — `perche-lenta.sh`

**Situazione.** «Il server è lento.» Può voler dire due cose opposte: il processore non basta, oppure il processore non ha niente da fare perché tutti aspettano il disco. La cura è diversa, e vuoi che lo script dica quale.

> [!info] Il contesto
> **Lo scenario.** Gli utenti segnalano lentezza e qualcuno propone di comprare un server con più processori. Prima di spendere, il sistemista controlla che cosa manca davvero.
> - **Collo di bottiglia**: la risorsa più lenta, che decide la velocità di tutto il resto. Migliorare le altre non serve.
> - **Attesa di I/O** (*Input/Output*, in `top` la voce `wa`, da *wait*): il tempo in cui il processore è fermo mentre qualcuno aspetta una lettura o una scrittura.
> - **Core**: ciascuna delle unità di calcolo. Un carico di 4 occupa del tutto una macchina con quattro core, e appena un quarto di una con sedici.
>
> **Perché conta.** Aggiungere processori a una macchina che aspetta il disco non cambia niente. E un carico «alto» non dice nulla finché non sai quanti core ci sono.

**Compito.** `LC_ALL=C top -b -n 2 | ./perche-lenta.sh CORE` legge da stdin e stampa una riga:

```text
STATO - carico C su CORE core, libera L%, attesa A%
```

- `C` è il carico dell'ultimo minuto, come lo scrive `top`. `L` e `A` sono le percentuali di processore libero e in attesa, senza decimali: 6.2 diventa 6.
- Se l'input contiene più schermate, vale **l'ultima**.

| Stato | Quando | Codice |
|---|---|---|
| `DISCO` | L'attesa è almeno 20 | 2 |
| `CPU` | Altrimenti, il libero è sotto 10 **e** il carico è almeno `CORE` | 1 |
| `OK` | Negli altri casi | 0 |
| niente su stdout | Input che non è quello di `top`, `CORE` mancante o non intero positivo | 3 |

```sh
./perche-lenta.sh 4 < dati/top-calcolo.txt
```

```text
CPU - carico 10.35 su 4 core, libera 0%, attesa 0%
```

**Verifica.** `../../verifica.sh 25 1`. Poi provalo dal vivo, con `$(nproc)` come argomento.

> [!question]- Indizio 1
> Metti una accanto all'altra le prime righe dei tre file in `dati/`. Il carico è sempre alla stessa parola? Cosa c'è invece di fisso subito prima?

> [!question]- Indizio 2
> Guarda la riga `%Cpu(s)` in fondo a `dati/top-calma.txt`, e lo spazio prima di ogni numero. Ce n'è uno dappertutto? Cosa succede a chi conta i campi separati da spazi?

> [!question]- Indizio 3
> Il confronto fra 10 e 9 dà il risultato che ti aspetti? Hai già incontrato questa trappola nella lezione 02, con le soglie del disco.

**Dopo.** Perché hai potuto buttare i decimali senza sbagliare nessun confronto? Come può il carico essere alto con il processore libero? Cerca lo stato `D` in `man ps`. Lancia `top -b -n 1` senza `LC_ALL=C`: cosa succede al tuo script, e perché?

---

## Problema 2 — `chi-scalda.sh`

**Situazione.** Le ventole partono. Un collega ti passa la sua riga per trovare il colpevole, ma in cima compare sempre un programma che ha lavorato stamattina e ora non fa niente.

> [!info] Il contesto
> **Lo scenario.** Un processo fuori controllo occupa un core intero, e gli altri rallentano. Va trovato mentre succede, spesso da uno script che registra i colpevoli per chi guarderà domani.
> - **Media dalla nascita**: il tempo di processore usato diviso per l'età del processo. Descrive una storia, non un momento.
> - **Campione** (in inglese *sample*): una misura presa in un intervallo breve. Per sapere quanto si consuma adesso servono due letture e una differenza.
>
> **Perché conta.** Chi guarda la media dalla nascita ferma il processo sbagliato: un servizio importante che ha finito il suo lavoro, mentre il colpevole, appena partito, resta in fondo all'elenco.

**Compito.** `./chi-scalda.sh [N]` stampa gli `N` processi (3 se manca) che stanno consumando più processore **adesso**, dal più alto, uno per riga e senza intestazioni:

```text
98.0 4530 calcolo-fatture
1.0 22 kworker/0:1
0.0 1 systemd
```

- Le colonne sono percentuale, PID e nome, separate da uno spazio. Il nome non è accorciato.
- La percentuale ha sempre il punto, anche in una sessione in italiano.
- `N` non intero positivo: codice 2.

**Verifica.** `../../verifica.sh 25 2`. Il correttore accende due processi: uno ha già lavorato e ora dorme, l'altro ha appena iniziato.

> [!question]- Indizio 1
> Nel giro rapido hai misurato lo stesso processo con due comandi. Quale dei due parlava del presente? Cosa dice `man ps` della colonna `%CPU`?

> [!question]- Indizio 2
> Un programma a tutto schermo può scrivere in una pipe? Nel problema 1 hai usato due opzioni di `top` già pronte: cosa fanno, in `man top`? Quanto tempo passa fra una schermata e l'altra, e come lo accorci?

> [!question]- Indizio 3
> Alcuni nomi finiscono con `+`. Quanto è larga una riga quando non c'è un terminale? `man top`, opzione `-w`.

> [!question]- Indizio 4
> Chi decide se il separatore dei decimali è il punto o la virgola? Come cambi quella scelta per un solo comando, senza toccare il resto dello script?

**Dopo.** Può un processo superare il 100%? Cosa fa il tasto `I` in `top`? Da dove prendono i numeri `ps` e `top`? Guarda i campi 14 e 15 di `/proc/PID/stat` in `man 5 proc`. Il tuo script compare nel suo stesso elenco?

---

## Problema 3 — `conta-lavori.sh`

**Situazione.** Hai lanciato due copie in sottofondo e messo in pausa un editor. A fine giornata vuoi chiudere il terminale solo se non c'è niente in sospeso, con una riga da ricordare: `source conta-lavori.sh && exit`.

> [!info] Il contesto
> **Lo scenario.** Chi lavora tutto il giorno nello stesso collegamento accumula lavori: una copia lunga, un file aperto e messo da parte, una ricerca dimenticata.
> - **In sospeso**: un lavoro che gira ancora, oppure uno fermo che aspetta di essere ripreso.
> - **`source`** (inglese, «sorgente»): fa leggere un file alla shell in cui sei, invece di avviarne un'altra.
>
> **Perché conta.** Un editor in pausa può avere modifiche non salvate, e una copia interrotta lascia un file a metà che sembra intero.

**Compito.** `source conta-lavori.sh` stampa quanti lavori della tua shell girano e quanti sono fermi. Quelli già finiti non contano.

```text
in corso: 2
fermi: 1
```

- Codice 0 se non c'è niente in sospeso, altrimenti 1.
- Non chiude la shell che lo legge e non le lascia niente: né variabili, né funzioni, né opzioni cambiate.
- Funziona con qualsiasi comando in sottofondo, anche scritto su più righe, e in qualsiasi lingua.
- Lanciato con `./conta-lavori.sh` non può funzionare: lo spiega su stderr, non stampa altro ed esce con 2.

**Verifica.** `../../verifica.sh 25 3`

> [!question]- Indizio 1
> Nel giro rapido, `bash -c jobs` non stampava niente. Chi è il proprietario dell'elenco dei lavori? Cosa cambia fra `./script` e `source script`?

> [!question]- Indizio 2
> Prova `jobs` con un ciclo `while` in sottofondo, scritto su più righe. Quante righe occupa? Poi lancia `sleep 100; echo Running` in sottofondo fra graffe. Contare righe o cercare parole regge? `help jobs`: quali opzioni scelgono i lavori, e quale stampa una riga per ciascuno?

> [!question]- Indizio 3
> Cosa fa `exit` in un file letto con `source`? Quale comando interno torna a chi ha letto il file? `help return`.

> [!question]- Indizio 4
> Come fa un file a sapere se è stato letto o lanciato? Stampa `$0` nei due casi, e accanto `${BASH_SOURCE[0]}`: cerca quel nome in `man bash`.

**Dopo.** Perché `exit` da solo, con un lavoro fermo, ti avvisa la prima volta e chiude la seconda? Cosa succede ai lavori in corso? Cerca `huponexit` e `disown` in `man bash`. Quando useresti `tmux` al posto dei lavori?

---

## Diario

Domande numerate, risposte e correzioni di questa lezione.

### Problema 0 — Giro rapido (2026-12-03, sospeso)

> **D1.** Cosa stampano `sleep 300 &` e `sleep 400 &`?
> **R.** Previsto: nulla. La shell scrive il numero del lavoro fra parentesi quadre e il PID. Il primo vale solo in quella shell, il secondo per tutta la macchina. ❌ corretta guardando l'output.

> **D2.** Perché `bash -c jobs` non stampa niente?
> **R.** È un'altra shell, con un elenco suo, vuoto. ✅

> **D3.** Cosa aggiunge `jobs -l`?
> **R.** Il PID. ✅

> **D4.** Cosa fa Ctrl+Z al lavoro in primo piano?
> **R.** Previsto: lo termina. Lo ferma: `jobs` dice «Fermato» e `ps` mostra `T`, *stopped by job control signal*. Il processo esiste ancora. ❌ corretta con `jobs -l`, `ps` e `man ps`.

> **D5.** Perché `sleep 400`, ripreso con `bg`, risulta subito «Completato»?
> **R.** Il tempo continua a scorrere anche da fermo: la scadenza era già passata. ✅

**Da riprendere:** il significato di `+` e `-` (ipotesi «ultimo e penultimo», smentita in parte: il `+` era sul lavoro 2, lanciato prima del 3), poi `kill %N`, `exit` con un lavoro fermo e la seconda parte su `top`.

## Sintesi

Da scrivere a lezione finita, con le tue parole.

---

↑ [[scripting/00-percorso|Il percorso]] · → [[26-memoria-dischi|Lezione 26]]
