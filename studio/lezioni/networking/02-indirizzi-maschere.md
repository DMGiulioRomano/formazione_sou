---
tags:
  - lezione
  - networking
aliases:
  - Networking 02 — Indirizzi e maschere
---
# Networking 02 — Indirizzi e maschere

Il server nuovo risponde a tutti, tranne a uno. Il cavo c'è, l'indirizzo è giusto, eppure una macchina resta fuori. Prima di sospettare il PC di chi chiama si guarda come ogni macchina decide chi è sul suo stesso cavo: l'indirizzo, il prefisso e la maschera. Riferimenti: [[networking/00-percorso|Il percorso]], [[01-un-cavo|Networking 01]], [[14-aritmetica|Scripting 14]] (problema 1), [[27-rotte-ping|Scripting 27]] (problema 0), [[ip-addr|Leggere ip addr]], `man ip-address`, `man ip-route`, `man 3 inet_aton`, `man ping`. Le fonti, con le pagine, sono in fondo.

## La topologia

```text
                 Mac 192.168.56.1
                              │
 ─────┬───────────────────────┴────────────────────────┬───────  gestione 192.168.56.0/24
      │ enp0s8 .10                          enp0s8 .20 │
 ┌────┴───────┐                                  ┌─────┴──────┐
 │  net-arch  │ enp0s9                    enp0s9 │ net-rocky  │
 │   client   ├─────────────[ lan ]──────────────┤   server   │
 └────┬───────┘ .10 (e .150 dal passo 6)     .20 └─────┬──────┘
      │                  192.168.10.0/24               │
      ✕ enp0s3: NAT, cavo staccato                     ✕ enp0s3: NAT, cavo staccato
```

| VM | In questa lezione | `enp0s8`, gestione | `enp0s9`, `lan` |
|---|---|---|---|
| `net-arch` | accesa | `192.168.56.10` | `192.168.10.10/24`; dal passo 6 anche `192.168.10.150/24` |
| `net-rocky` | accesa | `192.168.56.20` | `192.168.10.20/24` |
| `net-debian` | spenta | — | — |

**Stato di partenza.** La fine della [[01-un-cavo|lezione 01]]: il guasto riparato, gli indirizzi di `lan` del passo 4 resi permanenti (il file `10-lan.network` sulla Arch, il profilo `lan` di NetworkManager sulla Rocky), il cavo NAT staccato al client e al server.

## Prima di cominciare

> [!example]- Sul Mac, con le VM spente
> ```sh
> make rete-stato
> QUALI="net-arch net-rocky" NOME=inizio-02 make rete-istantanea
> QUALI="net-arch net-rocky" make rete-avvia
> ```
>
> L'istantanea `inizio-02` è il punto a cui tornare se qualcosa resta storto. Se c'è già da un giro precedente, `rete-istantanea` la rifiuta: salta la riga e torna a quella, a VM spente, con `QUALI="net-arch net-rocky" NOME=inizio-02 make rete-ripristina`.

Poi apri tre terminali, come nella lezione 01: il Mac; la Arch con `ssh remoto@192.168.56.10`, e `su -` per i comandi da root; la Rocky con `ssh remoto@192.168.56.20`, dove i comandi da root passano da `sudo`.

> [!example]- Sul Mac: il punto di partenza
> ```sh
> for h in 10 20; do ssh remoto@192.168.56.$h 'hostname; ip -br addr show enp0s9'; done
> ```
>
> Devono comparire `192.168.10.10/24` sulla Arch e `192.168.10.20/24` sulla Rocky. Se manca un indirizzo, rifai il passo 4 della lezione 01.

## La mappa

| # | Passo | Stato |
|---|---|---|
| 1 | Leggere un indirizzo | — |
| 2 | Sul cavo o no | — |
| 3 | Tre modi di non arrivare | — |
| 4 | Gli zeri davanti | — |
| 5 | Una rete più grande | — |
| 6 | Due indirizzi su una scheda | — |
| G | Il guasto: la contabilità | — |

