---
tags:
  - lezione
  - scripting
aliases:
  - Scripting 02 — Decidere
---
# Scripting 02 — Decidere

Uno script che non decide è solo una lista di comandi. In shell ogni decisione si basa su una cosa sola: il codice di uscita di un comando.

```sh
./prepara.sh 02 && cd palestra/l02
```

## La mappa

| # | Problema | Stato |
|---|---|---|
| 0 | Previsioni — i test che sembrano giusti | ✅ |
| 1 | `utente-esiste.sh` — una domanda con risposta sì o no | ✅ |
| 2 | `soglia-disco.sh` — l'allarme del disco pieno | ✅ |
| 3 | `estrai.sh` — scegliere in base al nome | ✅ |

---

## Problema 0 — Previsioni

**Situazione.** Un `if` sbagliato non dà quasi mai errore: prende la strada sbagliata in silenzio.

> [!info] Il contesto
> **Lo scenario.** Gli script di manutenzione decidono da soli: cancellare o no, avvisare o no, procedere o fermarsi. Nessuno li guarda mentre lo fanno.
> - **Condizione**: la domanda da cui dipende la scelta. In shell la risposta è sempre «riuscito» o «non riuscito».
> - **Ramo** (in inglese *branch*): ciascuna delle strade che lo script può prendere dopo la domanda.
>
> **Perché conta.** Una condizione scritta male non dà errori: fa prendere sempre la stessa strada. Lo scopri quando la pulizia ha cancellato ciò che doveva tenere.

**Compito.** Per ogni riga scrivi **prima** cosa stampa e perché, poi lanciala. `vuota` non è mai stata assegnata.

```sh
x=; [ $x = ciao ] && echo si
x=; [ "$x" = ciao ] || echo no
[ -n $vuota ] && echo pieno
[ -n "$vuota" ] || echo vuoto
[ 10 -lt 9 ]; echo $?
[ 10 \< 9 ]; echo $?
[[ 10 < 9 ]]; echo $?
[ 010 -eq 8 ]; echo $?
(( 010 == 8 )); echo $?
f=mario.txt; [[ $f == *.txt ]] && echo testo
p='*.txt'; [[ $f == $p ]] && echo a; [[ $f == "$p" ]] && echo b
[[ ciao =~ ^c.a ]] && echo regex
[ -f /etc ]; echo $?; [ -d /etc ]; echo $?
true && false || echo terzo
if grep -q root /etc/passwd; then echo trovato; fi
if [ grep -q root /etc/passwd ]; then echo trovato; fi
```

**Verifica.** Si controlla a mano, con Claude.

**Dopo.** `[` è un programma o un comando interno? Guarda `type [` e `ls -l /usr/bin/[`. Perché dentro `[[ ]]` le variabili non vanno per forza fra virgolette, e a destra di `==` invece sì? Cosa fa `true && false || echo terzo`, ed è davvero un `if`?

---

## Problema 1 — `utente-esiste.sh`

**Situazione.** Prima di creare un account o una cartella vuoi sapere se l'utente c'è. La risposta serve ad altri script, quindi non deve stampare nulla: conta il codice di uscita.

> [!info] Il contesto
> **Lo scenario.** Uno script crea gli account per i nuovi assunti, un altro prepara le cartelle condivise, un terzo disattiva chi se ne va. Tutti devono prima sapere se un utente esiste già, e lo chiedono a un piccolo script comune.
> - **Account** (inglese, «conto», come quello in banca): l'identità con cui una persona o un programma entra nel sistema.
> - **`/etc/passwd`**: il file con l'elenco degli utenti, una riga per account. Il nome viene dai primi Unix, quando conteneva anche le password cifrate; oggi stanno in `/etc/shadow`.
> - **Codice di uscita**: il numero da 0 a 255 che un programma lascia a chi l'ha lanciato quando finisce. 0 vuol dire successo.
>
> **Perché conta.** Se il controllo dice «esiste» per un nome solo simile, lo script dei nuovi assunti salta una persona, o tocca l'account di un'altra.

