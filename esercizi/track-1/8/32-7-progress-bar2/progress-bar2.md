# progress-bar2.sh

ABS Guide, [Example 32-7](https://tldp.org/LDP/abs/html/debugging.html): una barra di avanzamento in background, fermata con un segnale.

## L'idea

Due processi girano in parallelo. Una **subshell** in background stampa un `.` al secondo; lo script principale intanto fa il «lavoro lungo» (qui finto: `sleep 10`). Quando ha finito, il principale manda alla barra il segnale `USR1`; la barra lo intercetta con `trap` ed esce. Una seconda trappola, su `EXIT`, ferma la barra anche se il principale muore prima, per esempio con Ctrl+C.

## I concetti

- **Segnale:** un messaggio brevissimo che il kernel consegna a un processo, solo un numero con un nome. Ctrl+C manda `SIGINT` (*interrupt*), `kill PID` senza opzioni `SIGTERM` (*terminate*). `SIGUSR1` e `SIGUSR2` sono *user defined*: il sistema non li usa, esistono perché i programmi li usino come vogliono.
- **Azione predefinita:** ogni segnale ne ha una; per quasi tutti, `USR1` compreso, è terminare il processo.
- **`trap`** («trappola»): sostituisce l'azione predefinita con un comando. `trap 'cmd' SEGNALE` la imposta, `trap SEGNALE` senza comando la toglie. Bash esegue la trappola quando il comando in corso è finito. `SIGKILL` e `SIGSTOP` non si possono intrappolare.
- **`EXIT`:** non è un segnale vero, è una pseudo-trappola di bash che scatta quando lo script termina, per qualunque motivo. Serve per fare pulizia.
- **`kill`:** nonostante il nome non uccide per forza: **manda un segnale** al processo indicato dal PID. Cosa succede lo decide il destinatario, con le sue trappole.

## Riga per riga

```bash
{
     trap "exit" SIGUSR1
     sleep $interval; sleep $interval
     while true
     do
       echo -n '.'
       sleep $interval
     done; } &
```

- La `&` fa creare a bash, con `fork()`, una copia di sé, una **subshell**, che esegue il blocco `{ … }`. Il principale non aspetta e passa subito alla riga dopo. Senza la `&` resterebbe chiuso nel `while true` e non arriverebbe mai al lavoro.
- `trap "exit" SIGUSR1`: quando arriva `USR1` la barra esegue `exit` ed esce. `exit` senza argomenti esce con il codice dell'ultimo comando.
- I due `sleep` iniziali ritardano il primo puntino di due secondi: un lavoro breve non mostra la barra.
- `echo -n` stampa senza andare a capo, così i puntini restano sulla stessa riga.

```bash
pid=$!
```

`$!` è il PID dell'ultimo processo mandato in background: quello della barra. Serve a `kill` per sapere **a quale processo** consegnare il segnale.

```bash
trap "echo !; kill -USR1 $pid; wait $pid"  EXIT
```

La trappola di pulizia del principale. Le virgolette doppie espandono `$pid` subito, quando la trappola viene impostata. Se il principale termina, Ctrl+C compreso, chiude la riga con `!`, ferma la barra e la aspetta.

Senza questa trappola, un Ctrl+C durante il lavoro ucciderebbe solo il principale: in uno script bash fa ignorare `SIGINT` ai comandi lanciati con `&`. Il principale non arriverebbe mai al `kill` finale, e la barra resterebbe viva a stampare puntini dopo la fine dello script, **orfana**, adottata dal processo 1 (`systemd`). Per fermarla bisognerebbe trovarne il PID con `ps` e lanciare `kill` a mano.

```bash
echo -n 'Long-running process '
sleep $long_interval
echo ' Finished!'
```

Il lavoro lungo, mentre la barra stampa i suoi puntini sulla stessa riga.

```bash
kill -USR1 $pid
wait $pid
```

- `kill -USR1 $pid`: «ho finito». La barra riceve il segnale e la sua trappola esegue `exit`.
- `wait $pid`: il segnale è partito, ma la barra è quasi sempre dentro `sleep 1` ed esegue la trappola solo quando lo `sleep` finisce: può restare viva fino a un secondo. `wait` blocca il principale finché la barra non è davvero uscita, così alla fine dello script non resta in giro niente di ciò che ha lanciato. Raccoglie anche il suo codice di uscita, e il kernel può liberare la voce del processo (altrimenti resterebbe uno **zombie** finché vive il padre).

```bash
trap EXIT
exit $?
```

- `trap EXIT` senza comando toglie la trappola: la barra è già ferma, e all'uscita la trappola manderebbe `kill` a un PID che non esiste più (`No such process`).
- `exit $?` esce con il codice dell'ultimo comando, cioè quello di `wait`, quindi il codice con cui è uscita la barra.

## Perché solo bash

Il commento in testa avverte che con `sh` non funziona. POSIX vuole i nomi dei segnali senza il prefisso `SIG`: alcune `sh`, come dash, che su Debian è `/bin/sh`, rifiutano `trap "exit" SIGUSR1`. La forma portabile è `trap "exit" USR1`.

## Output atteso

```
$ bash progress-bar2.sh
Long-running process ........ Finished!
```

Il primo puntino arriva dopo due secondi, poi uno al secondo: circa otto in dieci secondi. Nel giro normale il `!` non compare, perché `trap EXIT` ha tolto la trappola prima dell'uscita.

Con Ctrl+C durante il lavoro scatta invece la trappola su `EXIT`, che chiude la riga con il `!`, ferma la barra e torna al prompt pulito:

```
$ bash progress-bar2.sh
Long-running process ...^C!
```