---

## 1. Leggere un indirizzo

**Situazione.** Nell'inventario il server è scritto `192.168.10.20/24`. Prima di cercare guasti vuoi saper leggere da solo tutto ciò che quella scritta contiene, e ritrovarlo in ciò che mostra il kernel.

> [!info] Il contesto
> **Lo scenario.** Un indirizzo con il suo prefisso dice due cose: chi è la macchina, e quali altre macchine considera sul suo stesso cavo. Il secondo pezzo è quello che si sbaglia più spesso.
> - **Prefisso** (`/24`): quanti bit dell'indirizzo, da sinistra, indicano la rete. La barra viene dal **CIDR** (*Classless Inter-Domain Routing*, «instradamento fra domini senza classi», 1993): prima il confine era fissato dalla *classe* dell'indirizzo, A, B o C, letta dal primo byte.
> - **Maschera di rete** (*netmask*): lo stesso confine scritto come un indirizzo, con 1 sui bit della rete e 0 su quelli dell'host. «Maschera» perché, in AND con l'indirizzo, copre la parte dell'host e lascia vedere solo la rete.
> - **Indirizzo di rete** e **indirizzo di broadcast**: il primo e l'ultimo del blocco. Il broadcast IP vuol dire «tutte le macchine di questa rete»: sul cavo diventa una trama verso `ff:ff:ff:ff:ff:ff`, il broadcast della lezione 01.
> - `ip` mostra il prefisso, non la maschera. La maschera la stampava `ifconfig`, nato con lo Unix di Berkeley negli anni '80, che su Linux è stato sostituito da `ip`, del pacchetto iproute2 (1999).
>
> **Perché conta.** L'inventario può sbagliare: la riga `inet` è ciò che il kernel usa davvero.

**Previsione.** Dal solo `192.168.10.20/24`: quale maschera, quale indirizzo di rete, quale broadcast, quanti indirizzi per le macchine? Poi: quali di questi numeri ritroverai nell'uscita dei comandi qui sotto, e in quale riga?

> [!example]- Sulla Arch
> ```sh
> ip -4 addr show enp0s9
> ip -4 route show dev enp0s9
> ```
>
> `-4`: solo IPv4. Le righe di IPv6 arrivano con la lezione 10.

> [!example]- Sulla Rocky
> ```sh
> ip -4 addr show enp0s9
> ip -4 route show dev enp0s9
> ```

> [!check]- Verifica
> Sulle due macchine la riga `inet` ha il prefisso `/24` e, dopo `brd`, il broadcast `192.168.10.255`; la rotta comincia con l'indirizzo di rete, `192.168.10.0/24`. La maschera, `255.255.255.0`, non compare: la ricavi tu dal prefisso. Sulla Rocky la riga `inet` ha anche `noprefixroute` e la rotta finisce con `metric`: li hai visti alla lezione 01. Il `brd` non lo calcola il kernel: glielo passa chi aggiunge l'indirizzo, qui `systemd-networkd` e NetworkManager. Al passo 5 lo passerai tu.

---

## 2. Sul cavo o no

**Situazione.** Prima di mandare un pacchetto, il kernel della Arch decide: la destinazione è sul cavo, e allora le manda la trama direttamente, oppure no. Vuoi sentire questa decisione dal kernel, senza mandare niente.