**Compito.** `./utente-esiste.sh NOME [FILE]`. `FILE` ha il formato di `/etc/passwd`, che è anche il valore predefinito.

| Codice | Significato |
|---|---|
| 0 | L'utente esiste |
| 1 | Non esiste |
| 2 | Uso sbagliato (argomento mancante, file illeggibile): spiegazione su stderr, niente su stdout |

`mar` non deve trovare `mario`, `bash` e `1000` non sono nomi, `m.rio` non è `mario`.

**Verifica.** `../../verifica.sh 02 1`

> [!question]- Indizio 1
> Guarda una riga di `dati/passwd`. Su quale pezzo della riga vuoi cercare? Su tutta la riga, cosa può trovare per sbaglio?

> [!question]- Indizio 2
> Se il comando che usi per cercare trova o non trova, quale codice restituisce? Serve davvero confrontare il suo output?

> [!question]- Indizio 3
> `m.rio` trova `mario`: per il tuo comando di ricerca, cosa significa il punto? `man grep`: quali opzioni cambiano *cosa conta come corrispondenza*?

**Dopo.** `/etc/passwd` è l'unica fonte degli utenti di un sistema? Cosa fa `getent passwd`, e perché su una macchina aziendale la tua soluzione potrebbe rispondere in modo sbagliato?

---

## Problema 2 — `soglia-disco.sh`

**Situazione.** Un disco pieno ferma database e log. I sistemi di monitoraggio come Nagios usano una convenzione semplice: una riga di testo per l'umano e il codice per la macchina.

> [!info] Il contesto
> **Lo scenario.** In un centro di calcolo un programma di monitoraggio controlla ogni pochi minuti centinaia di macchine, lanciando piccoli script chiamati *plugin*. Se uno segnala un problema, qualcuno riceve un avviso, anche di notte.
> - **Nagios**: uno dei sistemi di monitoraggio più diffusi, nato nel 1999. Il suo modo di leggere i plugin (codici 0, 1, 2, 3 per OK, WARNING, CRITICAL, UNKNOWN) è stato adottato da quasi tutti gli strumenti venuti dopo.
> - **Mount** (inglese *to mount*, «montare»): la cartella da cui si raggiunge un disco o una partizione, come `/var`.
> - **Soglia** di avviso e soglia critica: le percentuali oltre le quali il problema diventa da guardare, e poi urgente.
>
> **Perché conta.** Un disco pieno ferma un database e fa perdere i log proprio quando servono. Un allarme che sbaglia la soglia sveglia per niente, o tace quando conta.

**Compito.** `df -P | ./soglia-disco.sh AVVISO CRITICO [MOUNT]`. Legge da stdin; il mount predefinito è `/`. Per provare: `./soglia-disco.sh 80 90 /var < dati/df.txt`.

| Uso del disco | Stampa | Codice |
|---|---|---|
| Sotto `AVVISO` | `OK /var 42%` | 0 |
| Da `AVVISO` in su | `WARNING /var 85%` | 1 |
| Da `CRITICO` in su | `CRITICAL /var 96%` | 2 |
| Mount inesistente, soglie non numeriche o mancanti, `AVVISO` ≥ `CRITICO` | spiegazione su stderr | 3 |

**Verifica.** `../../verifica.sh 02 2`

> [!question]- Indizio 1
> Guarda `dati/df.txt`: `/var` e `/var/log` iniziano allo stesso modo. Come distingui una colonna intera da un pezzo di testo?

> [!question]- Indizio 2
> `/boot` è al 9% ma il tuo script grida? Quale ordine usa il confronto che hai scritto, e cosa viene prima fra `"9"` e `"80"` in un dizionario?

> [!question]- Indizio 3
> `85%` non è un numero. Come togli un carattere dalla fine di una variabile senza lanciare altri comandi? Cerca in `man bash` la sezione *Parameter Expansion*.

> [!question]- Indizio 4
> Come riconosci che una stringa è fatta solo di cifre? Cosa accetta `[[ ]]` a destra di `=~`?

