---
tags:
  - processi
  - nota
aliases:
  - Gestione dei processi
---
# Gestione dei processi

**Idea guida**: spostare processi in background, monitorare l’uso di CPU/RAM/disco, terminare processi in modo controllato.

## 5.1 Background e foreground
| Comando | Significato |
|--------|-------------|
| `CTRL+z` | Manda un processo in background e in pausa. |
| `jobs` | Mostra i processi in background. |
| `fg <n>` | Riporta in foreground il processo numero `n`. |

**Esempio**
```bash
sleep 100
# premi CTRL+z
jobs
fg 1
```

## 5.2 Monitoraggio
| Comando | Significato |
|--------|-------------|
| `ps aux` | Mostra tutti i processi in esecuzione. |
| `top` / `htop` | Mostra interattivamente i processi e l’uso delle risorse. |
| `free -m` | Mostra l’uso della memoria RAM in MB. |
| `df -h` | Mostra l’uso del disco per partizione in formato leggibile. |
| `iotop` | Mostra l’uso del disco (letture/scritture correnti e processi coinvolti). |

**Esempio**
```bash
ps aux | grep firefox
free -m
df -h
```

## 5.3 Esecuzione persistente e terminazione
| Comando | Significato |
|--------|-------------|
| `nohup <cmd>` | Esegue `cmd` in modo che non venga interrotto alla chiusura della shell o alla disconnessione. |
| `kill [-S] <pid>` | Termina il processo con un dato PID; `-S` specifica il segnale (es. `-15`, `-9`). |
| `killall <nome>` | Termina tutti i processi con un certo nome. |

**Esempio**
```bash
nohup ./server.sh &
kill -15 1234
killall firefox
```

## 5.4 Job control: `&`, `wait` e i messaggi della shell

**Il nome.** Un *job* è un'unità di lavoro: un comando, una pipeline o una subshell che la shell lancia e tiene d'occhio. Il *job control* è la funzione che li numera (`[1]`, `[2]`, …), li sospende, li riprende e li porta in foreground o in background. In bash si chiama anche modalità *monitor*: `set -m` la accende, `set +m` la spegne.

**Il caso concreto.** Una scansione della porta 2222 su tutta la sottorete, con un `nc` in background per indirizzo:

```bash
for i in $(seq 1 254); do
  (nc -z -G 1 -w 1 10.35.132.$i 2222 2>/dev/null && echo "aperta: 10.35.132.$i") &
done
wait
```

| Pezzo | Cosa fa |
| --- | --- |
| `nc -z` | *netcat*, modalità *zero-I/O*: apre la connessione TCP e la chiude senza mandare dati. Esce con 0 se la porta accetta, con 1 se rifiuta, va in timeout o l'host non c'è. |
| `-G 1` / `-w 1` | Timeout di 1 s per stabilire la connessione e per la connessione inattiva. `-G` esiste solo nel `nc` di macOS (BSD). |
| `( … )` | Subshell: un processo figlio che esegue il gruppo di comandi. |
| `&` | Lancia il job in background: la shell non aspetta che finisca e passa subito all'iterazione dopo. Partono 254 tentativi in parallelo. |
| `wait` | Senza argomenti blocca la shell finché tutti i figli in background non sono terminati. Senza `wait`, `echo fine` e `arp` partirebbero prima dei risultati. |

**Perché compare `Exit 1`.** In `a && b`, se `a` fallisce `b` non viene eseguito e il codice della lista è quello di `a` (vedi [[codici-di-uscita|Codici di uscita]]). Ogni subshell con la porta chiusa esce quindi con 1. Lanciato in un terminale, il comando produce questi messaggi:

```text
[1] 12969                       ← al lancio: numero del job e PID
[236]   Exit 1   ( nc -z … )    ← alla fine: job terminato con codice ≠ 0
[253]-  Exit 1   ( nc -z … )    ← + job corrente, - job precedente
```

Con codice 0 la riga direbbe `Done`. Non è output di `nc`: è il job control della shell interattiva che riferisce sui suoi figli.

**Perché un `grep` non li toglie.** I messaggi li scrive la shell principale su stderr, a volte solo quando sta per mostrare il prompt. Non passano dallo stdout dei job, quindi un `| grep` o un `2>/dev/null` messo sui comandi non li raggiunge.

**Come spegnerli.** Il job control è attivo solo nella shell interattiva. Basta eseguire il ciclo dove è spento:

```bash
# 1. in una subshell: niente job control, e l'output si filtra
( for i in $(seq 1 254); do
    (nc -z -G 1 -w 1 10.35.132.$i 2222 2>/dev/null && echo "aperta: 10.35.132.$i") &
  done; wait ) | grep aperta

# 2. spegnerlo e riaccenderlo a mano
set +m; for …; done; wait; set -m

# 3. in una bash non interattiva, come fanno script e agenti
bash -c 'for …; done; wait'
```

Per lo stesso motivo il comando, eseguito da uno script o da Claude Code, stampa solo le righe `aperta: …`: lì la shell non è interattiva (vedi [[tipi-di-shell|Tipi di shell]]).

> [!note] Leggere il risultato
> Se nessuna riga `aperta:` compare, nessun host ha risposto sulla porta, anche se la tabella ARP (`arp -an`) mostra ancora il dispositivo: la voce ARP resta in cache per qualche minuto e dice solo che l'host c'era. Per il Kindle vuol dire che il server SSH di KOReader va riavviato o che il dispositivo è in standby.

---

**Area:** [[mappa-processi|Processi]]  
**Fonte:** [[lezione-comandi-essenziali|Lezione — Comandi essenziali]]  
**Vedi anche:** [[nice-renice|nice e renice]] · [[tmux|tmux]] · [[pseudo-filesystem-sys-proc|Pseudo-filesystem /sys e /proc]] · [[kernel|Kernel Linux]] · [[redirezione-pipe|Redirezione e pipe]]
