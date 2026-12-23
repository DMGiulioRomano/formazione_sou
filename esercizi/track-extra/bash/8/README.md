# Esercizio IPV4 REGEX track extra

## Consegna

IPV4 REGEX: Scrivere una o piu' espressioni regolari (in OR) che matchino tutti i possibili indirizzi ipv4 in decimal dottet notation.

Prima dell'esercizio: [[regex|Espressioni regolari]].

## Implementazione

VM: `lab-rocky` (Rocky Linux 9), utente `remoto`, `ssh -p 2222 remoto@127.0.0.1`. grep è GNU grep 3.6.

File di prova: [validi.txt](./validi.txt) con 11 indirizzi, [non-validi.txt](./non-validi.txt) con 16 righe da scartare.

### L'ottetto

Un ottetto va da 0 a 255. Una regex non confronta numeri, quindi l'ho diviso in casi, uniti con `|`:

| Numeri | Regex |
|---|---|
| 0-9 | `[0-9]` |
| 10-99 | `[1-9][0-9]` |
| 100-199 | `1[0-9]{2}` |
| 200-249 | `2[0-4][0-9]` |
| 250-255 | `25[0-5]` |

```bash
ottetto='(([0-9]|[1-9][0-9])|1[0-9]{2}|25[0-5]|2[0-4][0-9])'
seq 0 3000 | grep -cE "^${ottetto}$"
```

```text
256
```

Su tutti i numeri da 0 a 3000 ne passano 256, quanti sono i valori di un ottetto.

### L'indirizzo

```bash
grep -E "^(${ottetto}\.){3}${ottetto}$" validi.txt
```

È un ottetto seguito da un punto, ripetuto tre volte, e poi l'ultimo ottetto senza punto. `\.` è il punto vero: da solo, `.` sarebbe un carattere qualsiasi. `^` e `$` obbligano la riga a contenere solo l'indirizzo. La regex è fra virgolette doppie perché la shell deve espandere `${ottetto}`.

### Prove

```bash
grep -cE "^(${ottetto}\.){3}${ottetto}$" validi.txt
grep -cE "^(${ottetto}\.){3}${ottetto}$" non-validi.txt
printf '192.168.01.5\n00.1.2.3\n10.0.0.1\n' | grep -E "^(${ottetto}\.){3}${ottetto}$"
```

```text
11
0
10.0.0.1
```

Gli ottetti con lo zero iniziale, come `01`, li ho esclusi: alcuni programmi li leggono in ottale.

## Resoconto

Di regex sapevo solo quello che avevo usato nell'esercizio 7. Questo l'ho fatto un passo alla volta.

Sono partito male da `[0-255]`, che leggevo come «da 0 a 2 e poi 55». Poi ho dato a `grep` le righe `1`, `5` e `7` ed è uscito anche il `5` da solo: le quadre prendono un carattere, qui `0`, `1`, `2` o `5`. Più avanti ci sono ricascato. Per i numeri di due cifre avevo scritto `[1-90-9]`, e invece servono due classi affiancate, `[1-9][0-9]`.

Il limite di 255 è la parte su cui ho sbagliato di più. `[0-2][0-5]{2}` perdeva `186` e `199`; con `[0-2][0-9]{2}` li prendevo, ma passavano anche `260` e `299`. Il limite della seconda cifra dipende dalla prima, e una classe non sa cosa ha preso quella accanto. Allora ho separato i numeri che cominciano con 1 da quelli che cominciano con 2. Credevo bastasse, ma `2[0-5]{2}` perdeva `209` e `249`: anche la terza cifra dipende da quella prima, e ho diviso ancora, 200-249 e 250-255.

L'indirizzo l'ho provato prima in piccolo, con una cifra al posto di ogni ottetto. Avevo messo il punto nella stessa classe delle cifre, `[1-4.]{3}`, che però prende cifre e punti in qualsiasi ordine. Con le tonde si ripete la coppia: `([1-4]\.){3}[1-4]`. L'ottetto vero l'ho messo in una variabile, così non lo scrivo due volte.

La prima versione completa prendeva gli 11 indirizzi validi e anche 6 righe di `non-validi.txt`. Il motivo l'ho visto con `-o`: in `256.1.1.1` `grep` saltava il `2` e trovava `56.1.1.1`. Mancavano le ancore. Aggiungendo `^` ne restavano 4, che finivano con qualcosa di troppo, e le ha tolte `$`.