**Dopo.** Prova `./soglia-disco.sh 80 90 "/var/log"` e poi un mount con uno spazio nel nome: cosa fa il tuo script? Perché `df -P` e non `df -h`? Cosa fa la `P`?

---

## Problema 3 — `estrai.sh`

**Situazione.** Arrivano archivi in formati diversi e ricordare ogni volta le opzioni è una perdita di tempo. Vuoi un comando solo. Il manuale Rocky elenca i formati nel capitolo sui backup.

> [!info] Il contesto
> **Lo scenario.** Fornitori, colleghi e sistemi di backup mandano pacchetti di file in formati diversi: log da analizzare, programmi da installare, copie da ripristinare.
> - **Archivio**: un file che ne contiene molti, con le loro cartelle, per spostarli come un pezzo solo.
> - **Compressione**: la riscrittura di un file in meno byte, togliendo le ripetizioni. Archivio e compressione sono due cose diverse, e spesso si combinano.
> - **Estensione** (latino *extendere*, «allungare»): la parte finale del nome, dopo il punto. Per Linux è solo una convenzione, non una garanzia.
>
> **Perché conta.** Ricordare a memoria le opzioni giuste per ogni formato porta a estrarre nella cartella sbagliata, o a perdere l'originale che volevi conservare.

**Compito.** `./estrai.sh ARCHIVIO CARTELLA` crea la cartella ed estrae lì dentro.

| Nome              | Azione                                                                        |
| ----------------- | ----------------------------------------------------------------------------- |
| `.tar`            | Estrae                                                                        |
| `.tar.gz`, `.tgz` | Estrae                                                                        |
| `.gz`             | Decomprime nella cartella, togliendo `.gz`, e lascia l'originale al suo posto |

Codici: 1 numero di argomenti sbagliato, 2 formato non supportato, 3 archivio inesistente.

**Verifica.** `../../verifica.sh 02 3`

> [!question]- Indizio 1
> Con una catena di `if` dovresti ripetere molte volte lo stesso test. Il quiz del manuale cita una struttura pensata per scegliere fra tanti valori: quale?

> [!question]- Indizio 2
> `.tar.gz` finisce anche con `.gz`. Se metti le regole in un certo ordine, quale scatta per prima?

> [!question]- Indizio 3
> `gzip` di solito sostituisce il file che gli dai. `man gzip`: c'è un modo per mandare il risultato altrove?

**Dopo.** Il nome di un file garantisce cosa contiene? Prova `file dati/strano.rar`. Come cambierebbe lo script se decidesse guardando il contenuto?

---

## Diario

Domande numerate, risposte e correzioni di questa lezione. Il concetto è in [[condizioni-modelli|Condizioni, modelli e trappole]]; le fonti degli utenti in [[nss-utenti|Da dove vengono gli utenti]].

### Problema 0 — Previsioni

Previste bene: `[ -n "$vuota" ]`, `[ 10 -lt 9 ]`, il glob `*.txt` in `[[ ]]`, la regex `^c.a`, `-f`/`-d` su `/etc`, `true && false || echo terzo`, `if grep -q`.

Errori e cosa me li ha fatti capire:

- `x=; [ $x = ciao ]`: mi aspettavo silenzio, invece «atteso operatore unario». `printf '<%s>\n' [ $x = ciao ]` ha mostrato che `$x` sparisce; il paragrafo *Word Splitting* di `man bash` spiega che gli argomenti nulli impliciti vengono tolti.
- `[ -n $vuota ]` dice «pieno»: resta un solo argomento, `-n`, che è una stringa non vuota.
- `[ 10 \< 9 ]` e `[[ 10 < 9 ]]` danno 0: pensavo che `<` non esistesse in `test` (lo cercavo con la barra). È un confronto lessicografico.
- `[ 010 -eq 8 ]` dà 1: pensavo che `test` leggesse l'ottale, invece legge in decimale. L'ottale è di `(( ))`.
- Riga 11: esito giusto, ma pensavo che le virgolette impedissero «l'espansione dell'asterisco». In `[[ ]]` non c'è espansione dei nomi di file: le virgolette decidono fra modello e stringa letterale. Chiarito con `[[ ciao.txt == $p ]]` contro `"$p"`.
- `if [ grep -q … ]`: pensavo non cambiasse niente. `[` riceve `grep` come stringa e si lamenta di `-q`.