> [!info] Il contesto
> **Lo scenario.** È la prima domanda quando un pacchetto «non parte»: il kernel sa da quale scheda farlo uscire? Prima di guardare il cavo, si guarda la decisione.
> - **Rotta connessa** (*connected route*): la rete di un tuo indirizzo, raggiungibile direttamente dalla scheda. In `ip route` ha `proto kernel` e `scope link`: l'ha messa il kernel (sulla Rocky NetworkManager, per via di `noprefixroute`) e vale sul *link*, il collegamento diretto.
> - **Gateway** (inglese, «varco»): il router a cui si consegnano i pacchetti per le reti che non sono sul cavo. In `ip route` compare dopo `via`. Qui non ce n'è nessuno: manca la riga `default`.
> - **`ip route get`**: chiede al kernel quale strada prenderebbe un pacchetto verso una destinazione, e la stampa come la vede il kernel. Non manda niente: lo dice `man ip-route`.
> - **Tabella `local`**: le rotte verso gli indirizzi della macchina stessa e i loro broadcast. `ip route` mostra la tabella `main`; la `local` la tiene il kernel da solo.
>
> **Perché conta.** Se il kernel non trova una strada, nessun pacchetto arriva al cavo, e nessuno dall'altra parte può accorgersi di niente.

**Previsione.** Sulla Arch, per ognuna di queste cinque destinazioni: `ip route get` risponderà con una scheda, con un errore o con qualcos'altro?

- `192.168.10.20`, il server;
- `192.168.10.200`, dove non c'è nessuna macchina;
- `192.168.10.255`;
- `192.168.20.20`, un indirizzo della rete `srv` della lezione 03;
- `192.168.10.10`, la Arch stessa.

> [!example]- Sulla Arch
> ```sh
> ip route get 192.168.10.20
> ip route get 192.168.10.200
> ip route get 192.168.10.255
> ip route get 192.168.20.20
> ip route get 192.168.10.10
> ip route show table local
> ```

> [!check]- Verifica
> `192.168.10.20` e `192.168.10.200` ricevono la stessa risposta, `dev enp0s9 src 192.168.10.10`. Quella per `192.168.10.255` comincia con `broadcast`; quella per `192.168.10.10` con `local`, e la scheda è `lo`. Per `192.168.20.20` risponde `RTNETLINK answers: Network is unreachable`. In `ip route show table local` ritrovi l'indirizzo della Arch e il suo broadcast. `uid` e la riga `cache` non servono qui.

---

## 3. Tre modi di non arrivare

**Situazione.** Ora i pacchetti li mandi davvero, verso tre di quelle destinazioni, e dalla Rocky ascolti il cavo. Per ogni ping vuoi sapere cosa è uscito dalla Arch, e chi ti ha risposto.

> [!info] Il contesto
> **Lo scenario.** Un ping che fallisce non fallisce sempre allo stesso modo. Il messaggio, il tempo che ci mette e il codice di uscita dicono dove si è fermato.
> - **ICMP** (*Internet Control Message Protocol*, RFC 792, 1981): i messaggi di servizio di IP. `ping` manda un *echo request* e aspetta un *echo reply*; anche gli errori di consegna viaggiano come messaggi ICMP.
> - **Chiamata di sistema** (*system call*): il modo in cui un programma chiede qualcosa al kernel, per esempio di mandare un pacchetto. Se il kernel rifiuta, la chiamata torna con un codice d'errore, `errno`, e il programma lo stampa come frase.
> - **Codice di uscita** di `ping` (`man ping`, «EXIT STATUS»): 0 se è arrivata almeno una risposta, 1 se non ne è arrivata nessuna, 2 per gli altri errori.
>
> **Perché conta.** Dal modo in cui fallisce un ping capisci se il pacchetto è uscito dalla macchina oppure no.

**Previsione.** Per ognuno dei tre ping: quale messaggio stampa, dopo quanto tempo, con quale codice di uscita? Cosa vedrà `tcpdump` sulla Rocky? E ogni messaggio d'errore: chi lo scrive, e su quale macchina?

> [!example]- Sulla Rocky: lascialo acceso
> ```sh
> sudo tcpdump -n -e -i enp0s9 arp or icmp
> ```
>
> La prima riga, `dropped privs to tcpdump`, dice che `tcpdump` ha aperto la scheda da root e poi è passato a un utente senza privilegi.

