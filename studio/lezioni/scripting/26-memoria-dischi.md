---
tags:
  - lezione
  - scripting
aliases:
  - Scripting 26 — Memoria e dischi
---
# Scripting 26 — Memoria e dischi

Lezione extra su **`free`**, **`lsblk`** e **`du`**, con `df` come termine di paragone. Sono i comandi che rispondono a «quanto ne resta?», e tutti e tre possono dare un numero giusto che si legge nel modo sbagliato. Riferimenti: [[swap|Swap]], [[partizioni|Partizioni]], [[lvm|LVM]], [[file-directory|File e directory]].

Il problema 0 è un giro rapido dei comandi e si può fare subito. I problemi 1 e 3 chiedono la lezione 02, il problema 2 anche la 03.

```sh
./prepara.sh 26 && cd palestra/l26
```

## La mappa

| # | Problema | Stato |
|---|---|---|
| 0 | Giro rapido — previsioni su `free`, `lsblk` e `du` | — |
| 1 | `memoria.sh` — quanta ne resta davvero | — |
| 2 | `disco-nuovo.sh` — quale disco posso formattare | — |
| 3 | `chi-occupa.sh` — dove è finito lo spazio | — |

---

## Problema 0 — Giro rapido

**Situazione.** Prima di installare un programma pesante vuoi sapere quanta memoria e quanto disco ha la macchina, com'è diviso il disco e chi lo occupa.

> [!info] Il contesto
> **Lo scenario.** Sono i primi controlli su una macchina nuova, e i primi da rifare quando qualcosa si ferma. Si fanno in un minuto, se si sanno leggere.
> - **Cache** (francese *cacher*, «nascondere»): la copia in memoria di ciò che è stato letto o scritto sul disco, tenuta per non doverlo rileggere.
> - **Dispositivo a blocchi** (in inglese *block device*): un disco, o una sua parte, che si legge e si scrive a pezzi di dimensione fissa.
> - **Filesystem**: il modo in cui file e cartelle sono disposti dentro un dispositivo.
>
> **Perché conta.** «La memoria è finita» e «il disco è pieno» sono le due diagnosi sbagliate più comuni, e nascono dalla colonna sbagliata.

**Compito.** Per ogni riga scrivi **prima** cosa ti aspetti, poi lanciala. Nella prima parte di' quali colonne cambiano, e di quanto.

```sh
free -m
head -c 300M /dev/zero > ~/prova
free -m
rm ~/prova
free -m
head -c 100M /dev/zero > /dev/shm/prova
free -m
rm /dev/shm/prova
```

Nella seconda, quante righe escono e cosa rappresenta ciascuna:

```sh
lsblk
lsblk -d
lsblk -f
df -h
```

Nella terza, che dimensione dà ogni comando:

```sh
cd "$(mktemp -d)"
truncate -s 1G sparso
ls -lh sparso
du -h sparso
du -h --apparent-size sparso
head -c 10M /dev/zero > pieno
ln pieno doppio
du -h pieno
du -h doppio
du -h pieno doppio
du -sh .
du -sh /var/log; echo $?
```

**Verifica.** Si controlla a mano, con Claude.

**Dopo.** Dove vive `/dev/shm`, e in quale colonna di `free` si vede? Quali righe di `lsblk` non compaiono in `df`, e perché? Perché `du` ha contato una volta sola `pieno` e `doppio`?

---

## Problema 1 — `memoria.sh`

**Situazione.** Il monitoraggio sveglia qualcuno ogni notte: «memoria libera al 2%». Di giorno la macchina funziona benissimo. Il controllo legge il numero sbagliato, e vuoi riscriverlo.

> [!info] Il contesto
> **Lo scenario.** Il sistema di sorveglianza lancia un plugin che misura la memoria, come quello della lezione 02 per il disco. Dopo il backup notturno segnala sempre un'emergenza che non c'è.
> - **Memoria libera**: quella che nessuno usa per niente. Su una macchina sana è poca, perché il kernel riempie di cache ciò che avanza.
> - **Recuperabile** (in inglese *reclaimable*): la memoria occupata che il kernel può riprendersi subito, se un programma la chiede.
> - **Falso allarme**: un avviso senza un problema. Dopo il decimo, nessuno guarda più nemmeno quelli veri.
>
> **Perché conta.** Quando la memoria finisce davvero, il kernel sceglie un processo e lo uccide. L'avviso serve prima, e serve credibile.