> **D1.** Perché `$x` vuota sparisce e `"$x"` no?
> **R.** Senza virgolette è un argomento nullo implicito, e la divisione in parole lo toglie; fra virgolette diventa un argomento vuoto che resta. ✅

> **D2.** Con `[ = ciao ]`, perché «atteso operatore unario»?
> **R.** `test` sceglie le regole in base al numero di argomenti: con due, il primo deve essere un operatore unario (`-f`, `-n`), e `=` è binario. ✅

> **D3.** Perché `[ -n $vuota ]` dà «pieno»?
> **R.** Resta un solo argomento, `-n`, letto come stringa: non vuota, quindi vero. ✅

> **D4.** Quando vanno le virgolette sulle variabili dentro `[ ]`?
> **R.** Sempre: così ogni variabile resta un argomento e `test` riceve il numero di argomenti previsto. ✅

> **D5.** Perché `10` viene prima di `9`, perché in `[ ]` serve `\<` e in `[[ ]]` no?
> **R.** Confronto lessicografico sul primo carattere. Senza barra `<` è una redirezione dal file `9`; `[[` è una parola riservata, la legge la shell e `<` non è redirezione. ✅

> **D6.** Che numero è `010` per `-eq` e per `(( ))`? Cosa fa `10#`? Perché `(( 08 + 1 ))` fallisce?
> **R.** `-eq` legge in decimale (10), `(( ))` in ottale (8); `10#` forza la base 10. In ottale l'8 non esiste. ✅

> **D7.** Cosa diventa `$p='*.txt'` in `[[ $f == $p ]]` e in `[[ $f == "$p" ]]`?
> **R.** Senza virgolette un modello, fra virgolette una stringa letterale. ❓ → scoperta con un esperimento.

> **D8.** In `if [ grep -q root /etc/passwd ]` cosa esegue `if`?
> **R.** `[`, che riceve `grep -q root /etc/passwd` come stringhe: `grep` non parte. ✅

> **D9.** `[` è un programma o un comando interno? Perché esiste `/usr/bin/[`?
> **R.** È interno; il file serve a chi lancia comandi senza shell, come `find -exec`, che altrimenti fallirebbe. ✅ (con un indizio)

> **D10.** `true && false || echo terzo` è un `if`?
> **R.** No: `||` guarda l'ultimo comando eseguito, quindi se il ramo «sì» fallisce parte anche il «no». ✅

### Problema 1 — `utente-esiste.sh`

Verifica superata (13/13), poi riscritto con `if`/`elif` e un messaggio per ogni causa.

Errori e cosa me li ha fatti capire:

- `${"$1":?…}` dà «sostituzione errata»: dopo `${` va il nome del parametro, non la sua espansione. `echo ${HOME}` contro `echo ${"HOME"}`.
- `${2:=…}` non si può: `:=` assegna, e a un parametro posizionale non si assegna così. Copiato in una variabile; poi visto che `:-` basta.
- `:?` scrive su stderr ma esce con 1, e la tabella vuole 2: il codice lo decide uno `exit` mio.
- `echo … 2>&1` lasciava il messaggio su stdout: sposta il canale 2, che `echo` non usa. Capito con `2> /dev/null` e `> /dev/null`, e la regola «a sinistra il canale che sposti, a destra dove lo mandi».
- Il file illeggibile (`chmod 000`) passava i controlli: mancava la prova sulla leggibilità.
- Il ciclo `while read` con `break`: il `$?` era quello del `while`, cioè dell'ultimo comando del corpo, o 0 se il corpo non gira mai. Con un file vuoto rispondeva «esiste». Sostituito da `grep`, che risponde già con il codice.
- `grep` da solo: `mar` trovava `mario` e `m.rio` trovava `mario`; poi la ricerca per parola si faceva ingannare da `mario.rossi`. Capito con `printf … | grep` e la sezione *Matching Control* di `man grep`.
- `cut … $file` senza virgolette: un percorso con uno spazio diventa due argomenti.
- Prima versione con `if`: `elif [ -f "$file" ]` usciva con 2 proprio sui file buoni. Il ramo parte quando il test riesce, mentre nella catena l'errore stava dopo `||`: il test andava rovesciato.

