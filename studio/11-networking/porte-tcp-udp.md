---
tags:
  - networking
  - nota
aliases:
  - Porte, TCP e UDP
---
# Porte, TCP e UDP: chi ha risposto?

L'indirizzo trova la macchina, la **porta** (un numero da 1 a 65535) trova il programma. Un programma riceve connessioni solo se ha chiesto al kernel un **socket in ascolto** (*listening*), legato a un indirizzo e a una porta. Le porte TCP e quelle UDP sono separate: 53/tcp e 53/udp sono due porte diverse.

Davanti a un servizio che non risponde la domanda è: **chi ha risposto, e con che pacchetto?**

## I quattro esiti di una connessione TCP

| Esito | Messaggio di `ncat` | Sul cavo, dopo il `SYN` | Chi ha risposto | Vuol dire |
|---|---|---|---|---|
| Riuscita | `Connected to …` | `SYN` e `ACK` | il kernel del server | strada, firewall e ascolto a posto. Che il programma stia bene lo dice solo la sua risposta |
| Rifiutata | `Connection refused` | `RST` | il kernel del server | rete a posto, macchina viva: su quell'indirizzo e quella porta non ascolta nessuno |
| Irraggiungibile | `No route to host` | ICMP *Destination Unreachable* | un firewall, o un router: lo dice il mittente dell'ICMP. Se l'ICMP non c'è, il kernel del client | qualcuno l'ha fermata, e lo dice |
| Scaduta | `TIMEOUT` | niente, e il `SYN` si ripete | nessuno | un firewall che scarta, una rotta sbagliata, una macchina spenta oltre un router che non lo dice, un server con la fila piena |

- «Rifiutata» è l'errore che dice di più: per arrivare a un `RST` il pacchetto ha fatto tutta la strada, e la risposta è tornata.
- «Scaduta» è l'errore che dice di meno. Si cerca con `tcpdump` in più punti: il guasto sta fra l'ultimo posto in cui il `SYN` si vede e il primo in cui non si vede più.
- «Irraggiungibile» senza un ICMP sul cavo: il server è sulla stessa rete del client, che lo cerca da solo con ARP e dopo circa tre secondi rinuncia. La macchina non c'è, è spenta o ha il cavo staccato.
- La frase la sceglie il programma. `curl` usa la stessa, `Could not connect to server` con codice 7, per «rifiutata» e «irraggiungibile»; con `-v` scrive il motivo.
- Con «scaduta» `curl` dà codice 28, e la frase dice fin dove è arrivato: `Connection timed out` non si è collegato, `Operation timed out … with 0 bytes received` si è collegato e il programma non ha risposto. Nel secondo caso si guarda prima il programma: `Recv-Q` in `ss` conta le connessioni che non ha ancora preso, `Send-Q` quante ce ne stanno in fila (*backlog*). A fila piena il kernel non risponde più ai `SYN`, e l'esito diventa «scaduta» anche se la rete è a posto. Se il programma sta bene, la risposta può perdersi per strada: i pacchetti pieni si fermano dove quelli piccoli della stretta di mano passano.
- Un firewall può essere configurato per rispondere con un `RST`, e allora imita una porta chiusa.

Gli scanner li chiamano **aperta** (riuscita), **chiusa** (rifiutata) e **filtrata** (scaduta, o fermata da un ICMP).

## Apertura e chiusura

`SYN` → `SYN` e `ACK` → `ACK`: la **stretta di mano a tre**. La fa il kernel, prima che il programma lo sappia. Alla fine un `FIN` per parte. `RST` chiude di colpo, o dice che la connessione non esiste. In `tcpdump`: `[S]`, `[S.]`, `[.]`, `[P.]` per i dati, `[F.]`, `[R.]`.

## L'indirizzo di ascolto

| Ascolta su | Lo raggiunge chi chiama |
|---|---|
| `127.0.0.1` | `127.0.0.1`, dalla macchina stessa |
| un indirizzo della macchina | quell'indirizzo, e nessun altro: neanche `127.0.0.1` |
| `0.0.0.0` | qualunque indirizzo IPv4 della macchina |
| `*` (in `ss`) | qualunque indirizzo, IPv4 e IPv6: è un socket solo per tutti e due |

- «Sul server funziona» vale solo se la prova è stata fatta con l'indirizzo che usano gli altri.
- La coppia indirizzo e porta si dà a un programma solo: il secondo riceve `Address already in use`. Su due indirizzi diversi la stessa porta può averla un programma per ciascuno. `0.0.0.0` comprende tutti gli indirizzi, quindi si scontra anche con `127.0.0.1`.
- Il file di configurazione dice cosa vuoi, [[ss-porte|ss]] dice cosa c'è. Con systemd fra i due ci sono `daemon-reload` e `restart`.
- «Adesso» e «al prossimo avvio» si decidono a parte: `start` ed `enable` per il servizio, `--reload` e `--permanent` per `firewalld`.

## UDP

Non c'è un'apertura, quindi non c'è un esito.

| Torna | Vuol dire |
|---|---|
| una risposta | la porta è aperta |
| ICMP *port unreachable* | la porta è chiusa: risponde il kernel |
| ICMP *admin prohibited* | un firewall la rifiuta |
| niente | aperta e zitta, oppure filtrata, oppure persa: da fuori non si distingue |

«Connected» di `ncat -u` non dice niente: non è ancora partito nessun pacchetto. Lo stesso vale per il `succeeded!` di `nc -z -u` di OpenBSD, che esce anche per una porta rifiutata dal firewall. Un servizio UDP si prova con un programma che parla la sua lingua (`dig` per il DNS), oppure dal server: `ss -ulnp` e `tcpdump`.

## L'ordine dei controlli

1. Sul server: un programma ascolta? Quale, su che porta, su che indirizzo? `ss -tlnp`
2. Sul server: risponde all'indirizzo che usano gli altri? `curl http://<indirizzo vero>:<porta>/`
3. Sul server: il firewall lascia passare?
4. In mezzo: il `SYN` arriva, e la risposta torna? `tcpdump`
5. Sul client: il nome, la porta, il tempo di attesa.

Con il messaggio del client in mano si salta: «rifiutata» porta all'1, «irraggiungibile» a chi ha mandato l'ICMP, «scaduta» al 4.

---

**Area:** [[mappa-networking|Networking]]  
**Fonte:** [[07-porte-tcp-udp|Networking 07]]; RFC 768, 792, 1122, 6335, 9293; `ss(8)`, `ncat(1)`, `connect(2)`, `udp(7)`, `ip-route(8)`  
**Vedi anche:** [[ss-porte|Leggere ss]] · [[dns|DNS]] · [[laboratorio-port-scanner|Port scanner con nc]]