> [!example]- Sulla Arch
> ```sh
> ping -c 3 192.168.10.20; echo "codice $?"
> ping -c 3 192.168.10.200; echo "codice $?"
> ping -c 3 192.168.20.20; echo "codice $?"
> ```

> [!check]- Verifica
> Il primo risponde, codice 0. Il secondo stampa tre righe `From 192.168.10.10 icmp_seq=… Destination Host Unreachable`, insieme, dopo circa tre secondi, e chiude con il codice 1; sulla Rocky arrivano tre richieste ARP per `192.168.10.200` verso `Broadcast`, una al secondo, e nessuna risposta. Il terzo stampa subito `ping: connect: Network is unreachable`, codice 2, e sulla Rocky non arriva niente. Fermato `tcpdump`, confronta i tre casi con le risposte di `ip route get` al passo 2.

---

## 4. Gli zeri davanti

**Situazione.** L'inventario degli indirizzi è un foglio di calcolo. Per ordinarlo bene, qualcuno ha scritto ogni byte con tre cifre: il server è `192.168.010.020`. Un collega copia l'indirizzo dal foglio e lo incolla in un ping.

> [!info] Il contesto
> **Lo scenario.** Gli zeri davanti si mettono perché un foglio di calcolo o `sort` ordinano il testo carattere per carattere: senza zeri `192.168.10.100` viene prima di `192.168.10.20`. Con tre cifre per byte l'ordine del testo coincide con quello dei numeri.
> - **IPAM** (*IP Address Management*, «gestione degli indirizzi IP»): l'inventario di quale indirizzo è di chi. Nelle reti piccole è spesso un foglio di calcolo.
> - **Notazione decimale puntata** (*dotted-decimal notation*): quattro numeri decimali separati da punti, uno per byte. È solo un modo di scrivere un numero di 32 bit.
> - **`inet_aton`** (*Internet address, ASCII to network*, «dal testo all'indirizzo»): la funzione della libreria C che trasforma il testo in un indirizzo. Viene dallo Unix di Berkeley, come i socket, e `ping` la usa per i nomi che sono già indirizzi.
>
> **Perché conta.** Un indirizzo copiato da un documento può portare a un'altra macchina senza nessun messaggio d'errore.

**Previsione.** La Arch lancia i comandi qui sotto. Per ciascuno: a quale indirizzo va davvero il pacchetto, e cosa stampa?

> [!example]- Sulla Arch
> ```sh
> ping -c 3 192.168.10.020
> ping -c 3 192.168.010.020
> getent ahosts 192.168.010.020
> ```
>
> `getent ahosts` chiede alla libreria C di trasformare il testo in indirizzo, come fa `ping`, e stampa il risultato senza mandare niente.

> [!check]- Verifica
> La prima riga del primo ping mostra fra parentesi l'indirizzo vero: non è `192.168.10.20`. Il secondo ping non arriva a stamparlo; `getent` sì. Confronta byte per byte i due indirizzi con quello che volevi, e i due messaggi con quelli del passo 3. Poi leggi la sezione DESCRIPTION di `man 3 inet_aton`: quale regola hai visto all'opera, e dove l'avevi già incontrata in bash?

---

## 5. Una rete più grande

**Situazione.** L'ufficio cresce: 300 postazioni non entrano in un `/24`. Il responsabile della rete propone un `/23` e, per una prova, ti dà un indirizzo da mettere sulla Arch: `192.168.11.77/23`. Prima di toccare il server vuoi sapere in quale rete cade, e cosa cambia per la Arch.

> [!info] Il contesto
> **Lo scenario.** Allargare una rete vuol dire accorciare il prefisso: un bit in meno per la rete, il doppio degli indirizzi. Durante il passaggio la rete vecchia e quella nuova convivono.
> - **Sottorete** (*subnet*, RFC 950, 1985): un blocco di indirizzi con gli stessi bit di rete. Con un prefisso che non è multiplo di 8, il confine passa in mezzo a un byte.
> - **Corrispondenza del prefisso più lungo** (*longest prefix match*): se più rotte comprendono la stessa destinazione, il kernel sceglie quella con il prefisso più lungo, cioè la più precisa. Lo nomina il «Dopo» del problema 2 di [[27-rotte-ping|Scripting 27]].
> - **`brd +`**: in `ip addr add`, fa calcolare a `ip` il broadcast dal prefisso (`man ip-address`). Senza, l'indirizzo resta senza broadcast.
>
> **Perché conta.** Le maschere sbagliate nascono quasi sempre da un conto fatto a mente su un byte che non è né 0 né 255.

**Previsione.** Dopo l'`ip addr add` qui sotto: quale riga nuova comparirà in `ip route`, con quale indirizzo di rete? Quale `brd`? Poi, con le due reti insieme: da quale indirizzo della Arch partirà un pacchetto per `192.168.10.20`, e da quale uno per `192.168.11.5`?

> [!example]- Sulla Arch, come root
> ```sh
> ip addr add 192.168.11.77/23 brd + dev enp0s9
> ip -4 addr show enp0s9
> ip route
> ip route get 192.168.10.20
> ip route get 192.168.11.5
> ```
>
> Poi togli l'indirizzo di prova:
>
> ```sh
> ip addr del 192.168.11.77/23 dev enp0s9
> ip route
> ```
>
> Un indirizzo aggiunto con `ip addr add` esiste solo nel kernel: nessun file lo ricorda, e al riavvio `systemd-networkd` rimette solo ciò che è scritto nei suoi file.

> [!check]- Verifica
> In `ip route` compare una seconda rotta su `enp0s9`, con `/23`, la rete che hai calcolato e `src 192.168.11.77`; la prima resta. La risposta di `ip route get` per `192.168.10.20` ha `src 192.168.10.10`; quella per `192.168.11.5`, `src 192.168.11.77`. Dopo `ip addr del` la seconda rotta sparisce da sola. Se la rete non è quella che avevi calcolato, rifai il conto in binario sul solo terzo byte.

---

## 6. Due indirizzi su una scheda

**Situazione.** La contabilità ha un PC con l'indirizzo `192.168.10.150`. Nel banco non c'è una VM in più: la Arch fa anche da contabilità, con un secondo indirizzo sulla stessa scheda. L'indirizzo resta fino alla fine della lezione.

> [!info] Il contesto
> **Lo scenario.** Sui server più indirizzi sulla stessa scheda sono normali: uno per servizio, oppure un indirizzo «di servizio» che passa da un server all'altro quando il primo si guasta, il *VIP* (*virtual IP*, «IP virtuale»).
> - **Indirizzo secondario** (`secondary`): un altro indirizzo nella stessa rete di uno che la scheda ha già, il *primario*.
> - **Alias** (`enp0s9:1`): il vecchio modo di `ifconfig` per avere più indirizzi, una scheda finta per ogni indirizzo. Con `ip` non serve più, ma il nome si trova ancora nelle guide.
> - **Indirizzo di origine** (*source address*): l'indirizzo del mittente scritto nel pacchetto. Lo sceglie il kernel, con il `src` della rotta, oppure il programma: per `ping`, l'opzione `-I`.
>
> **Perché conta.** Per il resto della rete un indirizzo è una macchina: due indirizzi sulla stessa scheda sembrano due macchine.

**Previsione.** Aggiungi `192.168.10.150/24` alla Arch. Cosa cambia in `ip route`? Da quale indirizzo partirà un ping normale verso il server? Con `ping -I 192.168.10.150`, quali indirizzi vedrà `tcpdump` sulla Rocky, e cosa conterrà alla fine la tabella dei vicini della Rocky?

> [!example]- Sulla Arch, come root
> ```sh
> ip addr add 192.168.10.150/24 brd + dev enp0s9
> ip -4 addr show enp0s9
> ip route
> ip route get 192.168.10.20
> ```

> [!example]- Sulla Rocky: lascialo acceso
> ```sh
> sudo tcpdump -n -e -i enp0s9 arp or icmp
> ```

> [!example]- Sulla Arch
> ```sh
> ping -c 2 -I 192.168.10.150 192.168.10.20
> ```

> [!example]- Sulla Rocky, fermato `tcpdump`
> ```sh
> ip neigh show dev enp0s9
> ```

> [!check]- Verifica
> `192.168.10.150` compare con `secondary`, e `ip route` non cambia. Il ping con `-I` risponde. Nella cattura il mittente è `192.168.10.150`, e c'è anche uno scambio ARP che riguarda `192.168.10.150`: guarda chi chiede, e perché. Nella tabella dei vicini della Rocky, `192.168.10.150` ha il MAC della scheda 3 della Arch, `08:00:27:00:0a:03`: se c'è ancora `192.168.10.10`, ha lo stesso MAC.

---

## Il guasto: la contabilità

**Situazione.** Venerdì sera un collega ha rifatto la configurazione di rete del server partendo dal modello di un'altra filiale, e ha ricontrollato l'indirizzo: `192.168.10.20`, giusto. Lunedì tutti lavorano. Solo la contabilità chiama: «il server a me non risponde».

> [!info] Il contesto
> **Lo scenario.** «Funziona per tutti tranne uno» è il guasto che fa perdere più tempo: il server è acceso, il cavo c'è, gli altri lavorano. Si comincia a sospettare il PC di chi chiama.
> - **Modello** (*template*): una configurazione scritta una volta e copiata su molte macchine, spesso con uno strumento di automazione come Ansible. Ogni valore del modello va bene dove è nato, non per forza altrove.
> - **Segnalazione** (*ticket*): la richiesta d'aiuto registrata. La prima cosa da scriverci è cosa distingue chi funziona da chi no.
>
> **Perché conta.** Quando una cosa va per alcuni e non per altri, la differenza fra i due casi è la prima pista.

> [!example]- Sul Mac: prepara il guasto
> ```sh
> LEZIONE=02 make rete-guasto
> ```
>
> Il kit entra nel server dalla rete di gestione, come ha fatto il collega, e `sudo` ti chiede la password di `remoto`. Non aprire `lab/networking/guasti/02.sh`: è la soluzione.

**Il sintomo.** Sulla Arch, prima controlla che ci siano tutti e due gli indirizzi: `ip -br addr show enp0s9` deve mostrare `192.168.10.10/24` e `192.168.10.150/24`. Se `.150` manca, rimettilo come al passo 6. Poi, uno dopo l'altro e in quest'ordine:

```sh
ping -c 3 192.168.10.20
ping -c 3 -I 192.168.10.150 192.168.10.20
```

Il primo è un collega qualsiasi, il secondo la contabilità. L'ordine conta: se la Arch non conosce ancora il MAC della Rocky, per esempio dopo un riavvio o dopo `ip neigh flush`, il ping da `.150` lanciato per primo stampa un messaggio diverso. Ci torni nel «Dopo».

**Compito.** Trova perché il server non risponde alla contabilità, riparalo in modo che la riparazione resti dopo un riavvio, e dimostra che funziona. La configurazione della Arch è giusta: non va cambiata. Valgono «Indizi» e «Comandi e soluzioni» della Modalità problema: niente soluzione, un indizio alla volta.

**Verifica.** Dalla Arch rispondono tutti e due i ping del sintomo. Poi riavvia la Rocky con `sudo systemctl reboot`, aspetta che SSH risponda, e rifai i due ping: rispondono ancora.

> [!question]- Indizio 1
> Il problema è della contabilità o del server? Ascolta con `tcpdump` sulla Rocky mentre la Arch rifà i due ping: cosa arriva, e cosa riparte?

> [!question]- Indizio 2
> Per rispondere, la Rocky deve prendere la stessa decisione che la Arch prende prima di ogni pacchetto. Al passo 2 hai chiesto quella decisione alla Arch: chiedila alla Rocky, per ognuno dei due mittenti.

> [!question]- Indizio 3
> Quali indirizzi comprende la rotta che la Rocky usa per tornare a `192.168.10.10`? Scrivi in binario l'ultimo byte di `.10` e di `.150`, sotto il prefisso della Rocky, come al passo 5.

> [!question]- Indizio 4
> Il prefisso della Rocky viene dal profilo di NetworkManager che hai creato al passo 4 della lezione 01. Per cambiare un profilo che esiste già, cerca in `man nmcli` il comando della sezione «connection» che lo modifica. Un profilo cambiato vale da quando lo riattivi.

**Dopo.** Una domanda alla volta, a guasto risolto.

1. Perché la Rocky rispondeva a `192.168.10.10` e non a `192.168.10.150`? Quali indirizzi della `192.168.10.0/24` avrebbero avuto risposta dal server guasto, e quali no?
2. Durante il guasto la Arch non ha ricevuto nessun errore, solo silenzio, eppure `tcpdump` mostrava le richieste di `.150` arrivare alla Rocky. Rifai il guasto (`LEZIONE=02 make rete-guasto`). Sulla Rocky azzera i contatori del kernel con `nstat -n`, fai rifare alla Arch il ping da `.150`, poi guarda con `nstat` quali contatori sono saliti. Fin dove è arrivata la richiesta dentro il kernel della Rocky? La Rocky ha mai costruito una risposta? E perché non ha mandato un errore alla Arch? Se compare un contatore con `ReversePath` nel nome, il nome da cercare è *reverse path filter*. Il prefisso `TcpExt` è storico: quel gruppo di contatori non riguarda solo TCP.
3. Con il guasto ancora presente, aspetta una decina di secondi da quando `rete-guasto` ha finito. Poi svuota la tabella dei vicini della Arch (`ip neigh flush dev enp0s9`, da root) e lancia il ping da `.150`, senza quello da `.10`. Cosa cambia nel messaggio? Chi scrive la riga `From`, e perché c'è scritto `.10`? Sulla Rocky arrivano le richieste ARP: perché non risponde, se l'indirizzo chiesto è il suo? Se invece vedi solo silenzio, ascolta con `tcpdump` sulla Arch mentre rilanci `rete-guasto`: chi dice alla Arch il MAC della Rocky, e quando? Poi ripara di nuovo.
4. Se la Rocky avesse avuto una rotta `default` verso un router, dove sarebbe andata la risposta per `.150`? Il guasto sarebbe stato più facile o più difficile da trovare?
5. In un ufficio vero, come trovi tutte le macchine colpite dal guasto senza provarle una per una?

---

## Tornare allo stato di partenza

- Il guasto lo togli con la riparazione che hai trovato, e resta: la lezione finisce con il server sano.
- Sulla Arch togli l'indirizzo della contabilità, che serviva solo qui.
- Poi spegni le VM.

> [!example]- Sulla Arch, come root
> ```sh
> ip addr del 192.168.10.150/24 dev enp0s9
> ip -br addr show enp0s9
> ```
>
> Resta solo `192.168.10.10/24`: è lo stato da cui parte la lezione 03.

> [!example]- Sul Mac
> ```sh
> make rete-spegni
> ```

Se qualcosa resta storto, torna all'inizio della lezione: l'istantanea riporta le due VM com'erano alla fine della lezione 01.

> [!example]- Sul Mac, a VM spente
> ```sh
> QUALI="net-arch net-rocky" NOME=inizio-02 make rete-ripristina
> ```

## Da verificare al primo giro

I comandi della Arch li ho collaudati in network namespace: due macchine finte con le schede dei passi, collegate a un bridge Linux che fa da switch, con iproute2 6.1, iputils 20240117 e `tcpdump` 4.99.4. La Rocky l'ho rifatta in emulazione, con una Rocky 9.9 da immagine cloud (NetworkManager 1.54.4, iproute 6.17, iputils 20210202, `tcpdump` 4.99.0), le schede negli slot di VirtualBox e i profili `gestione` e `lan` della lezione 01. Lì ho provato i passi 1 e 3 dal lato della Rocky, lo script del guasto, il sintomo, i comandi degli indizi, la riparazione e la variante del «Dopo» 3.

Al secondo collaudo ho rifatto tutta la lezione da studente, con la Arch in un network namespace attaccato allo stesso switch della Rocky emulata e il cavo NAT della Rocky staccato. Ho provato tutti i passi, i messaggi d'errore dello script del guasto, la riparazione con il riavvio, e una riparazione che non resta al riavvio: la Verifica la boccia. Sulle VM restano da vedere:

- Sulla Arch, le righe di `ip -4 addr` e `ip -4 route` scritte da `systemd-networkd`, e i messaggi del suo `ping`, più recente di quello del collaudo.
- Che `192.168.10.150` resti sulla Arch fino al riavvio. `systemd-networkd` toglie gli indirizzi che non sono nei suoi file quando riparte o riconfigura la scheda (`KeepConfiguration=`, in `man systemd.network`): per questo il sintomo dice di controllarlo.
- Sulla Rocky, che `rp_filter` valga 1 anche nella 9.8: `sysctl net.ipv4.conf.enp0s9.rp_filter`. Nella 9.9 vale 1, e da quel valore dipendono le risposte ai «Dopo» 2 e 3: se nella 9.8 è diverso, dimmelo.
- Sul Mac, che lo script del guasto chieda la password di `sudo` una volta sola. Se `ssh` chiede di accettare la chiave della Rocky, rispondi `yes`: vuol dire che la chiave salvata nella lezione 01 non c'è più.
- Che il guasto dia gli stessi sintomi del collaudo.

## Fonti

- Pagine di manuale: `ip-address(8)`, `broadcast` con `+`, `secondary`, `noprefixroute`; `ip-route(8)`, «Route tables» per le tabelle `main` e `local`, `ip route get` («no packets are actually sent»), `protocol kernel` e `scope`; `inet_aton(3)`, DESCRIPTION, per le forme che accetta; `ping(8)`, `-I` ed EXIT STATUS; `systemd.network(5)`, `Broadcast=` (vero di serie) e `KeepConfiguration=`; `nmcli(1)`, `connection modify` e `connection up`; `nstat(8)`, `-n` e i contatori del kernel, per il «Dopo» 2.
- RFC 791 (1981), IPv4 e le classi; RFC 950 (1985), le sottoreti e la maschera; RFC 4632, il CIDR, che sostituisce la RFC 1519 del 1993; RFC 792, ICMP; RFC 3704, il controllo dell'indirizzo di origine, per i «Dopo» 2 e 3.
- Peterson e Davie, *Computer Networks: A Systems Approach*, edizione libera online: §3.3.4, «Datagram Forwarding in IP», per la decisione fra consegna diretta e router; §3.3.5, «Subnetting and Classless Addressing», con «IP Forwarding Revisited» per il prefisso più lungo; §3.3.8, ICMP.
- Dordal, *An Introduction to Computer Networks*: cap. 7, «IP version 4»; cap. 10, «Large-Scale IP Routing», per il CIDR.

## Diario

Domande numerate, risposte e correzioni dei passi. Per il guasto: sintomi, ipotesi, indizi usati e cosa me l'ha fatto capire.

## Sintesi

Da scrivere a lezione finita, con le tue parole.

---

← [[01-un-cavo|Lezione 01 — Due macchine, un cavo]] · → Lezione 03 — Il router (in preparazione) · ↑ [[networking/00-percorso|Il percorso]] · [[mappa-networking|Networking]]