**Compito.** `free -m | ./memoria.sh AVVISO CRITICO` legge da stdin e stampa una riga:

```text
STATO - disponibili D MiB su T (P%)
```

`T` è la RAM totale. `D` è la memoria che un programma nuovo può ancora ottenere senza mandare la macchina in swap. `P` è la percentuale di `D` su `T`, senza decimali.

| Stato | Quando | Codice |
|---|---|---|
| `CRITICAL` | `P` è minore di `CRITICO` | 2 |
| `WARNING` | Altrimenti, `P` è minore di `AVVISO` | 1 |
| `OK` | Negli altri casi | 0 |
| niente su stdout | Argomenti sbagliati, `AVVISO` non maggiore di `CRITICO`, input senza il dato che serve | 3 |

- Deve funzionare anche con `free -mw`, che divide una colonna in due.
- `dati/free-vecchio.txt` viene da un server del 2012, e quel dato non ce l'ha: codice 3.

```sh
./memoria.sh 20 10 < dati/free-cache.txt
```

```text
OK - disponibili 5240 MiB su 7688 (68%)
```

**Verifica.** `../../verifica.sh 26 1`

> [!question]- Indizio 1
> Nel giro rapido hai scritto un file da 300 MiB. Quale colonna è scesa e quale è rimasta quasi ferma? Cosa dice `man free` di ciascuna?

> [!question]- Indizio 2
> Lancia `free -m` e `free -mw`, e conta le colonne. La posizione del tuo dato, contata da sinistra, è la stessa? E contata dall'altra parte?

> [!question]- Indizio 3
> Cosa prende il tuo script da `dati/free-vecchio.txt`? È un numero plausibile? In quale riga dell'input c'è scritto di che numero si tratta?

**Dopo.** Qui le soglie vanno al contrario rispetto a `soglia-disco.sh`: perché? Da dove prende i numeri `free`? Cerca `MemAvailable` in `man 5 proc`. Una swap usata a metà è un problema? E una swap in cui si scrive di continuo? Guarda le colonne `si` e `so` di `vmstat 1`.

---

## Problema 2 — `disco-nuovo.sh`

**Situazione.** Hanno aggiunto un disco al server e ti chiedono di prepararlo. I dispositivi elencati sono undici, e formattare quello sbagliato cancella i dati di qualcuno. Vuoi che lo script ti dica quali sono davvero vuoti.

> [!info] Il contesto
> **Lo scenario.** Su una macchina virtuale i dischi si aggiungono da un pannello, e il giorno dopo tocca a un sistemista trovarli e metterli in uso. I nomi non aiutano: possono cambiare a ogni avvio.
> - **Formattare**: scrivere su un dispositivo la struttura di un filesystem nuovo. Ciò che c'era prima diventa irraggiungibile.
> - **Firma** (in inglese *signature*): i byte con cui un filesystem, una swap o LVM segnano il dispositivo come proprio.
> - **`sdaa`**: il ventisettesimo disco. Dopo `sdz` le lettere ricominciano, come le colonne di un foglio di calcolo.
>
> **Perché conta.** Un disco non montato non è un disco vuoto: può essere il backup, montato solo di notte. È uno dei pochi errori che nessun comando può annullare.

**Compito.** Lo script legge da stdin l'output di questo comando, che descrive un dispositivo per riga:

```sh
lsblk -Ppo NAME,TYPE,SIZE,FSTYPE,MOUNTPOINT,PKNAME | ./disco-nuovo.sh
```

Per ogni disco libero stampa `NOME DIMENSIONE`, nell'ordine dell'input. Un disco è libero se:

- è un disco intero, non una partizione, un lettore CD o altro;
- non ha una firma e non è in uso;
- nessun altro dispositivo è ricavato da lui.

| Risultato | Codice |
|---|---|
| Almeno un disco libero | 0 |
| Nessuno, e niente su stdout | 1 |
| Input vuoto o in un altro formato | 2 |

```sh
./disco-nuovo.sh < dati/lsblk.txt
```

```text
/dev/sdd 50G
```

**Verifica.** `../../verifica.sh 26 2`

