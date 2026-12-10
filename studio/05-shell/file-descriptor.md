---
tags:
  - shell
  - nota
aliases:
  - File descriptor
---
# File descriptor

**Idea guida**: un processo non legge e non scrive "sul terminale" o "su un file", ma su canali numerati. A cosa siano collegati lo decide chi lo avvia.

## I tre canali standard

Ogni processo ha una tabella di canali aperti, i *file descriptor*. I primi tre hanno un ruolo fisso:

| Numero | Nome | Uso |
|--------|------|-----|
| 0 | stdin | da qui legge |
| 1 | stdout | qui scrive |
| 2 | stderr | qui scrive gli errori |

## Il processo non sa cosa c'è dietro

Un programma scrive sul canale 1 e basta: dietro può esserci il terminale, un file o una pipe. Il collegamento lo prepara la shell prima di avviarlo.

La sintassi della redirezione si legge quindi come un'operazione sui numeri:

| Scrittura | Significato |
|-----------|-------------|
| `2>/dev/null` | collega il canale 2 a `/dev/null`: gli errori spariscono |
| `>&2` | collega il canale 1 a dove punta il canale 2: l'output va fra gli errori |

**Esempio**: `>&2` fa arrivare un messaggio al terminale anche se lo stdout è collegato a una pipe.

```bash
echo "messaggio per me" >&2
```

## Stdout non è un server

Un file descriptor è una destinazione di scrittura, non un servizio che resta in ascolto. Anche una connessione di rete si usa attraverso un file descriptor, ma un socket è bidirezionale e permette di costruirci sopra richieste e risposte. Il confronto con la pipe è in [[pipe|Come funziona una pipe]].

## Descrittore e socket: il numero e la cosa

Sono due livelli diversi, non due alternative. Il **descrittore** è il numero, nella tabella del processo; dietro c'è un oggetto nel kernel, che può essere un file del disco, un terminale (`/dev/pts/0`), una pipe o un **socket**. Il socket è uno dei tipi di cosa a cui un descrittore può puntare: il capo di una comunicazione di rete, con protocollo, indirizzo, porta, stato e code.

```
sshd   fd 0 ─► /dev/null
       fd 6 ─► socket TCP 0.0.0.0:22, LISTEN
       fd 7 ─► socket TCP [::]:22, LISTEN
```

Si vede in `/proc/PID/fd/` (es. `6 -> socket:[5630]`). Dove vivono questi oggetti: [[kernel#Dove vivono le cose del kernel|Kernel]].

## L'ordine delle redirezioni

La shell le esegue da sinistra a destra, e `2>&1` copia **dove punta adesso** l'1, non lo lega per sempre:

- `ls > DIRLIST 2>&1`: 1 → DIRLIST, poi 2 → dove punta 1, cioè DIRLIST. Tutto nel file.
- `ls 2>&1 > DIRLIST`: 2 → dove punta 1, cioè il terminale; poi 1 → DIRLIST. Gli errori restano a schermo.

## Nomi speciali nelle redirezioni (`info bash`, *Redirections*)

- `{VARNAME}` al posto del numero: la shell sceglie un descrittore libero da 10 in su e mette il numero nella variabile.
- `<` senza numero vale 0, `>` senza numero vale 1.
- La parola dopo l'operatore subisce le espansioni; se diventa più parole, errore (*ambiguous redirect*).
- `/dev/stdin`, `/dev/stdout`, `/dev/stderr`, `/dev/fd/N`: copiano un descrittore già aperto.
- `/dev/tcp/HOST/PORT` non esiste sul disco: bash lo riconosce e apre un socket TCP verso HOST e PORT, legandolo a un descrittore.

---

**Area:** [[mappa-shell|Shell]]  
**Vedi anche:** [[redirezione-pipe|Redirezione e pipe]] · [[pipe|Come funziona una pipe]] · [[gestione-processi|Gestione dei processi]]
