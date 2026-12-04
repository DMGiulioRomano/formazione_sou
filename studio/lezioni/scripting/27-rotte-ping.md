---
tags:
  - lezione
  - scripting
aliases:
  - Scripting 27 — Rotte e ping
---
# Scripting 27 — Rotte e ping

Lezione extra su **`ip route`** e **`ping`**: da che parte escono i pacchetti, e se dall'altra parte qualcuno risponde. Insieme bastano a dire in quale punto si ferma una rete. Riferimenti: [[ip-addr|Leggere ip addr]], [[nat-port-forwarding|NAT e port forwarding]], `man ip-route`, `man ping`.

Il problema 0 è un giro rapido dei comandi e si può fare subito. I problemi 1 e 3 chiedono la lezione 02, il problema 2 anche la 03.

```sh
./prepara.sh 27 && cd palestra/l27
```

I problemi 1 e 3 usano versioni finte di `ping` e `ip` in `dati/bin`, che si comportano come quelle vere su una rete immaginaria. Per provarle a mano, **in un terminale a parte**:

```sh
export PATH="$PWD/dati/bin:$PATH"
ping -c 3 db01
RETE=senza-dns ping -c 1 example.com
```

Le macchine sono `web01`, `db01`, `nas`, `vecchio` e `ufficio`. La variabile `RETE` sceglie il guasto: `sana`, `senza-rotta`, `gateway-giu`, `gateway-muto`, `isolata`, `senza-dns`, `nome-muto`. Il problema 0 va fatto con i comandi veri.

## La mappa

| # | Problema | Stato |
|---|---|---|
| 0 | Giro rapido — previsioni su `ip route` e `ping` | — |
| 1 | `e-vivo.sh` — risponde, a tratti o per niente | — |
| 2 | `via-di-uscita.sh` — da che parte si esce | — |
| 3 | `dove-si-ferma.sh` — in quale punto è il guasto | — |

---

## Problema 0 — Giro rapido

**Situazione.** Da una macchina non si raggiunge un servizio. Prima di dare la colpa al servizio vuoi sapere da dove escono i pacchetti e fin dove arrivano.