> **D11.** La stringa vuota è ridondante, se ci sono già `-f` e `-r`?
> **R.** No: `-f` e `-r` guardano il file, non il nome. Senza `-z` lo script senza argomenti esce con 1, non con 2. ❓ → spiegato; il controllo è rimasto.

> **D12.** `&& { … } ||` o `if`?
> **R.** La catena va bene per un controllo su una riga che finisce con `exit`; con rami di più righe si usa `if`, perché `a && b || c` non è un `if`. `case` serve a scegliere fra i valori di una stessa stringa, non a interrogare il file system. (domanda mia) → spiegato.

> **D13.** `/etc/passwd` è l'unica fonte degli utenti? Cosa risponde lo script per un collega con account LDAP?
> **R.** No: `nsswitch.conf` dice di chiedere prima a SSSD (`sss`), poi ai file. Lo script legge solo il file, quindi esce con 1, «non esiste»: un falso negativo, non un errore. Per l'uso reale, `getent passwd`, che per «non trovato» esce con 2. ❓ → spiegato.

### Problema 2 — `soglia-disco.sh`

Verifica superata (14/14), poi pulito con shellcheck e corretto per le soglie con lo zero davanti.

Scomposizione: prima i controlli sugli argomenti (soglia mancante, non numerica, avviso ≥ critico), poi la ricerca del mount nei dati, l'estrazione della percentuale e il confronto.

Errori e cosa me li ha fatti capire:

- Numero o no: `[[ 8a0 == [0-9]* ]]` e `[[ 8a0 =~ [0-9] ]]` riescono entrambi. Con `a8` riesce solo la regex: il modello descrive tutta la stringa ma `*` lascia passare il resto, la regex cerca in un punto qualsiasi. Letta `man 7 regex`.
- Pensavo che `dati/df.txt` fosse l'ultimo argomento: la shell apre il file sullo stdin e toglie `<` dalla riga.
- `grep -Fw /var` trova anche `/var/log`: per `-w` lo `/` non è un carattere di parola (`man grep`, *Matching Control*).
- `grep /log$` trova `/var/log`; `grep '^/var$'` non trova niente, perché `^` lega all'inizio della riga, non della colonna. Il confine a sinistra è lo spazio: `" /var$"`.
- `${percentuale:=tail … | …}` assegna il testo, non esegue: visto con `echo "${x:=date}"`.
- Glossario: pensavo che un parametro fosse «una variabile senza nome», con il modello nome + valore + tipo della programmazione. È il contrario: il parametro è la categoria larga, la variabile un caso. In bash il tipo non c'è, ogni valore è testo. Letta la sezione *PARAMETERS* di `man bash`.

- `val=$(…) echo "$val"` stampa vuoto: con l'assegnazione davanti al comando, `$val` è espansa prima che l'assegnazione avvenga. Risolto separando con `;`.
- «Errore di sintassi vicino a `}`» sparito riscrivendo uno spazio: era uno spazio unificatore (`U+00A0`, byte `c2 a0`), scritto con Option + spazio subito dopo `{` sulla tastiera italiana del Mac. Per bash non è un blank, quindi `{` non era una parola riservata. Visto con `printf '[ ]' | od -An -tx1`.

