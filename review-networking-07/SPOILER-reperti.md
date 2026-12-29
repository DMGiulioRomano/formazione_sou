# SPOILER: i reperti sul guasto della lezione 07

> [!WARNING]
> Qui ci sono la causa del guasto e le riparazioni. Se devi ancora fare la lezione, chiudi il file.

Il guasto: `sito-prova.service`, una copia del sito, ascolta su `127.0.0.1:80`, parte prima di `sito.service` ed è abilitata. `sito` vuole `0.0.0.0:80`, trova la porta presa e muore con `Address already in use`. Si ripara togliendo la porta 80 alla copia, anche per il prossimo avvio, e avviando `sito`.

## Reperto 2: la soluzione finisce nel registro del server

Per riprodurlo, sulla Rocky dopo `make rete-guasto`: `journalctl -n 60 --no-pager`, senza `sudo`.

`lab/networking/guasti/07.sh:215-218`. Lo script passa il programma intero a `sudo … bash -c '…'`, e `sudo` scrive nel registro il comando che lancia, per intero: i commenti in italiano spiegano la causa.

- Chi segue l'indizio 4 usa `journalctl -u sito`, e lì non c'è. Ma `systemctl start sito` che fallisce suggerisce da solo `journalctl -xeu sito.service`, e da lì a `journalctl -xe` o `journalctl -n 60` il passo è breve: esce il programma, con «la trova presa e muore».
- `remoto` è nel gruppo `wheel`, quindi lo legge anche senza `sudo`.
- Lo stesso difetto è in `guasti/06.sh`, già in `main`.

La correzione manda il programma in base64. Nel registro resta la riga di `sudo`, illeggibile.

## Reperto 1: «guasto pronto» con la rotta di prova ancora sul router

Lo script controlla il sintomo dal server. Se la lezione è ferma a metà del passo 6 o del 7, sul router c'è ancora `blackhole 192.168.20.20`: dal server tutto torna, lo script dice «guasto pronto», e dalla Arch la connessione scade (28) invece di essere rifiutata (7). Il testo promette `Connection refused`, e l'indizio 1 parte dal messaggio.

La correzione chiede un nome al DNS del router dal server, prima di toccare qualcosa. Senza risposta esce con un codice nuovo, 6, e il messaggio dice di finire il passo.

Sul banco intero, con la rotta ancora al suo posto: `log/SPOILER-banco-stati.log`, ultima parte (script della PR) e `log/SPOILER-banco-buco-corretto.log` (script corretto).

## Gli stati di partenza provati

Da ognuno lo script è stato rilanciato senza rimettere a posto niente. Log: `SPOILER-1.log`, `SPOILER-2.log`.

| Stato della Rocky | Che cosa fa lo script |
|---|---|
| guasto riparato con `disable --now` e `start`; file della copia cancellato, con e senza `daemon-reload` | guasto pronto |
| copia sulla 8081, copia su `0.0.0.0`, `sito` su `192.168.20.20`, copia fermata a mano | guasto pronto |
| `sito` congelato con `SIGSTOP`, `sito` o copia mascherati, drop-in su tutti e due, file protetti con `chattr +i` | guasto pronto |
| porta 80 presa da un processo lanciato a mano, anche senza `fuser`, o da un servizio dell'utente | guasto pronto |
| `firewalld` spento | si ferma, dice come riaccenderlo; poi pronto |
| `sito.service` cancellato | si ferma, dice quale riquadro rifare; poi pronto |
| rotta di prova sul router | «guasto pronto», ma dalla Arch la connessione scade: reperto 1 |

## Le riparazioni provate

Con la «Verifica» prima e dopo un riavvio. Log: `SPOILER-riparazioni.log`, `SPOILER-banco-guasto1.log`, `-guasto2.log`, `-guasto3.log`.

| Riparazione | Subito | Dopo il riavvio |
|---|---|---|
| `disable --now sito-prova`, poi `start sito` | passa | passa |
| fermata, file cancellato, `daemon-reload`, `restart sito` | passa | passa |
| copia spostata sulla 8081, in `ExecStart` e nel controllo | passa | passa |
| copia spostata sulla 8081 solo in `ExecStart` | passa, con `sito-prova` in `systemctl --failed` | passa, con `sito-prova` in `systemctl --failed` |
| `kill` alla copia, poi `start sito` | passa | bocciata |
| solo `restart sito` | bocciata | bocciata |
| ordine invertito con `After=` | passa | bocciata |
| copia su `0.0.0.0` | bocciata: la pagina si apre, ma `MainPID=0` e `failed` | bocciata |
| `sito` su `192.168.20.20` | bocciata: la pagina si apre, ma `ss` dà due righe | bocciata |
| `Restart=always` su `sito` | passa | bocciata |