> [!info] Il contesto
> **Lo scenario.** «Non va internet» è la segnalazione più comune e la meno precisa. Il sistemista parte dalla propria macchina e si allontana un passo alla volta.
> - **Rotta** (in inglese *route*, «percorso»): una regola del kernel che dice per quale interfaccia e verso quale vicino mandare i pacchetti diretti a certi indirizzi.
> - **Gateway** (inglese, «porta d'ingresso»): la macchina della tua rete che inoltra i pacchetti verso le altre.
> - **ICMP** (*Internet Control Message Protocol*, «protocollo dei messaggi di controllo»): i messaggi di servizio della rete, fra cui la richiesta di eco e la sua risposta.
>
> **Perché conta.** Chi non guarda in ordine cambia configurazioni a caso, e alla fine non sa più quale modifica ha aggiustato o rotto la rete.

**Compito, prima parte.** Lancia `ip route` e spiega ogni parola delle righe che vedi. Poi, **prima** di lanciare le altre, di' per quale interfaccia esce il pacchetto e se passa dal gateway:

```sh
ip route
ip route get 8.8.8.8
ip route get 10.0.2.2
ip route get 10.0.2.77
ip route get 127.0.0.1
ip route get 10.0.2.15
```

**Compito, seconda parte.** Per ogni riga prevedi se risponde, quanto dura e quale codice stampa:

```sh
ping -c 3 10.0.2.2; echo $?
ping -c 4 -W 1 10.0.2.77; echo $?
ping -c 2 -W 1 10.255.255.1; echo $?
ping -c 1 nonesiste.invalid; echo $?
ping -c 0 127.0.0.1; echo $?
ping -c 1 example.com; echo $?
ping 127.0.0.1                     # poi premi Ctrl+C
echo $?
```

**Verifica.** Si controlla a mano, con Claude. Gli indirizzi sono quelli della rete NAT di `lab-rocky`.

**Dopo.** `10.0.2.77` e `10.255.255.1` non rispondono, ma il messaggio è diverso: chi scrive `Destination Host Unreachable`? Cosa sono `icmp_seq`, `ttl` e `time`? Se un server risponde al ping, il suo sito funziona? E se non risponde, è spento?

---

## Problema 1 — `e-vivo.sh`

**Situazione.** Gli utenti dicono che il database «ogni tanto si pianta». Un collega lo controlla con un ping, vede che riesce e chiude la segnalazione. Vuoi un controllo che distingua «risponde» da «risponde a tratti».

> [!info] Il contesto
> **Lo scenario.** Un cavo difettoso o una rete sovraccarica non fermano la comunicazione: ne perdono dei pezzi. Le connessioni rallentano e si interrompono, e ogni controllo fatto una volta sola dice che è tutto a posto.
> - **Pacchetto perso** (in inglese *packet loss*): una richiesta partita e rimasta senza risposta.
> - **RTT** (*Round Trip Time*, «tempo di andata e ritorno»): quanto passa fra la richiesta e la sua risposta.
> - **Muto**: un host che non risponde. Può essere spento, irraggiungibile, o configurato per ignorare le richieste.
>
> **Perché conta.** Il guasto a tratti è il più difficile da trovare, perché chi lo cerca vede quasi sempre una macchina che funziona.

**Compito.** `./e-vivo.sh HOST [N]` manda `N` richieste (3 se manca) e stampa una riga:

| Situazione | Stampa | Codice |
|---|---|---|
| Rispondono tutte | `HOST ok, media M ms` | 0 |
| Ne manca qualcuna | `HOST instabile, persi P%, media M ms` | 1 |
| Nessuna risposta | `HOST muto` | 2 |
| Non è partita nemmeno una richiesta, per esempio perché il nome non esiste | `HOST errore`, e il motivo su stderr | 3 |
| Argomenti sbagliati, `N` non intero positivo | spiegazione su stderr | 4 |

- `M` è il tempo medio come lo scrive `ping`. `P` è senza decimali: 33.3333 diventa 33.
- Con tre richieste a un host muto, lo script finisce entro 6 secondi.

```sh
./e-vivo.sh db01
```

```text
db01 instabile, persi 33%, media 12.345 ms
```

**Verifica.** `../../verifica.sh 27 1`

> [!question]- Indizio 1
> `ping -c 3 db01; echo $?`: con quale codice esce, se una risposta manca? Il codice da solo basta a distinguere le prime due righe della tabella?

> [!question]- Indizio 2
> Confronta la riga delle statistiche di `db01` e quella di `ufficio`. La percentuale è sempre alla stessa parola? Cosa c'è invece di fisso vicino a lei?

> [!question]- Indizio 3
> Quanto aspetta il finto `nas`, dopo l'ultima richiesta? Anche quello vero fa così. Cerca in `man ping` le opzioni che parlano di tempo: sono due, con la stessa lettera maiuscola e minuscola, e misurano cose diverse.

**Dopo.** Nel giro rapido `ping -c 0` usciva con lo stesso codice di un host muto: cosa ci insegna sui controlli da fare prima? Cosa cambia nel codice di uscita se a `-c` aggiungi `-w`? Perché molti server ignorano il ping, e come li controlleresti? Ci torni nella lezione 21, con `attendi-porta.sh`.

---

## Problema 2 — `via-di-uscita.sh`

**Situazione.** Un portatile ha il cavo, il Wi-Fi e ogni tanto la VPN. Il collega giura di essere «sul cavo», ma il traffico passa da un'altra parte. Le rotte lo dicono, se si leggono nel modo giusto.

> [!info] Il contesto
> **Lo scenario.** Una macchina collegata a più reti ha più di una strada per uscire. Il kernel ne sceglie una sola, con una regola precisa, e non sempre è quella che l'utente immagina.
> - **Rotta predefinita** (in inglese *default*): quella usata quando nessun'altra corrisponde alla destinazione. Di solito è la strada verso internet.
> - **Metrica**: il costo dichiarato di una rotta. A parità di destinazione vince il costo più basso.
> - **VPN** (*Virtual Private Network*, «rete privata virtuale»): un collegamento cifrato che si presenta come un'interfaccia di rete in più.
>
> **Perché conta.** Un traffico che esce dalla porta sbagliata può essere lento, bloccato, o passare in chiaro quando doveva passare dalla VPN.

**Compito.** `ip route | ./via-di-uscita.sh` legge da stdin e stampa la rotta predefinita che il kernel userebbe:

- `GATEWAY INTERFACCIA`, oppure `diretta INTERFACCIA` se la rotta non passa da un gateway.
- Se ce n'è più di una, vince la metrica più bassa. Una rotta senza metrica ha metrica 0.
- Nessuna rotta predefinita: niente su stdout, codice 1.

```sh
./via-di-uscita.sh < dati/rotte-portatile.txt
./via-di-uscita.sh < dati/rotte-vpn.txt
```

```text
10.20.0.254 enp0s31f6
diretta tun0
```

**Verifica.** `../../verifica.sh 27 2`

> [!question]- Indizio 1
> Confronta le rotte predefinite nei file in `dati/`. Il gateway è sempre alla terza parola? La metrica è sempre alla stessa? Cosa c'è sempre subito prima di ciascun valore?

> [!question]- Indizio 2
> Per scegliere la più bassa devi ricordarti qualcosa mentre leggi le righe. Che cosa, e con quale valore parti?

> [!question]- Indizio 3
> 90, 100 e 1024: in che ordine li mette un confronto di testo? E una metrica che non c'è, che valore prende nel tuo confronto?

**Dopo.** Perché `ip route get 8.8.8.8` può rispondere in modo diverso dal tuo script, anche quando il tuo script è giusto? Cerca «longest prefix match». Come fa una VPN a catturare tutto il traffico senza toccare la rotta predefinita? Pensa a `0.0.0.0/1` e `128.0.0.0/1`. Cosa cambierebbe con `ip -j route`?

---

## Problema 3 — `dove-si-ferma.sh`

**Situazione.** «Non va internet.» Vuoi uno script da far lanciare a chi chiama, che segua i tuoi stessi passi e dica in quale punto si ferma la rete.

> [!info] Il contesto
> **Lo scenario.** Chi risponde all'assistenza fa sempre le stesse domande, nello stesso ordine. Uno script le fa meglio di una persona al telefono, e il risultato si può incollare in una segnalazione.
> - **Isolare il guasto**: restringere il punto in cui può trovarsi, escludendo ciò che funziona.
> - **DNS** (*Domain Name System*, «sistema dei nomi di dominio»): il servizio che traduce un nome come `example.com` nel suo indirizzo. Quando si ferma, gli utenti dicono che «non va niente», anche se la rete funziona.
>
> **Perché conta.** Ogni punto ha un responsabile diverso: la tua configurazione, l'apparato in sala, il fornitore, il server dei nomi. Chiamare quello sbagliato fa perdere ore.

**Compito.** `./dove-si-ferma.sh IP NOME`, con un indirizzo e un nome che stanno su internet, controlla quattro punti in ordine e stampa una riga per ciascuno, poi il guasto:

```text
rotta: 192.0.2.1
gateway: risponde
internet: risponde
nomi: risolti
guasto: nessuno
```

| Punto | Cosa controlla | Valori |
|---|---|---|
| `rotta` | C'è una rotta predefinita? | l'indirizzo del gateway, o `assente` |
| `gateway` | Il gateway risponde al ping? | `risponde`, `muto` |
| `internet` | `IP` risponde al ping? | `risponde`, `muto` |
| `nomi` | `NOME` si traduce in un indirizzo? | `risolti`, `non risolti` |

| Guasto | Quando | Codice |
|---|---|---|
| `nessuno` | Da `IP` arriva risposta e `NOME` si risolve | 0 |
| `rotta` | La rotta è assente | 1 |
| `gateway` | Né il gateway né `IP` rispondono | 2 |
| `internet` | Il gateway risponde, `IP` no | 3 |
| `nomi` | `IP` risponde, `NOME` non si risolve | 4 |

- Un gateway muto da solo **non** è un guasto: molti apparati ignorano il ping.
- Trovato il guasto, i punti successivi non si controllano e non si stampano.
- Tutto finisce entro 10 secondi. Argomenti sbagliati: codice 5.

```sh
RETE=senza-dns ./dove-si-ferma.sh 8.8.8.8 example.com
```

**Verifica.** `../../verifica.sh 27 3`. Il correttore prova tutti i valori di `RETE`. Poi provalo sulla rete vera della VM.

> [!question]- Indizio 1
> Prima di scrivere, disegna le domande come un albero: dopo ogni risposta, quali guasti restano possibili? Quando il gateway è muto, puoi già dare un verdetto?

> [!question]- Indizio 2
> `RETE=nome-muto ping -c 1 -W 1 example.com`: il nome si è risolto? Cosa distingue, nei codici di `ping`, «non risponde» da «non so chi sia»?

> [!question]- Indizio 3
> Quanto può durare, al massimo, ciascun controllo? Somma il caso peggiore e confrontalo con il limite.

**Dopo.** Cosa vedi se usi come `IP` un server che ignora il ping, e come rimedieresti? Dove sta scritto quale server DNS usa la tua macchina? Guarda `/etc/resolv.conf` e `nmcli dev show`. Cosa aggiunge `tracepath` al tuo script?

---

## Diario

Domande numerate, risposte e correzioni di questa lezione.

## Sintesi

Da scrivere a lezione finita, con le tue parole.

---

← [[26-memoria-dischi|Lezione 26]] · ↑ [[scripting/00-percorso|Il percorso]]