> [!question]- Indizio 1
> Scegli a mano: apri `dati/lsblk.txt` e, per ogni riga con `TYPE="disk"`, scrivi perché la scarti o la tieni. Quante ragioni diverse hai usato? Cosa vuol dire `PKNAME`, in `lsblk --help`?

> [!question]- Indizio 2
> Per decidere su un disco devi guardare anche le righe degli altri. Lo stdin si può leggere due volte? Dove lo tieni?

> [!question]- Indizio 3
> Se cerchi `/dev/sda` nelle righe di `/dev/sdaa1`, lo trovi? Quale carattere, nell'input, segna la fine esatta di un nome?

**Dopo.** Perché l'opzione `-P` è più comoda dell'albero per uno script, e cosa succede con `-r` quando un campo è vuoto? Prima di formattare davvero, quali altri controlli faresti? Guarda `wipefs` senza opzioni e `blkid`. Perché in `/etc/fstab` conviene l'UUID? A VM spenta, aggiungi un disco da 1 GiB con VirtualBox e riprova dal vivo.

---

## Problema 3 — `chi-occupa.sh`

**Situazione.** `/var` è all'85%. Vuoi vedere subito quali voci occupano di più, per poi scendere in quella giusta. Il primo tentativo di un collega non vedeva la cartella più grande, e metteva in cima un file che non occupa niente.

> [!info] Il contesto
> **Lo scenario.** L'allarme del disco dice quale filesystem si riempie, non il perché. Il sistemista parte dalla cartella in alto e scende, un livello alla volta, seguendo la voce più pesante.
> - **`/var`** (*variable*, «variabile»): la cartella dei dati che cambiano mentre il sistema lavora, come log, code e cache. È quasi sempre lei a riempirsi.
> - **File sparso** (in inglese *sparse*): un file con dei buchi, che dichiara una dimensione ma occupa sul disco solo le parti scritte. Le immagini dei dischi delle VM sono spesso così.
>
> **Perché conta.** Cancellare la cosa sbagliata non libera spazio. E le cartelle nascoste, che un elenco normale non mostra, sono il posto preferito delle cache.

**Compito.** `./chi-occupa.sh CARTELLA [N]` stampa le `N` voci (5 se manca) che occupano più spazio sul disco, dalla più grande, e in fondo il totale della cartella:

```text
11M .cache
5.8M log
2.4M copie vecchie
880K nota.txt
totale 20M
```

- Le voci sono i file e le cartelle che stanno direttamente in `CARTELLA`, compresi quelli nascosti. Una cartella vale quanto tutto ciò che contiene.
- Le dimensioni sono quelle leggibili di `du -h`, il nome è senza percorso.
- Se una parte non si può leggere, mostra il resto, lascia la spiegazione su stderr ed esce con 1.
- `CARTELLA` assente o non cartella, `N` non intero positivo: codice 2.

**Verifica.** `../../verifica.sh 26 3`

> [!question]- Indizio 1
> Nella cartella `dati/var` confronta ciò che dicono `ls -l`, `ls -la` e `du`. Cosa si perde chi scrive `*`?

> [!question]- Indizio 2
> `man du`: puoi chiedere di scendere di un livello solo? E di contare anche i file, non solo le cartelle?

> [!question]- Indizio 3
> Ordina `880K`, `5.8M` e `11M` con un ordinamento numerico. Chi vince, e perché? Esiste in `man sort` un confronto pensato per questi numeri?

> [!question]- Indizio 4
> Fra dimensione e nome `du` mette uno spazio o un altro carattere? Guarda con `od -c`. Cosa succede a `copie vecchie` se tagli sugli spazi?

**Dopo.** Se dentro `CARTELLA` è montato un altro disco, il tuo conto lo comprende? Cosa fa `du -x`? Perché la somma di `du` può essere molto più bassa di ciò che dice `df`? Ci torni nella lezione 20, con `disco-fantasma.sh`.

---

## Diario

Domande numerate, risposte e correzioni di questa lezione.

## Sintesi

Da scrivere a lezione finita, con le tue parole.

---

← [[25-processi-dal-vivo|Lezione 25]] · ↑ [[scripting/00-percorso|Il percorso]] · → [[27-rotte-ping|Lezione 27]]
