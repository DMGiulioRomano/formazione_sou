---
tags:
  - comandi
  - nota
aliases:
  - Manipolare testo
---
# Manipolare testo

**Idea guida**: estrarre, contare, visualizzare e suddividere dati testuali in modo efficiente.

## 3.1 Visualizzazione e conteggio
| Comando | Significato |
|--------|-------------|
| `head -n 10 file.txt` | Mostra le prime 10 righe. |
| `tail -n 10 file.txt` | Mostra le ultime 10 righe. |
| `wc -l file.txt` | Conta le righe. |
| `wc -c file.txt` | Conta i caratteri. |
| `less file.txt` | Visualizza il file poco per volta; frecce su/giù per navigare. |

**Esempio**
```bash
head -n 5 registro.log
tail -n 20 registro.log
wc -l registro.log
less registro.log
```

## 3.2 Estrazione di colonne
| Comando | Significato |
|--------|-------------|
| `cut -d ':' -f 1 ab.txt` | Imposta `:` come separatore e stampa la prima colonna. |
| `cut -d ':' -f1,7 ab.txt` | Stampa le colonne 1 e 7. |

**Esempio**
```bash
cut -d ':' -f1 /etc/passwd     # nomi utente
```
Estrarre dal campo 2 fino alla fine

```bash
cut -d ':' -f2- utenti.txt

```

Output:

```text
rossi:30:roma
bianchi:25:milano
verdi:40:torino
```

`-f2-` = dal campo 2 in poi.

### Cambiare il delimitatore in uscita

```bash
cut -d ':' -f1,3 --output-delimiter=' | ' utenti.txt
```

Output:

```text
mario | 30
luisa | 25
anna | 40
```

Utile per rendere l’output più leggibile.

### Una casella da una tabella: prima la riga, poi la colonna

Comandi come `free`, `lscpu` e `df` allineano le colonne con **più spazi di fila**. Per `cut -d " "` ogni spazio separa un campo, quindi i campi vuoti rovinano il conteggio. Prima si comprimono gli spazi con `tr -s " "`: `tr` sta per *translate*, `-s` per *squeeze*, cioè spremere una serie di caratteri uguali in uno solo.

```bash
comando | grep "^etichetta" | tr -s " " | cut -d " " -f N
```

- La riga va scelta **per nome** (`grep "^Mem"`) e non per posizione (`head`/`tail`): regge anche se cambiano l'ordine o il numero delle righe.
- Prima di contare i campi conviene rileggere l'intestazione: in `df -h /` il campo 2 è `Size`, il 4 è `Avail`.
- `df -h` usa potenze di 1024 (la sua `G` è un GiB), `df -H` potenze di 1000: lo stesso disco dà 15G con uno e 16G con l'altro.

Da: [[01-primo-script|Scripting 01]], problema 1.

## 3.3 File compressi senza decomprimere
| Comando | Significato |
|--------|-------------|
| `zcat file.txt.gz` | Visualizza un file compresso `.gz`. |
| `bzcat file.txt.bz2` | Visualizza un file compresso `.bz2`. |
| `xzcat file.txt.xz` | Visualizza un file compresso `.xz`. |

**Esempio**
```bash
zcat log.gz | head -n 20
```

## 3.4 Suddivisione e ricomposizione
| Comando | Significato |
|--------|-------------|
| `split -l 100 file.txt` | Divide `file.txt` in file da 100 righe ciascuno. |
| `split -b 5m video.mp4` | Divide un file binario in porzioni da 5 MB. |
| `cat video* > unito.mp4` | Unisce tutti i file con prefisso `video` in `unito.mp4`. |

**Esempio**
```bash
split -l 500 grande.txt parte_
cat parte_* > grande_ricomposto.txt
```

## 3.5 Ordinare righe

`sort` legge le righe dallo stdin e le stampa in ordine. Di default le confronta come un dizionario, carattere per carattere da sinistra, quindi i numeri finiscono in un ordine sorprendente:

```bash
printf '%s\n' 10 9 100 | sort       # 10 100 9
```

| Opzione | Significato |
|---------|-------------|
| `-n` (*numeric*) | legge l'inizio della riga come un numero, con al massimo un punto decimale. A parità di numero torna all'ordine da dizionario. |
| `-V` (*version sort*) | legge la riga come un numero di versione: confronta campo per campo e ogni pezzo numerico come numero. |
| `-r` (*reverse*) | inverte l'ordine. |

Con i numeri di versione `-n` non basta: in `5.14.0-687...` si ferma a `5.14`, quindi due versioni con lo stesso inizio risultano pari.

```bash
printf '%s\n' 5.14.0-1000.1.1 5.14.0-687.10.1 | sort -n    # 1000 prima di 687: sbagliato
printf '%s\n' 5.14.0-1000.1.1 5.14.0-687.10.1 | sort -V    # 687 prima di 1000
```

Per prendere il valore più alto: `sort -V | tail -1`, oppure `sort -Vr | head -1`.

L'ordine in cui un comando stampa una lista, come `rpm -q`, non è garantito: se serve un ordine, lo si impone con `sort`.

## 3.6 awk: la condizione di intervallo

In awk la virgola fra due condizioni crea una **condizione di intervallo** (*range pattern*): `inizio, fine { azione }`. L'azione gira su un blocco di record consecutivi, da quello in cui `inizio` è vera fino a quello in cui `fine` è vera, estremi compresi.

```awk
/^\[rete\]/, /^$/ { print }    # la sezione [rete] di un file .ini, fino alla riga vuota
NR == 3, NR == 5                  # come sed -n '3,5p'
```

- awk tiene un interruttore per ogni regola di intervallo: spento, controlla solo `inizio`; acceso, esegue l'azione e controlla solo `fine`, poi si rispegne e riparte a cercare `inizio`.
- Se `inizio` non diventa mai vera, l'azione non gira mai; se `fine` non diventa mai vera, l'intervallo va fino all'ultimo record.
- Se lo stesso record rende vere tutte e due, l'intervallo è quel record solo.
- Dopo la virgola awk accetta l'a capo: due righe possono diventare una regola sola. Per questo `-F ,` scritto in un file `.awk` non dà errore e non stampa nulla: `-F` è il meno unario della variabile vuota `F` (vale 0, falsa), e la virgola apre un intervallo con la regola sotto che non comincia mai.
- Viene da `sed` (`/inizio/,/fine/`), che awk ha ripreso.

---

**Area:** [[mappa-comandi|Comandi]]  
**Fonte:** [[lezione-comandi-essenziali|Lezione — Comandi essenziali]]  
**Vedi anche:** [[redirezione-pipe|Redirezione e pipe]] · [[file-directory|File e directory]]
