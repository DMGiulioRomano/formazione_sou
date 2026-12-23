# exit-status.sh

ABS Guide, [Example 6-1](https://tldp.org/LDP/abs/html/exit-status.html): il codice di uscita.

## L'idea

Ogni comando, finendo, restituisce al processo che l'ha lanciato un numero da 0 a 255: il **codice di uscita** (*exit status*). Per convenzione `0` vuol dire successo, qualunque altro valore errore o caso anomalo. La shell lo mette in `$?`, che vale sempre per **l'ultimo** comando eseguito.

## Riga per riga

```bash
echo hello
echo $?
```

`echo hello` riesce, quindi il secondo `echo` stampa `0`. Dopo questa riga `$?` vale già il codice del secondo `echo`, non del primo: ogni comando lo sovrascrive.

```bash
lskdf
echo $?
```

`lskdf` non esiste: la shell non trova il comando nel `PATH`, scrive l'errore su stderr e imposta `$?` a **127** (*command not found*). L'`echo` stampa `127`.

```bash
echo

exit 113
```

`exit` termina lo script con il codice dato: chi l'ha lanciato lo legge con `echo $?` subito dopo.

## Output atteso

```
$ bash exit-status.sh
hello
0
exit-status.sh: riga 6: lskdf: comando non trovato
127

$ echo $?
113
```

L'errore di `lskdf` lo firma la shell (`exit-status.sh: riga 6:`), come in `cleanup`.

## Codici con un significato

| Codice | Significato |
|---|---|
| `0` | successo |
| `1` | errore generico |
| `2` | uso sbagliato di un comando interno (*builtin*) della shell |
| `126` | il comando esiste ma non si può eseguire (manca la `x`) |
| `127` | comando non trovato |
| `128 + n` | ucciso dal segnale `n`: Ctrl+C (`SIGINT`, 2) dà `130` |

Il codice sta in 8 bit: `exit 256` dà `0`, `exit 300` dà `44`. Per questo i propri codici si scelgono tra 1 e 125, come il `113` dello script.