- `exit 3` dentro `{ }` in una pipe dentro `$( )` non ferma lo script: pipe e command substitution girano in subshell. Visto con `echo ciao | { x=2; }` e `v=$(exit 3); echo $?`.
- Confrontavo l'output catturato con `3`: `$( )` cattura lo stdout, il codice arriva in `$?`, e anche l'assegnazione `v=$(…)` ha quel codice, quindi basta `||` dopo l'assegnazione.
- `< "$riga"` cerca un file con quel nome: `<` vuole un percorso. Per dare un testo come stdin, la here string `<<<` (*REDIRECTION*, *Here Strings*).
- `read` dentro `$( )` perde le variabili nella subshell; con la here string gira nella shell dello script, senza processi.
- `[[ $AVVISO < $CRITICO ]]` è lessicografico: 9 e 10 davano «avviso ≥ critico». Passato a `-lt`.
- `CRITICAL` e `WARNING` andavano su stderr: sono il risultato, non un errore, e con `2> /dev/null` Nagios non li vedrebbe.
- `AVVISO=$1 [ -n "$AVVISO" ]`: terza volta la stessa forma, l'assegnazione davanti al comando.

> **D14.** Che differenza c'è fra parametro, variabile e valore?
> **R.** Il parametro è un contenitore che tiene un valore. Se lo richiami con un nome è una variabile, con un numero è un parametro posizionale, con un simbolo speciale è un parametro speciale. ✅ (al secondo tentativo)

> **D15.** Dopo `x=`, `x` è set, null o unset? Cosa stampano `"${x-vuota}"` e `"${x:-vuota}"`?
> **R.** Set e null; la prima stampa la stringa vuota, la seconda `vuota`: senza `:` si controlla solo unset, con `:` anche null. ✅

Shellcheck e difetti fuori dalle prove:

- Cinque SC2034 (nomi di `read` mai usati) e un SC2162 (`read` senza `-r`). Togliere l'ultimo nome non si può: `read` dà il resto della riga all'ultimo nome, e `percentuale` diventerebbe `42% /var`. Usati `_` come segnaposto (pagina wiki di SC2034). Visto con `read a b <<< "uno due tre quattro"`.
- `-r`: senza, la barra rovesciata fa da escape e sparisce; a fine riga unisce la riga dopo. Provato con `C:\nuova\cartella`.
- Soglia `08`: dentro `[[ ]]` `-lt` valuta in aritmetica, dove lo zero davanti è ottale, e `08` dà errore (`010` varrebbe 8). Scelto di accettarla come 8. Primo tentativo `[10#]$AVVISO`: le quadre del manuale indicano una parte facoltativa, non vanno scritte. Mettere `10#` nell'assegnazione avrebbe fatto fallire la regex della riga 7. Risolto passando a `[ ]`, che legge in decimale, con le variabili fra virgolette (D4).
- Mount `/va.` trovava `/var`: nella regex il punto vale un carattere qualsiasi, come `m.rio` nel problema 1. Provato `grep -F`: rende letterale anche il `$`, e lo script usciva con 3 per ogni mount. Tenuto `grep` con l'ancora e reso letterale il punto con la *Pattern substitution* di *Parameter Expansion* (`//` per tutte le corrispondenze), provata prima con `echo`. Con bash 5.2 la stringa sostitutiva cambia regole: da riprovare.
- `/v[a]r` trova ancora `/var`: il punto non è l'unico carattere speciale delle regex (`man 7 regex`). Limite accettato e scritto in un commento.

> **D16.** Cosa fa lo script con `/var/log`, e con un mount con uno spazio nel nome?
> **R.** `grep` trova la riga, perché il modello è fra virgolette; `read` divide il nome in due parole, ma il mount è l'ultima colonna e finisce tutto nell'ultimo nome. Uno spazio in una colonna precedente farebbe slittare tutto di uno. ✅ (con un esperimento)

> **D17.** Perché `df -P` e non `df -h`?
> **R.** `-h` (*human-readable*) è per le persone; `-P` (POSIX) promette un formato per i programmi: una riga sola per file system, colonne nell'ordine fissato, percentuale come `%d%%`. Nessun a capo dopo nomi lunghi. ✅ (letta la specifica, sezione *STDOUT*)

### Problema 3 — `estrai.sh`

Errori e cosa me li ha fatti capire:

- `${ARCHIVIO%%\.*}.tar` su `dati/pacchetto.tar.gz`: pensavo desse il nome del file senza suffisso, invece la cartella `dati/` resta (`##*/` non c'era) e `%%` taglia dal primo punto. `tar` cercava quindi `dati/pacchetto.tar`, cioè l'originale e non la copia.
- Di nuovo `%%` dopo aver aggiunto la cartella: `${BASE_AR%%\.*}.tar` con la cartella della verifica (`/tmp/tmp.XXXX/…`) dava `/tmp/tmp.tar`. Il primo punto può stare nel percorso, non solo nel nome. Indizio: il nome nel messaggio di errore di `tar`.
- `if [ "$#" != 2 ] && exit 1` senza `then` e `fi`: «EOF non atteso» alla riga dopo l'ultima. `if` apre un comando composto, e bash legge come condizione tutte le righe che seguono, cercando `then` fino alla fine del file.

Ripreso il 2026-12-03, verifica superata (12/12), ancora da chiudere:

- `backup.2026-12-01.tar.gz`: `gzip` lascia `backup.2026-12-01.tar`, lo script cercava `backup.tar`. Capito con una tabella dei due nomi e la regola a parole: `.tar` resta, `.tar.gz` perde `.gz`, `.tgz` diventa `.tar`.
- `tar … "BASE_AR"` senza `$`: cercava un file con quel nome.
- `echo` dopo `tar`: lo script usciva con 0 anche con un archivio rotto, perché conta l'ultimo comando eseguito. Con `rotto.gz` usciva con 0 anche senza `echo`: `if` con la condizione falsa e senza `else`.
- `[ $(gzip -d …) == 0 ]`, poi la stessa forma fra virgolette: `$( )` cattura il testo, vuoto sia quando `gzip` riesce sia quando fallisce. Il codice sta in `$?`.
- `$? || { … }`: `$?` diventa `0`, e la shell prova a lanciarlo come comando. A sinistra di `||` va il comando di cui interessa il codice.

> **D18.** Cosa succede se l'archivio è già nella cartella di destinazione?
> **R.** `cp` copia il file su se stesso e fallisce, poi `gzip -d` cancella l'originale. ✅

Concluso il 2026-12-04, verifica superata (12/12), senza copia e senza file intermedi. Trovati nel manuale `gzip -c`, `tar -C`, `-f -` e `pipefail`. La struttura finale a tre rami me l'ha mostrata Claude, su mia richiesta, dopo che mi ero perso fra troppi cambiamenti insieme.

- Togliere la copia ha separato due percorsi che prima coincidevano: l'archivio da leggere e il risultato da scrivere. `BASE_AR` faceva da nome e da percorso, e con il `.tar` semplice puntava a un file mai creato. Visto stampando i valori con `echo` e cercandoli con `ls`.
- Per il `.tar` semplice avevo cambiato la condizione dell'`if`: decide se `tar` parte, non quale file apre. `[[ … == *.tar ]]` confronta del testo e non guarda se il file esiste.
- `tar -xvfC`: `-f` prende come valore ciò che la segue, quindi cercava un archivio chiamato `C`. Capito dal messaggio di errore.
- `+` per unire le stringhe: in bash è un carattere come gli altri, i pezzi si uniscono mettendoli attaccati.
- `--one-top-level=DIR` non aggiunge la cartella ai nomi che iniziano già con quella: `uscita/a` resta `uscita/a`. Visto con un archivio di prova. `-O` invece perde nomi e cartelle.
- Regex senza `$` finale: `nota.gz.bak` e `log.gz.tar` passavano per file gzip. Nella cartella di destinazione il comando diventava `gzip -dc X > X`, e la shell svuota `X` prima di avviare `gzip`.
- Nella pipe, `tar -f` con il nome di un file: i byte di `gzip` non li legge nessuno.
- `*.gz` al posto di `*.tar.gz`: il `.gz` singolo finiva a `tar`.

> **D19.** Con `gzip -c` serve anche `-k`?
> **R.** No: `-c` scrive su stdout e lascia l'originale. ✅

> **D20.** In `gzip … | tar …`, con un archivio senza la somma di controllo finale, che codice resta in `$?`?
> **R.** Quello di `tar`, cioè 0, anche se `gzip` è fallito. Con `set -o pipefail` la pipeline fallisce. ✅

> **D21.** Il nome di un file garantisce cosa contiene?
> **R.** No: `strano.rar` è un file di testo. ✅

> **D22.** Come cambierebbe lo script guardando il contenuto?
> **R.** Interrogherei `file` e userei la sua risposta nella condizione. ✅ Precisazione: `file -b --mime-type` dà una risposta fatta per gli script; un `.tar.gz` e un `.gz` singolo danno entrambi `application/gzip`, quindi va guardato anche il contenuto decompresso.

Ripreso il 2026-12-07, dopo una domanda del ripasso: il ramo lo sceglie il contenuto e non il nome. Verifica superata (12/12).

- `file -b --mime-type` guarda l'involucro (`application/x-tar` o `application/gzip`), `file -z` il contenuto decompresso (`application/x-tar` o `text/plain`). Nessuna delle due da sola separa i tre casi; insieme sì.
- `./estrai.sh: riga 17: [[ application/x-tar: File o directory non esistente`: uno spazio unificatore dopo `[[` univa `[[` e il risultato in una parola sola, cercata come percorso per via della `/`. Avevo pensato a un errore nella sostituzione di comando.
- `echo … 2>&1` per scrivere su stderr: sposta il canale 2 dove punta l'1, e il messaggio resta su stdout. Trovato `>&2` in *Duplicating File Descriptors*: senza numero, `>` vale per il canale 1.
- Difetto che le prove non vedono: un `.gz` singolo chiamato `log.tgz`, estratto nella sua cartella. `${NOME%.gz}` lascia `log.tgz`, il comando diventa `gzip -dc X > X` e la shell svuota l'originale. Previsto all'inizio che scrivesse in `dati/log` e che l'originale restasse.
- Corretto con `${NOME%.*}`, che toglie l'ultima estensione: il nome d'uscita è sempre diverso. Il confronto fra `ARCHIVIO` e l'uscita diventava quindi sempre falso, e l'ho tolto.
- Se l'uscita esiste già lo script esce con 6. Prima con `-f`: una cartella con quel nome passava, la shell non apriva la cartella con `>` e il messaggio dava la colpa a un archivio sano. Ora `-e`.
- Da sistemare: il messaggio della riga 9 va ancora su stdout.


Approfondimento: [[pipe|Come funziona una pipe]].

## Sintesi

*Scritta da Claude su mia richiesta, a partire dal diario.*

In shell ogni decisione si basa sul codice di uscita di un comando: `if`, `&&` e `||` lanciano qualcosa e guardano se è riuscito. Quasi tutti gli errori di questa lezione nascono dal non sapere quale comando sta rispondendo, o quali argomenti ha ricevuto.

- **Problema 0.** `[` è un comando: riceve gli argomenti già espansi, quindi una variabile vuota senza virgolette sparisce e cambia il test. `[[` è sintassi della shell: non divide in parole, e a destra di `==` le virgolette distinguono una stringa da un modello. `<` confronta testo, `-lt` numeri; lo zero davanti vale ottale in `[[ ]]` e `(( ))`, non in `[ ]`.
- **Problema 1.** Un comando che cerca risponde già con il suo codice di uscita: non serve confrontare l'output. Va deciso cosa conta come corrispondenza, perché un nome simile non è lo stesso nome. «Non esiste» e «non ho potuto controllare» sono risposte diverse e vogliono codici diversi.
- **Problema 2.** Su stdout va il risultato, anche se è una cattiva notizia; su stderr il motivo per cui lo script non ha potuto rispondere. `$( )` cattura il testo, il codice resta in `$?`. Un `exit` dentro una subshell chiude solo quella.
- **Problema 3.** Il modello di un glob descrive tutta la stringa, una regex cerca in un punto qualsiasi se non la ancoro. Lo script esce con il codice dell'ultimo comando eseguito, e una pipeline con quello del suo ultimo pezzo, salvo `pipefail`: così un fallimento può passare in silenzio. Il nome di un file non garantisce il contenuto.

---

← [[13-espansioni|Lezione 13]] · ↑ [[scripting/00-percorso|Il percorso]] · → [[14-aritmetica|Lezione 14]]
