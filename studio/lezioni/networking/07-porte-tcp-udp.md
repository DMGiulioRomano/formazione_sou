---
tags:
  - lezione
  - networking
aliases:
  - Networking 07 — Porte, TCP e UDP
---
# Networking 07 — Porte, TCP e UDP

Un collega ha messo in prova sulla Rocky la bacheca della filiale, e ti scrive: «il servizio è acceso, ma da fuori non risponde. Sul server funziona». Ha ragione su tutte e due le cose. La strada fra le macchine la conosci dalla lezione 03, i nomi dalla 06; resta l'ultimo pezzo, quello fra il kernel del server e il programma. Un servizio che non risponde può farlo in modi diversi, e ogni messaggio d'errore dice **chi ha risposto**, o che non ha risposto nessuno. In questa lezione costruisci la tabella che lega le due cose, una riga alla volta. Riferimenti: [[networking/00-percorso|Il percorso]], [[06-dns|Networking 06]], [[porte-tcp-udp|Porte, TCP e UDP]], [[ss-porte|Leggere ss]], `man ss`, `man ncat`, `man tcpdump`, `man systemd.service`. Le fonti, con le pagine, sono in fondo.

## La topologia

```text
                              Mac 192.168.56.1
                                     │
 ──┬─────────────────────────┬───────┴────────────────┬───── gestione 192.168.56.0/24
   │ enp0s8 .10              │ enp0s8 .30             │ enp0s8 .20
┌──┴─────────┐       ┌───────┴────────┐         ┌─────┴──────┐
│  net-arch  │       │   net-debian   │         │ net-rocky  │
│   client   │       │ router, DHCP   │         │ sito :80   │
│            │       │ e DNS :53      │         │ bacheca    │
│            │       │                │         │      :8080 │
└──┬─────────┘       └─┬────────────┬─┘         └─────┬──────┘
   │ enp0s9 .10     .1 │ enp0s9     │ .1 enp0s10      │ enp0s9 .20
   └─────[ lan ]───────┘            └─────[ srv ]─────┘
     192.168.10.0/24                  192.168.20.0/24
```

| VM | In questa lezione | `enp0s8`, gestione | `enp0s9` | `enp0s10` |
|---|---|---|---|---|
| `net-arch` | il client: è da qui che il servizio «non risponde» | `192.168.56.10` | `lan`, `192.168.10.10/24` dal DHCP | — |
| `net-debian` | il router in mezzo: è da qui che guardi passare i pacchetti | `192.168.56.30` | `lan`, `192.168.10.1/24` | `srv`, `192.168.20.1/24` |
| `net-rocky` | il server: il sito della lezione 06 e la bacheca | `192.168.56.20` | `srv`, `192.168.20.20/24` | — |

**Stato di partenza.** La fine della [[06-dns|lezione 06]]: `sito.service` serve la pagina sulla porta 80 della Rocky e riparte da solo; il router fa da DHCP e da DNS; le tre macchine chiedono i nomi a lui. Il firewall della Rocky, `firewalld`, è acceso dalla lezione 03 e lascia passare il web. `net-arch2` resta spenta.

**Cosa serve da internet.** Niente.

## Prima di cominciare

> [!example]- Sul Mac, con le VM spente
> ```sh
> make rete-stato
> NOME=inizio-07 make rete-istantanea
> make rete-avvia
> ```
>
> `rete-stato` deve dare tutte le VM `poweroff`. Se `inizio-07` c'è già da un giro precedente, `rete-istantanea` la rifiuta: salta la riga e torna a quella, a VM spente, con `NOME=inizio-07 make rete-ripristina`.

Poi apri cinque terminali: il Mac; la Arch, con `ssh remoto@192.168.56.10`; la Rocky, con `ssh remoto@192.168.56.20`; due sulla Debian, con `ssh remoto@192.168.56.30`, uno per `tcpdump` e uno per i comandi. Sulla Arch questa volta non serve root: chiunque può aprire una connessione.

**La bacheca.** Sulla Rocky la metti come l'ha lasciata il collega. Se leggendola vedi qualcosa che non ti torna, segnatelo e non correggerlo: è la lezione.

> [!example]- Sulla Rocky
> ```sh
> sudo mkdir -p /srv/bacheca
> echo 'Bacheca della filiale' | sudo tee /srv/bacheca/index.html
> sudo tee /etc/systemd/system/bacheca.service << 'FINE'
> [Unit]
> Description=Bacheca della filiale
>
> [Service]
> ExecStart=/usr/bin/python3 -m http.server 8080 --bind 127.0.0.1 --directory /srv/bacheca
> DynamicUser=yes
>
> [Install]
> WantedBy=multi-user.target
> FINE
> sudo systemctl daemon-reload
> sudo systemctl start bacheca
> sleep 5; curl -sS -m 5 http://127.0.0.1:8080/; echo "codice $?"
> ```
>
> È lo stesso server web di Python della lezione 06, su un'altra porta. L'ultima riga stampa `Bacheca della filiale`, codice 0: sul server funziona, come dice il collega. Se esce codice 7 il programma sta ancora partendo: aspetta qualche secondo e ripeti l'ultima riga.

**La tabella.** Copiala nel Diario, vuota. Ogni passo ti dà una riga: scrivila tu, con parole tue, prima di passare al passo dopo. In fondo al passo 8 ce n'è una piena, per confronto.

| Esito | Che cosa vede il client | Che cosa passa sul cavo | Chi ha risposto | Che cosa ne deduci |
|---|---|---|---|---|
| Riuscita | | | | |
| Irraggiungibile | | | | |
| Rifiutata | | | | |
| Scaduta | | | | |

**Se rifai un passo.** I passi si reggono uno sull'altro: il 4 comincia dal firewall aperto nel 3, il 5 dalla bacheca del 4. Se ti perdi, sulla Rocky `sudo ss -tlnp` e `sudo firewall-cmd --list-ports` dicono a che punto sei. Il passo 6 mette sul router una rotta di prova, che un riavvio cancella.

## La mappa

| # | Passo | Stato |
|---|---|---|
| 1 | Chi ascolta | — |
| 2 | Riuscita | — |
| 3 | Irraggiungibile | — |
| 4 | Rifiutata | — |
| 5 | L'indirizzo di ascolto | — |
| 6 | Scaduta | — |
| 7 | UDP: il silenzio | — |
| 8 | L'ordine dei controlli | — |
| G | Il guasto: sul server si apre | — |

---

## 1. Chi ascolta

**Situazione.** Prima di provare la bacheca da fuori, chiedi al server chi è pronto a rispondere, su quale porta e a chi. È una domanda a cui il server sa rispondere con certezza, senza mandare un pacchetto.

> [!info] Il contesto
> **Lo scenario.** Su un server girano molti programmi, e l'indirizzo è uno. L'indirizzo trova la macchina; serve un secondo numero per trovare il programma.
> - **Porta** (*port*): un numero da 1 a 65535 scritto in ogni pacchetto TCP o UDP, quella di destinazione e quella di origine. La 80 è il web, la 22 SSH, la 53 il DNS.
> - **TCP** (*Transmission Control Protocol*, «protocollo di controllo della trasmissione», 1981, oggi RFC 9293): apre una connessione, numera i byte, rimanda quelli persi.
> - **UDP** (*User Datagram Protocol*, «protocollo dei datagrammi per l'utente», RFC 768, 1980): manda un pacchetto e non tiene il conto di niente. Le porte dei due sono separate: 53 TCP e 53 UDP sono due porte diverse.
> - **Socket** («presa»): il punto in cui un programma si attacca alla rete, e che il kernel gli tiene. **In ascolto** (*listening*) vuol dire che il programma ha chiesto al kernel: «le connessioni per questo indirizzo e questa porta dalle a me».
>
> **Perché conta.** «Il servizio è acceso» e «il servizio ascolta dove serve» sono due affermazioni diverse. La seconda si controlla con un comando.

**Previsione.** Quali porte TCP saranno in ascolto sulla Rocky? Per ognuna: chi la può raggiungere, la Arch o solo la Rocky stessa? Guarda anche il file della bacheca che hai appena scritto.

> [!example]- Sulla Rocky
> ```sh
> systemctl is-active bacheca
> sudo ss -tlnp
> sudo ss -ulnp
> systemctl status --no-pager -n 0 $(pgrep -f 'http.server 8080')
> ```
>
> `ss` (*socket statistics*) elenca i socket che il kernel tiene in questo momento. `-t` TCP, `-u` UDP, `-l` solo quelli in ascolto (*listening*), `-n` numeri al posto dei nomi, `-p` il programma (*process*): per vedere quello degli altri utenti serve `sudo`. L'ultima riga dà a `systemctl status` il numero di un processo al posto del nome di un servizio.

> [!check]- Verifica
> `is-active` dice `active`. Fra le righe TCP ci sono queste tre, in un ordine che può cambiare a ogni avvio:
>
> ```text
> State  Recv-Q Send-Q Local Address:Port Peer Address:PortProcess
> LISTEN 0      128          0.0.0.0:22        0.0.0.0:*    users:(("sshd",pid=…,fd=7))
> LISTEN 0      5            0.0.0.0:80        0.0.0.0:*    users:(("python3",pid=…,fd=3))
> LISTEN 0      5          127.0.0.1:8080      0.0.0.0:*    users:(("python3",pid=…,fd=3))
> ```
>
> Di ogni riga guarda tre cose: **il programma**, in fondo; **la porta**, dopo i due punti; **l'indirizzo**, prima dei due punti. L'indirizzo è quello su cui il programma accetta di essere chiamato:
>
> | Indirizzo | Chi lo raggiunge |
> |---|---|
> | `0.0.0.0` | chiunque arrivi a uno qualsiasi degli indirizzi IPv4 della macchina |
> | `[::]` | lo stesso, per IPv6: è la seconda riga di `sshd` |
> | `*` | tutti e due insieme: un socket IPv6 che riceve anche le chiamate IPv4. Molti server web compaiono così, e una riga `0.0.0.0` non c'è |
> | `192.168.20.20` | solo chi chiama quell'indirizzo |
> | `127.0.0.1` | solo i programmi della macchina stessa: è il loopback, e dal cavo non ci si arriva |
>
> Il sito è su `0.0.0.0`, la bacheca su `127.0.0.1`. Tienilo a mente e continua: come si vede da fuori non lo sai ancora.
>
> `Peer Address` è chi sta all'altro capo: per un socket in ascolto non c'è ancora nessuno, e c'è scritto `0.0.0.0:*`, «chiunque». `Recv-Q` sono le connessioni arrivate che il programma non ha ancora preso; la rivedi al passo 6.
>
> In UDP c'è `127.0.0.1:323`, di `chronyd`, il programma che tiene l'ora giusta. Lo stato è `UNCONN` (*unconnected*, «non connesso») e non `LISTEN`: UDP non ha connessioni, quindi non le aspetta. Per lui avere il socket è già tutto.
>
> Le due righe `python3` sono uguali, e il nome del programma non basta: `systemctl status` con il PID dice che quello della 8080 appartiene a `bacheca.service`. Le altre righe che vedi dipendono da cosa è installato sulla tua Rocky: per ognuna sai già fare le tre domande.

**I numeri di porta.** La RFC 6335 li divide in tre fasce:

| Fascia | Nome | A cosa serve |
|---|---|---|
| 0-1023 | di sistema, o note (*well-known*) | i servizi che tutti devono trovare. Su Linux per ascoltarci serve un permesso da root: per questo in `sito.service` c'è `AmbientCapabilities=CAP_NET_BIND_SERVICE`, e in `bacheca.service` no |
| 1024-49151 | registrate, o utente | servizi che hanno chiesto un numero: la 8080 è una seconda porta per il web |
| 49152-65535 | dinamiche, o **effimere** | quelle che il client prende per una connessione sola. Linux parte più in basso, da 32768: le hai viste nella [[04-il-nat\|lezione 04]] |

---

## 2. Riuscita

**Situazione.** Prima di studiare una connessione che non va, guardane una che va: il sito, porta 80. È la riga con cui confronterai le altre tre.

> [!info] Il contesto
> **Lo scenario.** Una connessione TCP è un accordo fra due kernel: ognuno tiene il conto di ciò che ha mandato e di ciò che l'altro ha ricevuto. L'accordo si apre e si chiude con pacchetti riconoscibili.
> - **`SYN`** (*synchronize*, «sincronizza») e **`ACK`** (*acknowledge*, «conferma»): i due segnali con cui i contatori si mettono d'accordo.
> - **Stretta di mano a tre** (*three-way handshake*): `SYN`, `SYN` con `ACK`, `ACK`. Tre pacchetti, e la connessione è aperta.
> - **`FIN`** (*finish*, «fine»): «io ho finito di mandare». **`RST`** (*reset*, «azzera»): «questa connessione per me non esiste».
> - **netcat**, `nc`: «`cat` attraverso la rete», della metà degli anni Novanta. Apre una connessione e ti lascia scrivere e leggere. Ne esistono più versioni: qui usi **`ncat`**, quella del progetto Nmap, che è anche l'`nc` della Rocky.
>
> **Perché conta.** Chi sa com'è fatta un'apertura riuscita riconosce al volo il punto in cui un'altra si ferma.

**Previsione.** Quanti pacchetti passano prima che la Arch possa chiedere la pagina? Chi li manda, sulla Rocky: il kernel o Python? E chi chiude per primo?

> [!example]- Sulla Debian, nel primo terminale
> ```sh
> sudo tcpdump -n -i enp0s9 'tcp or icmp'
> ```
>
> `enp0s9` è la scheda sulla `lan`: vedi ciò che la Arch manda e ciò che le torna. Lascialo acceso fino alla fine del passo 5, e guardalo dopo ogni comando.

> [!example]- Sulla Arch
> ```sh
> printf 'GET / HTTP/1.0\r\n\r\n' | ncat -v -w 5 192.168.20.20 80; echo "codice $?"
> curl -sS -m 5 http://192.168.20.20/; echo "codice $?"
> ```
>
> La prima riga fa a mano ciò che fa `curl`: apre la connessione e ci scrive dentro una richiesta. `-v` (*verbose*, «prolisso») fa dire a `ncat` com'è andata l'apertura; `-w 5` (*wait*, «aspetta») è il tempo massimo, in secondi, per aprirla. In `curl` lo stesso limite è `-m 5` (*max time*), e comprende anche l'attesa della pagina. Se lanci `ncat` senza dargli niente in ingresso, una volta collegato resta lì ad aspettare che tu scriva: si esce con Ctrl+C.

> [!check]- Verifica
> `ncat` dice `Ncat: Connected to 192.168.20.20:80.`, poi stampa la risposta del server, intestazioni comprese, e `Sito della filiale`. `curl` stampa solo la pagina. Tutti e due codice 0. Sulla Debian, per ogni connessione:
>
> ```text
> 192.168.10.10.… > 192.168.20.20.80: Flags [S], seq …, length 0
> 192.168.20.20.80 > 192.168.10.10.…: Flags [S.], seq …, ack …, length 0
> 192.168.10.10.… > 192.168.20.20.80: Flags [.], ack 1, length 0
> 192.168.10.10.… > 192.168.20.20.80: Flags [P.], seq 1:19, ack 1, length 18: HTTP: GET / HTTP/1.0
> …
> ```
>
> `tcpdump` scrive i segnali fra le quadre, con una lettera ciascuno:
>
> | In `tcpdump` | Segnale | Vuol dire |
> |---|---|---|
> | `[S]` | `SYN` | apriamo? |
> | `[S.]` | `SYN` e `ACK` | sì, apriamo |
> | `[.]` | `ACK` | ricevuto |
> | `[P.]` | `PSH` (*push*, «spingi») e `ACK` | ecco dei dati, dalli subito al programma |
> | `[F.]` | `FIN` e `ACK` | io ho finito |
> | `[R.]`, `[R]` | `RST` | questa connessione non esiste |
>
> Il punto è l'`ACK`, che dopo il primo pacchetto c'è sempre. I primi tre sono la stretta di mano. Poi vengono i dati, `[P.]`, e un `[F.]` per parte: ognuno chiude la sua metà quando ha finito di mandare. Con `ncat` il primo `[F.]` è della Arch, che dopo la richiesta non ha altro da dire; la risposta le arriva lo stesso, perché la metà della Rocky è ancora aperta. Con `curl` il primo è della Rocky, a pagina finita, e può stare nello stesso pacchetto dell'ultimo pezzo: `[FP.]`. Il numero dopo l'indirizzo della Arch è la porta effimera, diversa a ogni connessione.
>
> **Chi ha risposto?** Al `SYN` il kernel della Rocky, da solo: Python lo viene a sapere dopo. Alla richiesta `GET`, Python. Quindi un'apertura riuscita dice che la strada va in tutti e due i versi, che il firewall lascia passare e che un programma ha chiesto quella porta. Che il programma stia bene lo dice solo la pagina.

Riempi la prima riga della tabella.

---

## 3. Irraggiungibile

**Situazione.** Ora la bacheca, dalla Arch. È il momento in cui il collega ha detto «da fuori non risponde». Prima di cercare la causa leggi il messaggio, e cerca sul cavo chi l'ha mandato.

> [!info] Il contesto
> **Lo scenario.** Un pacchetto che non può arrivare può essere fermato in due posti: per la strada, da un router, o davanti alla porta, da un firewall. Chi lo ferma può dirlo a chi l'ha mandato.
> - **ICMP *Destination Unreachable*** (tipo 3, «destinazione irraggiungibile»): il messaggio con cui un router o una macchina dicono «non è arrivato». L'hai visto nella [[03-il-router|lezione 03]]. Un numero, il **codice**, dice perché.
> - **Firewall** («parete tagliafuoco»): il programma che decide quali pacchetti entrano. Sulla Rocky è **`firewalld`**, acceso di serie: l'hai incontrato nella lezione 03. Lascia passare ciò che è in un elenco e rifiuta il resto. Come sono fatte le sue regole è la lezione 08: qui conta che effetto fanno.
>
> **Perché conta.** «No route to host», «nessuna strada verso la macchina», fa pensare alle rotte. Molto spesso le rotte sono giuste.

**Previsione.** La bacheca ascolta solo su `127.0.0.1` e il firewall non sa niente della porta 8080: quale delle due cose incontra per prima il pacchetto della Arch? Tornerà un pacchetto? E se provi `192.168.20.99`, dove non c'è nessuna macchina, il messaggio sarà lo stesso?

> [!example]- Sulla Arch
> ```sh
> ncat -v -w 5 192.168.20.20 8080; echo "codice $?"
> curl -sS -m 5 http://192.168.20.20:8080/; echo "codice $?"
> sleep 5
> ncat -v -w 5 192.168.20.99 8080; echo "codice $?"
> ```

> [!check]- Verifica
> Tutte e due le volte `ncat` dice `Ncat: No route to host.`, codice 1. Per `.20` subito, per `.99` dopo circa tre secondi. Dalla frase non li distingui. Dal cavo sì:
>
> ```text
> 192.168.10.10.… > 192.168.20.20.8080: Flags [S], …
> 192.168.20.20 > 192.168.10.10: ICMP host 192.168.20.20 unreachable - admin prohibited filter, length 68
> …
> 192.168.10.10.… > 192.168.20.99.8080: Flags [S], …      (tre volte, a un secondo l'una dall'altra)
> 192.168.10.1 > 192.168.10.10: ICMP host 192.168.20.99 unreachable, length 68      (tre volte, insieme)
> ```
>
> I `SYN` per `.99` sono tre perché la Arch, che non riceve niente, lo rimanda. Il router intanto chiede con ARP chi ha `.99`, tiene i `SYN` da parte, e quando rinuncia risponde per tutti. Il numero può variare di uno.
>
> | | Porta 8080 di `.20` | Porta 8080 di `.99` |
> |---|---|---|
> | Chi ha scritto l'ICMP | `192.168.20.20`, la Rocky stessa: il suo firewall | `192.168.10.1`, il router |
> | Il motivo | *admin prohibited*: «proibito dall'amministratore» | *host unreachable*: l'ho cercato con ARP sull'ultimo cavo e non ha risposto nessuno |
> | La macchina | accesa, e ti ha risposto lei | non c'è, è spenta o ha il cavo staccato |
> | Dove si ripara | nel firewall della Rocky | sulla macchina o sul suo cavo |
>
> Il kernel della Arch traduce tutti e due gli ICMP nello stesso errore, `EHOSTUNREACH`, che ha una frase sola: «No route to host». **La frase la sceglie il client, il motivo sta nel pacchetto.** Per questo davanti a questo messaggio si guarda il mittente dell'ICMP.
>
> **E se l'ICMP non c'è?** Allora l'ha detto il tuo stesso kernel. Succede quando il server è sulla **tua** rete: a cercarlo con ARP non è un router, sei tu, e dopo circa tre secondi senza risposta l'errore te lo dai da solo. La frase è identica, sul cavo ci sono solo le tue domande ARP. La causa è la stessa di `.99`: la macchina non c'è, è spenta o ha il cavo staccato.
>
> `curl` dice ancora meno: `curl: (7) Failed to connect to 192.168.20.20:8080 after … ms: Could not connect to server`, codice 7. Al passo 4 vedrai che è la stessa frase anche per un caso molto diverso.

**Se il messaggio tarda.** Ripetendo più volte di fila la stessa prova, qualche «No route to host» arriva dopo un secondo o più invece che subito. Il kernel limita gli ICMP d'errore che manda a uno stesso indirizzo (`net.ipv4.icmp_ratelimit`, l'hai incontrato con `traceroute`): ne lascia partire alcuni di fila, poi uno al secondo. Se il primo `SYN` resta senza risposta la Arch lo rimanda, e la risposta arriva a quello.

**Apri la porta.** La bacheca deve essere raggiungibile da fuori, quindi la porta va aggiunta all'elenco.

> [!example]- Sulla Rocky
> ```sh
> sudo firewall-cmd --list-all
> sudo firewall-cmd --permanent --add-port=8080/tcp
> sudo firewall-cmd --list-ports
> sudo firewall-cmd --reload
> sudo firewall-cmd --list-ports
> ```

> [!check]- Verifica
> `--list-all` mostra la **zona** `public`, cioè il gruppo di regole che vale per le schede della riga `interfaces`. Nella riga `services` ci sono le porte aperte, chiamate per nome: `ssh`, `http` che hai aggiunto nella lezione 06, `cockpit` (un pannello di controllo via web, porta 9090) e `dhcpv6-client`, che c'erano già. Aprire la porta di un servizio che non è acceso non lo accende.
>
> Dopo `--permanent` il primo `--list-ports` è vuoto: la regola è scritta su disco, ma il firewall in funzione non l'ha ancora letta. Dopo `--reload` («ricarica») esce `8080/tcp`. Senza `--permanent` succede il contrario: vale subito, e sparisce al primo riavvio. Le due metà, «adesso» e «al prossimo avvio», tornano al passo 5 con systemd.

---

## 4. Rifiutata

**Situazione.** La porta sul firewall è aperta. Riprova dalla Arch: il messaggio è cambiato, e la bacheca ancora non si apre.

> [!info] Il contesto
> **Lo scenario.** A questo punto molti pensano di essere al punto di prima, e rimettono in discussione il firewall appena sistemato. Il messaggio nuovo dice il contrario: un ostacolo è stato tolto, e ora vedi quello dietro.
> - **`RST`**: l'hai visto nella tabella del passo 2, «questa connessione non esiste». Qui diventa una risposta a un `SYN`.
> - **`ECONNREFUSED`**: l'errore che il kernel del client passa al programma quando a un `SYN` risponde un `RST`. La sua frase è «Connection refused», «connessione rifiutata».
>
> **Perché conta.** «Rifiutata» suona come una porta sbattuta in faccia. Per chi cerca un guasto di rete è una buona notizia.

**Previsione.** Sulla Rocky la bacheca è accesa e ascolta sulla 8080. Il firewall ora lascia passare. Cosa farà il kernel della Rocky quando arriva un `SYN` per `192.168.20.20`, porta 8080? Il pacchetto di risposta sarà TCP o ICMP?

> [!example]- Sulla Arch
> ```sh
> ncat -v -w 5 192.168.20.20 8080; echo "codice $?"
> curl -sS -m 5 http://192.168.20.20:8080/; echo "codice $?"
> ```

> [!check]- Verifica
> `Ncat: Connection refused.`, codice 1, subito. Sulla Debian:
>
> ```text
> 192.168.10.10.… > 192.168.20.20.8080: Flags [S], …
> 192.168.20.20.8080 > 192.168.10.10.…: Flags [R.], seq 0, ack …, win 0, length 0
> ```
>
> `curl` ha la stessa frase e lo stesso codice del passo 3: `Could not connect to server`, codice 7. Per sapere quale dei due casi è, usa `ncat`, o `curl -v`, che scrive il motivo su una riga a parte: `connect to … failed: Connection refused`.
>
> Il kernel cerca un socket in ascolto per `192.168.20.20:8080`. Quello della bacheca è per `127.0.0.1:8080`, e non va bene: per il kernel è come se non ci fosse niente. La RFC 9293 dice cosa fare in questo caso: a un pacchetto per una connessione che non esiste si risponde con un `RST`. **Chi ha risposto?** Il kernel della Rocky, con un pacchetto TCP che viene proprio da quella porta. Un programma che potesse rispondere non c'era.

**Perché è una buona notizia.** Per arrivare a un `RST` il tuo pacchetto ha attraversato tutto: il router l'ha inoltrato, la Rocky è accesa e ha l'indirizzo giusto, il firewall l'ha lasciato passare, e la risposta ha saputo tornare. Resta una cosa sola da guardare: chi ascolta, sul server, e su quale indirizzo.

| | Rifiuto del firewall (passo 3) | Porta senza nessuno in ascolto (passo 4) |
|---|---|---|
| Il pacchetto che torna | ICMP *Destination Unreachable*, codice *admin prohibited* | TCP con `RST` |
| Da chi viene | dall'indirizzo della Rocky, senza porta: parla la macchina | da `192.168.20.20.8080`: parla quella porta |
| Chi l'ha deciso | una regola: al socket non si è neanche arrivati | la mancanza di un socket |
| Cosa dice `ncat` | `No route to host` | `Connection refused` |
| Dove si ripara | nel firewall | nel servizio |

Una cautela: un firewall si può configurare anche perché risponda con un `RST`, e allora da fuori imita una porta senza nessuno. `firewalld` di suo non lo fa. Se il server dice che il programma ascolta sull'indirizzo giusto e il client dice «rifiutata», il `RST` può averlo mandato qualcuno in mezzo.

**Da fuori sono uguali.** Un servizio che ascolta solo in locale e un servizio spento danno lo stesso rifiuto. Provalo con il sito.

> [!example]- Sulla Rocky: ferma il sito
> ```sh
> sudo systemctl stop sito
> sudo ss -tlnp '( sport = :80 or sport = :8080 )'
> ```
>
> Fra gli apici c'è un filtro: `sport` (*source port*) è la porta dalla parte della macchina.

> [!example]- Sulla Arch
> ```sh
> ncat -v -w 5 192.168.20.20 80; echo "codice $?"
> ncat -v -w 5 192.168.20.20 8080; echo "codice $?"
> ```

> [!example]- Sulla Rocky: riaccendilo
> ```sh
> sudo systemctl start sito
> sleep 5; sudo ss -tlnp 'sport = :80'
> ```

> [!check]- Verifica
> Dalla Arch due volte `Connection refused`, e due `[R.]` identici. Sulla Rocky `ss` mostra solo la riga della 8080, su `127.0.0.1`: per la 80 non c'è nessuno. Da fuori si vede «qui no»; il perché lo sa solo il server. L'ultimo `ss` deve far vedere di nuovo il sito su `0.0.0.0:80`.

---

## 5. L'indirizzo di ascolto

**Situazione.** Sai cosa correggere: la bacheca ascolta sull'indirizzo sbagliato. Prima di scegliere quello giusto li provi tutti e tre, e guardi chi entra con ognuno.

> [!info] Il contesto
> **Lo scenario.** Molti programmi, appena installati, ascoltano solo su `127.0.0.1`: è una scelta prudente, perché nessuno da fuori può usarli finché qualcuno non lo decide. Poi arriva il collega che prova dal server stesso, e gli funziona.
> - **`bind`** («legare»): la chiamata con cui un programma dice al kernel su quale indirizzo e quale porta vuole ascoltare. Nei file di configurazione ha nomi diversi: `--bind`, `bind-address`, `ListenAddress`, `listen`.
> - **Unità** (*unit*) di systemd: il file che descrive un servizio. systemd lo legge una volta e se lo tiene in memoria; **`daemon-reload`** («ricarica il demone») gli dice di rileggerlo.
> - **Demone** (*daemon*): un programma che gira senza terminale. Qui il demone è systemd stesso.
>
> **Perché conta.** Aprire di più di quanto serve funziona sempre, e per questo non se ne accorge nessuno. Un database su `0.0.0.0` che doveva stare su `127.0.0.1` funziona benissimo, e intanto lo può provare chiunque arrivi alla macchina.

**Previsione.** Riempi questa tabella con «sì» e «no» prima di provare. La Rocky chiama prima `127.0.0.1` e poi `192.168.20.20`; il Mac passa dalla rete di gestione, quindi chiama `192.168.56.20`.

| La bacheca ascolta su | Rocky, `127.0.0.1` | Rocky, `192.168.20.20` | Arch, `192.168.20.20` | Mac, `192.168.56.20` |
|---|---|---|---|---|
| `127.0.0.1` | | | | |
| `192.168.20.20` | | | | |
| `0.0.0.0` | | | | |

**Le tre prove.** Servono tre volte, una per ogni indirizzo di ascolto. La prima adesso, con `127.0.0.1`.

> [!example]- Prova, sulla Rocky
> ```sh
> for i in 127.0.0.1 192.168.20.20; do curl -s -m 5 http://$i:8080/; echo "$i: codice $?"; done
> ```

> [!example]- Prova, sulla Arch
> ```sh
> curl -s -m 5 http://192.168.20.20:8080/; echo "192.168.20.20: codice $?"
> ```

> [!example]- Prova, sul Mac
> ```sh
> curl -s -m 5 http://192.168.56.20:8080/; echo "192.168.56.20: codice $?"
> ```

**Cambia l'indirizzo.** Correggi il file, e guarda bene cosa succede fra una riga e l'altra.

> [!example]- Sulla Rocky: `192.168.20.20`
> ```sh
> sudo sed -i 's/--bind [0-9.]*/--bind 192.168.20.20/' /etc/systemd/system/bacheca.service
> grep ExecStart /etc/systemd/system/bacheca.service
> sudo systemctl restart bacheca
> sleep 5; sudo ss -tlnp 'sport = :8080'
> ```

> [!check]- Verifica
> Il file dice `--bind 192.168.20.20`, il servizio è ripartito, e `ss` mostra ancora `127.0.0.1:8080`. `systemctl` ti aveva avvisato: `Warning: The unit file … changed on disk. Run 'systemctl daemon-reload' to reload units.` Ha riavviato il servizio con l'unità che aveva in memoria, quella vecchia.
>
> Un file di configurazione dice cosa vuoi. **`ss` dice cosa c'è.** Dopo una modifica si guarda sempre il secondo.

> [!example]- Sulla Rocky: ora davvero
> ```sh
> sudo systemctl daemon-reload
> sudo systemctl restart bacheca
> sleep 5; sudo ss -tlnp 'sport = :8080'
> ```

Se `ss` non mostra nessuna riga il programma sta ancora partendo: ripeti l'ultimo comando. Quando la riga dice `192.168.20.20:8080`, rifai le tre prove, sulla Rocky, sulla Arch e sul Mac. Poi il terzo indirizzo, e di nuovo le tre prove.

> [!example]- Sulla Rocky: `0.0.0.0`
> ```sh
> sudo sed -i 's/--bind [0-9.]*/--bind 0.0.0.0/' /etc/systemd/system/bacheca.service
> sudo systemctl daemon-reload
> sudo systemctl restart bacheca
> sleep 5; sudo ss -tlnp 'sport = :8080'
> ```

> [!check]- Verifica
> | La bacheca ascolta su | Rocky, `127.0.0.1` | Rocky, `192.168.20.20` | Arch, `192.168.20.20` | Mac, `192.168.56.20` |
> |---|---|---|---|---|
> | `127.0.0.1` | sì | no | no | no |
> | `192.168.20.20` | **no** | sì | sì | no |
> | `0.0.0.0` | sì | sì | sì | sì |
>
> «Sì» è la pagina e codice 0, «no» è codice 7: la connessione è rifiutata.
>
> - Nella prima riga la Rocky non riesce ad aprire la **propria** bacheca se la chiama con il suo indirizzo vero. Ecco la prova che il collega doveva fare: dal server, ma con l'indirizzo che usano gli altri.
> - Nella seconda si è rovesciato: `127.0.0.1` non risponde più. Un controllo automatico che gira sul server e chiama `127.0.0.1` direbbe che il servizio è giù.
> - `0.0.0.0` non è un indirizzo a cui si chiama: è il modo di dire «tutti quelli che ho», compresi quelli che la macchina riceverà domani.
>
> Conta l'indirizzo **chiamato**, non la scheda da cui arriva il pacchetto né chi lo manda. Per limitare **chi** può chiamare serve il firewall.

**Una porta, un socket.** La 8080 adesso è della bacheca. Prova a prenderla con un altro programma.

> [!example]- Sulla Rocky
> ```sh
> nc -l 8080; echo "codice $?"
> nc -l 127.0.0.1 8080; echo "codice $?"
> ```
>
> `nc -l` (*listen*) mette in ascolto `nc` stesso: è il modo più veloce di avere un servizio finto. Serve una connessione sola e poi esce; con `-lk` (*keep open*, «tieni aperto») resta lì.

> [!check]- Verifica
> Tutte e due le volte `Address already in use`, «indirizzo già in uso», codice 2: `Ncat: bind to 0.0.0.0:8080: Address already in use. QUITTING.` Il kernel dà a un programma solo la **coppia** indirizzo e porta. Vale anche per `127.0.0.1:8080`, perché `0.0.0.0` lo comprende già. Due indirizzi diversi, come `127.0.0.1` e `192.168.20.20`, sono due coppie: la stessa porta può averla un programma per ciascuno, e `ss` ne mostra due righe. Un servizio che trova la porta occupata di solito si ferma, e lascia questa frase nel suo registro (`journalctl -u <servizio>`).

**Il riavvio.** Adesso la bacheca si apre da tutti. Resta da sapere se domattina sarà ancora così.

**Previsione.** Riavvii tutto. Il sito tornerà? E la bacheca? Che esito vedrà la Arch sulla 8080, dei quattro della tabella?

> [!example]- Sulla Rocky
> ```sh
> systemctl is-active sito bacheca
> systemctl is-enabled sito bacheca
> ```

> [!example]- Sul Mac
> ```sh
> make rete-spegni
> make rete-stato
> make rete-avvia
> ```
>
> Fra il primo e il terzo comando aspetta che `rete-stato` le dia tutte `poweroff`. Le sessioni SSH si chiudono, e anche `tcpdump`: quando le VM sono tornate rientra nei quattro terminali e riaccendilo. Comincia le prove quando si entra anche nella Rocky, e se il sito non risponde ripeti dopo qualche secondo: SSH è pronto prima di lui, e un servizio che sta partendo dà la stessa «rifiutata» di uno spento.

> [!example]- Sulla Arch, dopo il riavvio
> ```sh
> curl -sS -m 5 http://192.168.20.20/; echo "codice $?"
> ncat -v -w 5 192.168.20.20 8080; echo "codice $?"
> ```

> [!example]- Sulla Rocky: perché torni da sola
> ```sh
> sudo systemctl enable --now bacheca
> sudo systemctl reboot
> ```

> [!example]- Sulla Rocky, dopo il secondo riavvio
> ```sh
> systemctl is-enabled bacheca
> sudo ss -tlnp 'sport = :8080'
> ```
>
> Rientra con SSH quando la Rocky è tornata, e rifai anche le prove dalla Arch e dal Mac.

> [!check]- Verifica
> Prima del riavvio `is-active` dice `active` due volte; `is-enabled` dice `enabled` per il sito e `disabled` per la bacheca. Sono due cose separate, come `--permanent` e `--reload` per il firewall:
>
> | | Adesso | Al prossimo avvio |
> |---|---|---|
> | Il servizio | `start`, si legge con `is-active` | `enable`, si legge con `is-enabled` |
> | La porta sul firewall | `--reload`, o `--add-port` da solo | `--permanent` |
>
> Dopo il riavvio il sito si apre e la bacheca no: `Connection refused`. La porta sul firewall è rimasta, perché l'avevi scritta con `--permanent`; il programma no, perché il collega l'aveva solo avviato. È il guasto del lunedì mattina: ha funzionato per mesi, fino al primo riavvio.
>
> `enable --now` fa le due cose insieme. Dopo il secondo riavvio la riga di `ss` è lì senza che tu abbia avviato niente, e la bacheca si apre dalla Arch e dal Mac. Un servizio si può dire a posto solo dopo questa prova.

---

## 6. Scaduta

**Situazione.** Manca l'ultimo esito, il più scomodo: non torna niente. Per vederlo fai sparire i pacchetti per la strada, sul router, con una rotta che li butta senza dire nulla a nessuno.

> [!info] Il contesto
> **Lo scenario.** Un firewall che scarta in silenzio, una rotta sbagliata a tre router di distanza, una macchina che cade mentre le stai parlando: da fuori sono la stessa cosa. Il client aspetta, e a un certo punto smette.
> - **Tempo massimo di attesa** (*timeout*): quanto un programma aspetta prima di rinunciare. **Scaduta** (*timed out*) vuol dire questo: è finita la pazienza del client, non è arrivata una notizia.
> - **Ritrasmissione** (*retransmission*): TCP non sa se il `SYN` si è perso o se l'altro è lento, quindi lo rimanda.
> - **Rotta `blackhole`** («buco nero»): una riga della tabella di instradamento che dice «i pacchetti per questa destinazione buttali». `man ip-route`: vengono scartati in silenzio.
>
> **Perché conta.** Gli altri tre esiti sono una risposta. Questo è la mancanza di una risposta, e da solo non ti dice né dove né perché.

**Previsione.** Sul router metti la rotta `blackhole` verso la Rocky. Sulla Arch, quanti `SYN` partiranno in cinque secondi? Quali vedrai uscire dal router verso la Rocky? E dal Mac, che passa dalla rete di gestione, il sito si aprirà?

> [!example]- Sulla Debian, nel primo terminale
> ```sh
> sudo tcpdump -n -i any 'tcp port 80 or icmp'
> ```
>
> `-i any` ascolta su tutte le schede e scrive il nome di ognuna, con `In` per ciò che entra e `Out` per ciò che esce. Ferma quello di prima con Ctrl+C.

> [!example]- Sulla Arch: com'è quando funziona
> ```sh
> curl -sS -m 5 http://192.168.20.20/; echo "codice $?"
> ```

> [!example]- Sulla Debian, nel secondo terminale: il buco nero
> ```sh
> sudo ip route add blackhole 192.168.20.20
> ip route show 192.168.20.20
> ```

> [!example]- Sulla Arch
> ```sh
> time ncat -v -w 5 192.168.20.20 80; echo "codice $?"
> curl -sS -m 5 http://192.168.20.20/; echo "codice $?"
> ```
>
> `time` misura quanto ci mette il comando.

> [!example]- Sul Mac
> ```sh
> curl -sS -m 5 http://192.168.56.20/; echo "codice $?"
> ```

> [!check]- Verifica
> `ncat` resta fermo cinque secondi e poi dice `Ncat: TIMEOUT.`, codice 1. `curl` dice `curl: (28) Connection timed out after 500… milliseconds`, codice 28: non è più il 7 dei passi 3 e 4. Dal Mac il sito si apre, codice 0. Sulla Debian, per ognuno dei due comandi:
>
> ```text
> enp0s9 In  IP 192.168.10.10.… > 192.168.20.20.80: Flags [S], seq 2099741595, …
> enp0s9 In  IP 192.168.10.10.… > 192.168.20.20.80: Flags [S], seq 2099741595, …
> …
> ```
>
> Cinque `SYN` in cinque secondi, uno al secondo, con la stessa porta di partenza e lo stesso `seq`: è lo stesso `SYN` rimandato. Entrano tutti da `enp0s9`. Da `enp0s10`, verso la Rocky, non esce niente; quando funzionava ogni riga `In` aveva la sua `Out`. **Il pacchetto si perde fra l'ultimo punto in cui lo vedi e il primo in cui non c'è più**: qui, dentro il router.
>
> **Chi ha risposto?** Nessuno. «Scaduta» è una frase che il client si dice da solo.
>
> Senza `-w` e `-m` non cambia l'esito, cambia l'attesa: `ncat` rinuncia da solo dopo dieci secondi, `curl` dopo più di due minuti, quando il kernel smette di rimandare il `SYN`. Anche il ritmo dipende dal kernel: quello della Arch ne manda uno al secondo per i primi cinque, poi raddoppia le attese; quello della Rocky, più vecchio, raddoppia da subito: dopo 1, 3, 7 secondi.
>
> Sulla Rocky intanto non è successo niente: il sito è acceso, `ss` lo mostra dov'era, e il Mac lo apre perché arriva da un'altra strada. Un controllo fatto dal server, o dalla rete di gestione, direbbe che va tutto bene.

**Togli il buco nero** e controlla che sia tornato tutto.

> [!example]- Sulla Debian, nel secondo terminale
> ```sh
> sudo ip route del blackhole 192.168.20.20
> ip route show 192.168.20.20
> ```

> [!example]- Sulla Arch
> ```sh
> curl -sS -m 5 http://192.168.20.20/; echo "codice $?"
> ```

Il secondo `ip route show` non stampa niente, e il sito si riapre.

**Un'altra attesa, che non è della rete.** Un programma può essere in ascolto e non rispondere più: bloccato, o troppo carico. Lo simuli congelando il sito.

> [!example]- Sulla Rocky: congela il sito
> ```sh
> sudo systemctl kill -s STOP sito
> systemctl is-active sito
> ```
>
> `systemctl kill` manda un segnale ai processi di un servizio. `STOP` li mette in pausa, come Ctrl+Z in un terminale.

> [!example]- Sulla Arch
> ```sh
> curl -sS -m 5 http://192.168.20.20/; echo "codice $?"
> ```

> [!example]- Sulla Rocky: guarda, e poi scongelalo
> ```sh
> sudo ss -tlnp 'sport = :80'
> sudo systemctl kill -s CONT sito
> ```

> [!check]- Verifica
> `is-active` dice `active`: il servizio è fermo, e per systemd è acceso. `curl` rinuncia dopo cinque secondi, con lo stesso codice 28 di prima, ma con un'altra frase:
>
> | Frase di `curl`, codice 28 | Fin dove è arrivato |
> |---|---|
> | `Connection timed out after …` | non si è collegato: nessuna risposta al `SYN` |
> | `Operation timed out after … with 0 bytes received` | si è collegato, ha mandato la richiesta, e non è tornata nessuna pagina |
>
> La cattura lo conferma: `[S]`, `[S.]`, `[.]`, la richiesta `[P.]`, il suo `[.]` di ricevuta, e poi silenzio. La stretta di mano e la ricevuta le ha fatte il kernel della Rocky, che del sito congelato non sa niente. In `ss` la riga del sito ha `Recv-Q` a 1: una connessione aperta dal kernel, che il programma non ha ancora preso. Su un server vero, un `Recv-Q` che cresce sulla riga `LISTEN` vuol dire che il programma non sta dietro alle richieste.
>
> La fila ha un limite (*backlog*, «arretrato»), scritto in `Send-Q`: qui 5. Quando è piena la Rocky smette di rispondere anche ai `SYN` nuovi, e il client torna a leggere `Connection timed out`. Quindi, se la cattura mostra che il `SYN` al server arriva e non torna niente, guarda anche questa riga prima di dare la colpa al firewall.
>
> Qui la rete non c'entra, e riaprire porte o cambiare rotte non serve: si guarda il programma.

**Le stesse cose, dette da altri programmi.** I quattro esiti sono sempre quelli, le frasi no. Queste le ho viste provando ogni programma tre volte; i puntini stanno per l'indirizzo e la porta.

| Programma | Riuscita | Rifiutata | Irraggiungibile | Scaduta |
|---|---|---|---|---|
| `ncat` 7.92 (Rocky), 7.95 (Debian), 7.993 (Arch) | `Connected to …` | `Connection refused.` | `No route to host.` | `TIMEOUT.` |
| `nc` di OpenBSD 1.229 (Debian, pacchetto `netcat-openbsd`) | `Connection to … succeeded!` | `… failed: Connection refused` | `… failed: No route to host` | `… timed out: Operation now in progress` |
| `nc` tradizionale 1.10 (Debian, pacchetto `netcat-traditional`) | `… open` | `… : Connection refused` | `… : No route to host` | `… : Connection timed out` |
| `curl` 8.24 (Arch) | la pagina | 7, `Could not connect to server` | 7, la stessa frase | 28, `Connection timed out after …` |
| `curl` 7.76 (Rocky) | la pagina | 7, `Connection refused` | 7, `No route to host` | 28, `Connection timed out after …` |

I tre netcat danno codice 0 se si collegano e 1 negli altri casi. Il nome `nc` non dice quale hai davanti: sulla Rocky è `ncat`, su una Debian dipende dal pacchetto installato, sulla Arch di questa lezione non c'è.

**I nomi di chi fa le scansioni.** Chi prova le porte una per una, con un programma come `nmap` o con uno script tuo nel [[laboratorio-port-scanner|laboratorio port scanner]], raggruppa i quattro esiti in tre stati (sono nel manuale, [`nmap(1)`](https://man.archlinux.org/man/nmap.1): sulla Arch il comando `man` c'è solo se hai installato `man-db`):

| Stato | Esito | Cosa vuol dire |
|---|---|---|
| **aperta** (*open*) | riuscita | un programma ascolta e accetta |
| **chiusa** (*closed*) | rifiutata | la macchina risponde, su quella porta non ascolta nessuno |
| **filtrata** (*filtered*) | scaduta, o irraggiungibile per un ICMP | qualcosa in mezzo impedisce di sapere se è aperta o chiusa |

Una porta chiusa costa un attimo; una filtrata da chi scarta in silenzio costa tutto il tempo di attesa: è il motivo per cui il tempo massimo lo scegli tu.

---

## 7. UDP: il silenzio

**Situazione.** Finora ha sempre parlato TCP, che per aprire vuole una risposta: se non arriva, qualcosa non va. UDP non apre niente. Provi tre porte del router e della Rocky, e scopri quante cose diverse si nascondono dietro lo stesso silenzio.

> [!info] Il contesto
> **Lo scenario.** DNS, DHCP, l'ora esatta (NTP), i registri mandati a un server centrale (syslog), molte VPN: usano UDP. «Controlla se la porta UDP è aperta» è una richiesta normale, e la risposta onesta spesso è «da qui non si può sapere».
> - **Datagramma** (*datagram*, da *data* e *telegram*): un messaggio che sta in piedi da solo. UDP ne manda uno e per lui il lavoro è finito.
> - **ICMP *port unreachable*** («porta irraggiungibile», tipo 3 codice 3): ciò che il kernel risponde a un datagramma per una porta UDP senza nessuno in ascolto. È il corrispondente del `RST`, ma viaggia con un altro protocollo.
>
> **Perché conta.** Un controllo che segna «UDP aperta» quando non riceve errori è verde anche a server spento.

**Previsione.** Mandi la parola `ciao` alla porta 53 del router, dove c'è il DNS, e poi alla porta 5000, dove non c'è nessuno. Quale delle due ti risponderà? E se il datagramma si perde per strada, cosa vedrai di diverso?

> [!example]- Sulla Debian, nel primo terminale
> ```sh
> sudo tcpdump -n -i enp0s9 'udp or icmp'
> ```

> [!example]- Sulla Arch
> ```sh
> dig @192.168.10.1 +short net-rocky.filiale.internal; echo "codice $?"
> (echo ciao; sleep 3) | ncat -v -u 192.168.10.1 53; echo "codice $?"
> (echo ciao; sleep 3) | ncat -v -u 192.168.10.1 5000; echo "codice $?"
> ```
>
> `-u` fa parlare `ncat` in UDP. `sleep 3` gli tiene aperto l'ingresso per tre secondi: `ncat` esce appena non ha più niente da leggere, e senza quell'attesa se ne andrebbe prima di sentire la risposta.

> [!check]- Verifica
> `dig` stampa `192.168.20.20`. Le due righe di `ncat` cominciano tutte e due con `Ncat: Connected to …`, e poi si separano:
>
> - porta 53: `Ncat: 5 bytes sent, 0 bytes received in 2.9… seconds.`, codice 0. Sulla Debian passa il datagramma e non torna niente. `tcpdump` prova a leggerlo come una domanda DNS e scrive `domain [length 5 < 12] (invalid)`: 5 byte, meno dei 12 che servono;
> - porta 5000: `Ncat: Connection refused.`, codice 1. Sulla Debian torna `192.168.10.1 > 192.168.10.10: ICMP 192.168.10.1 udp port 5000 unreachable`.
>
> È il contrario di ciò che verrebbe da pensare: la porta **aperta** tace, quella **chiusa** risponde. `ciao` non è una domanda DNS, e `dnsmasq` la butta senza dire niente. Alla porta 5000 invece non c'è un programma che possa buttarla, e risponde il kernel.
>
> La frase «Connection refused» è la stessa del passo 4, ma il pacchetto è un altro: lì un `RST`, qui un ICMP. E «Connected», con UDP, non vuol dire niente: nessun pacchetto è ancora partito quando `ncat` lo scrive.

**Il datagramma che si perde.** Rimetti il buco nero del passo 6, e manda la stessa parola alla Rocky.

> [!example]- Sulla Debian, nel secondo terminale: il buco nero
> ```sh
> sudo ip route add blackhole 192.168.20.20
> ```

> [!example]- Sulla Arch
> ```sh
> (echo ciao; sleep 3) | ncat -v -u 192.168.20.20 5000; echo "codice $?"
> ```

> [!example]- Sulla Debian, nel secondo terminale: toglilo
> ```sh
> sudo ip route del blackhole 192.168.20.20
> ip route show 192.168.20.20
> ```

> [!example]- Sulla Arch: di nuovo, a strada libera
> ```sh
> (echo ciao; sleep 3) | ncat -v -u 192.168.20.20 5000; echo "codice $?"
> ```

> [!check]- Verifica
> Con il buco nero: `Connected`, `5 bytes sent, 0 bytes received`, codice 0. È **identico** alla porta 53 di prima, dove il servizio c'era. Un datagramma arrivato a un programma che tace e un datagramma perso per strada, dal client, sono la stessa cosa.
>
> A strada libera torna `Ncat: No route to host.`, codice 1: è il firewall della Rocky, con lo stesso ICMP *admin prohibited* del passo 3.

| Cosa torna | Cosa puoi dire della porta UDP |
|---|---|
| una risposta del servizio | aperta |
| ICMP *port unreachable* | chiusa: la macchina è viva, e lì non ascolta nessuno |
| ICMP *admin prohibited* | un firewall la rifiuta |
| niente | aperta e zitta, oppure filtrata, oppure il datagramma o la risposta si sono persi. Gli scanner scrivono `open\|filtered`, «aperta o filtrata» |

Anche una frase incoraggiante può voler dire «niente». L'`nc` di OpenBSD con `-z` (*zero I/O*, «senza scambiare dati») prova una porta e chiude. Con `nc -v -z -u` ha scritto `succeeded!`, codice 0, per la porta 53 del router, che è aperta, e anche per la 5000 della Rocky, che il firewall rifiuta.

**Perché in TCP il silenzio dice qualcosa e in UDP no.** In TCP a un `SYN` arrivato si risponde, sì o no: se non torna niente, qualcosa si è messo in mezzo, o il server ha la fila piena. In UDP nessuno è obbligato a niente. Quindi un servizio UDP si prova in due modi: con un programma che parla la sua lingua, come `dig` per il DNS, oppure dal server, con `sudo ss -ulnp` e `tcpdump`, dove si vede se il datagramma è arrivato.

---

## 8. L'ordine dei controlli

**Situazione.** Hai la tabella piena. Resta da metterla in un ordine da seguire quando qualcuno dice «il servizio non risponde», e tu non sai ancora quale dei casi sia. Lo provi sulla bacheca, che adesso funziona: così sai che aspetto ha ogni controllo quando va bene.

> [!info] Il contesto
> **Lo scenario.** Chi non ha un ordine prova quello che gli viene in mente, e di solito comincia riavviando il servizio. A volte funziona, e allora la causa non la saprà nessuno.
> - **Dal processo al client:** si parte dal punto che deve funzionare perché funzionino gli altri, il programma in ascolto, e ci si allontana un pezzo alla volta. Il primo controllo che fallisce è il posto del guasto.
> - **Diagnosi** (dal greco, «riconoscere attraverso»): escludere una parte per volta, con una prova che dà una risposta sicura.
>
> **Perché conta.** Ogni controllo dura pochi secondi. Saltarne uno perché «quello è di sicuro a posto» è il modo più comune di perdere un'ora.

**Previsione.** Scrivi l'ordine tu, prima di leggere i comandi: qual è la prima cosa da guardare sul server? Qual è l'ultima, sul client? A quale controllo si sarebbe fermato il collega con la sua bacheca?

> [!example]- 1. Sulla Rocky: un programma ascolta? Quale, su che porta, su che indirizzo?
> ```sh
> systemctl is-active bacheca
> sudo ss -tlnp 'sport = :8080'
> ```

> [!example]- 2. Sulla Rocky: risponde all'indirizzo che usano gli altri?
> ```sh
> curl -sS -m 5 http://192.168.20.20:8080/; echo "codice $?"
> ```

> [!example]- 3. Sulla Rocky: il firewall lascia passare?
> ```sh
> sudo firewall-cmd --list-services
> sudo firewall-cmd --list-ports
> ```

> [!example]- 4. Sulla Debian: la strada. La richiesta arriva, riparte, e la risposta torna?
> ```sh
> printf 'GET / HTTP/1.0\r\n\r\n' | ncat -v -w 5 192.168.20.20 8080; echo "codice $?"
> sudo timeout 20 tcpdump -n -i any 'tcp port 8080 or icmp'
> ```
>
> La prima riga prova dal router, un salto più vicino al server. È `ncat` perché sulla Debian `curl` non c'è. La seconda ascolta per venti secondi: intanto lancia il punto 5.

> [!example]- 5. Sulla Arch: il nome, la porta, il tempo di attesa
> ```sh
> getent hosts sito.filiale.internal
> printf 'GET / HTTP/1.0\r\n\r\n' | ncat -v -w 5 sito.filiale.internal 8080; echo "codice $?"
> curl -sS -m 5 http://sito.filiale.internal:8080/; echo "codice $?"
> ```

> [!check]- Verifica
> Quando va tutto bene:
>
> 1. `active`, e una riga sola: `python3` su `0.0.0.0:8080`.
> 2. `Bacheca della filiale`, codice 0.
> 3. Fra i servizi `http`, che è la porta 80; fra le porte `8080/tcp`, quella della bacheca.
> 4. Dal router `Connected` e la pagina, codice 0. Nella cattura ogni pacchetto compare due volte, `In` da una scheda e `Out` dall'altra: `enp0s9 In`, `enp0s10 Out` all'andata, `enp0s10 In`, `enp0s9 Out` al ritorno. Dopo venti secondi `timeout` ferma `tcpdump`.
> 5. Il nome diventa `192.168.20.20`; `ncat` e `curl` danno la pagina, codice 0.
>
> Il collega si era fermato al punto 1, e nemmeno per intero: il programma era acceso, ma sull'indirizzo sbagliato. La sua prova con `127.0.0.1` non è nell'elenco, perché dice solo che il programma risponde a se stesso.

**Quando hai già il messaggio del client**, non serve partire dall'inizio: l'esito dice da quale punto dell'elenco cominciare.

| Il client dice | Cosa è già escluso | Comincia da |
|---|---|---|
| Rifiutata | strada, macchina spenta, firewall che scarta | 1: chi ascolta, e su quale indirizzo |
| Irraggiungibile | niente, finché non sai chi l'ha detto | 4: chi manda l'ICMP? Se è il server, il 3; se è un router, la macchina o il suo cavo. Se l'ICMP non c'è sei sulla stessa rete del server: di nuovo la macchina o il suo cavo |
| Scaduta, non si è collegato | che sul server vada tutto bene non è escluso | 4: fin dove arriva il `SYN`? |
| Collegato, ma nessuna risposta | firewall, indirizzo di ascolto, e la strada per i pacchetti piccoli | 1: il programma, il suo registro, `Recv-Q`. Se il programma sta bene, 4: la risposta parte e si perde? I pacchetti pieni possono fermarsi dove quelli della stretta di mano passano: è la lezione 09 |
| Nome non trovato | tutto il resto è ancora da provare | 5: la [[06-dns\|lezione 06]] |

> [!check]- La tabella piena, per confronto
> | Esito | Che cosa vede il client | Che cosa passa sul cavo | Chi ha risposto | Che cosa ne deduci |
> |---|---|---|---|---|
> | Riuscita | `Connected`; la pagina, codice 0 | `SYN`, `SYN` e `ACK`, `ACK`, poi i dati | il kernel del server, e poi il programma | strada, firewall e ascolto vanno bene; che il programma sia sano lo dice la pagina |
> | Irraggiungibile | `No route to host` | `SYN`, e torna un ICMP *unreachable*; sulla rete del server, solo domande ARP | il firewall del server, o un router: lo dice il mittente dell'ICMP. Senza ICMP, il kernel del client | qualcuno l'ha fermata e te lo dice |
> | Rifiutata | `Connection refused` | `SYN`, e torna un `RST` | il kernel del server | la rete funziona e la macchina è viva: nessuno ascolta su quell'indirizzo e quella porta |
> | Scaduta | `TIMEOUT`, dopo l'attesa che hai scelto tu | `SYN` ripetuti, e non torna niente | nessuno | i pacchetti si perdono da qualche parte, all'andata o al ritorno, o il server ha la fila piena: va cercato dove |

**La prova è finita.** La filiale mette la bacheca altrove, e questa si toglie. Un servizio che non serve più e resta in ascolto è una porta aperta che nessuno guarda.

> [!example]- Sulla Rocky
> ```sh
> sudo systemctl disable --now bacheca
> sudo rm /etc/systemd/system/bacheca.service
> sudo rm -r /srv/bacheca
> sudo systemctl daemon-reload
> sudo firewall-cmd --permanent --remove-port=8080/tcp
> sudo firewall-cmd --reload
> sudo ss -tlnp 'sport = :8080'
> sudo firewall-cmd --list-ports
> ```

Gli ultimi due comandi non trovano più niente: `ss` stampa solo l'intestazione, `--list-ports` una riga vuota. Il servizio va tolto prima dal server e poi dal firewall, e tutte e due le volte anche per il prossimo avvio.

---

## Il guasto: sul server si apre

**Situazione.** Stamattina il sito della filiale non si apre da nessun PC. Ieri sera un collega ha provato una modifica sulla Rocky, l'ha tolta e prima di andare via ha controllato. Sul biglietto ha scritto: «rimesso tutto com'era, sul server il sito si apre». È vero anche adesso.

> [!info] Il contesto
> **Lo scenario.** È la frase con cui comincia la lezione, detta stavolta di un servizio che ieri funzionava.
> - **Regressione** (*regression*, «ritorno indietro»): una cosa che andava e ha smesso di andare dopo una modifica. La prima domanda è cosa è cambiato, e chi l'ha cambiato di solito è sicuro di averlo rimesso a posto.
> - **Ripristino** (*rollback*): tornare a com'era prima della modifica. È finito quando l'hai controllato dal posto di chi usa il servizio.
>
> **Perché conta.** Un controllo fatto dal posto sbagliato chiude il biglietto e lascia il guasto.

> [!example]- Sul Mac: prepara il guasto
> ```sh
> LEZIONE=07 make rete-guasto
> ```
>
> Servono accese le tre VM. Il kit entra in una VM dalla rete di gestione, e `sudo` ti chiede la password di `remoto`. Può metterci un paio di minuti. Non aprire `lab/networking/guasti/07.sh`: è la soluzione.

**Il sintomo.**

> [!example]- Sulla Arch
> ```sh
> curl -sS -m 5 http://sito.filiale.internal/; echo "codice $?"
> ncat -v -w 5 sito.filiale.internal 80; echo "codice $?"
> ```

> [!example]- Sulla Rocky
> ```sh
> curl -sS -m 5 http://127.0.0.1/; echo "codice $?"
> ```

Sulla Arch il nome si risolve, e la connessione è rifiutata: codice 7 per `curl`, `Connection refused` per `ncat`. Sulla Rocky esce `Sito della filiale`, codice 0.

**Compito.** Trova perché il sito non si apre da fuori e riparalo. Alla fine deve essere come alla fine della lezione 06: a rispondere sulla porta 80 è il servizio `sito`, uno solo, su tutti gli indirizzi della Rocky, con il firewall acceso; e deve restare così dopo un riavvio. Valgono «Indizi» e «Comandi e soluzioni» della Modalità problema: niente soluzione, un indizio alla volta.

**Verifica.** Prima e dopo un riavvio (`make rete-spegni`, poi `make rete-avvia`):

> [!example]- Sulla Arch
> ```sh
> curl -sS -m 5 http://sito.filiale.internal/; echo "codice $?"
> ```

> [!example]- Sulla Rocky
> ```sh
> sudo ss -tlnp 'sport = :80'
> systemctl show -p MainPID sito
> systemctl is-active sito firewalld
> systemctl is-enabled sito firewalld
> ```

Dopo il riavvio aspetta di entrare nella Rocky, e al primo «rifiutata» ripeti dopo qualche secondo: il sito parte dopo SSH.

La Arch stampa `Sito della filiale`, codice 0. `ss` dà una riga sola, `0.0.0.0:80`, e il suo `pid` è lo stesso numero di `MainPID` («il PID del processo principale» del servizio). Poi `active` due volte, `enabled` due volte. Se la pagina si apre ma una di queste cose non torna, o se dopo il riavvio il sito è di nuovo giù, la riparazione non è finita.

> [!question]- Indizio 1
> Hai il messaggio del client. Quale riga della tabella è? Rileggi l'ultima colonna: quante cose puoi già smettere di sospettare, e su quale macchina resta da guardare?

> [!question]- Indizio 2
> «Sul server si apre»: con quale indirizzo l'ha provato il collega? Rifai la sua prova con l'indirizzo che usano gli altri. Hai già visto al passo 5 un servizio che si comporta così.

> [!question]- Indizio 3
> Della riga di `ss` leggi tutte e tre le cose, e non fermarti a quella che ti aspettavi: indirizzo, porta, programma. Un nome come `python3` dice poco: al passo 1 hai visto come si passa da un PID al servizio a cui appartiene.

> [!question]- Indizio 4
> Un servizio che non è come dovrebbe di solito ha lasciato scritto perché: `systemctl status` e `journalctl -u`, seguiti dal suo nome. La frase in fondo l'hai già letta al passo 5. Quando hai una riparazione, chiediti cosa succederà al prossimo avvio, prima di provarlo.

**Dopo.** Una domanda alla volta, a guasto risolto.

1. Sei in reperibilità. Alle 03:10 arriva l'allarme «sito interno: *connection timed out*», e un collega ti scrive in chat «riavvia il servizio, di solito passa». Quali sono i tuoi primi tre controlli, e da quale macchina? Cosa cambierebbe se l'allarme dicesse *connection refused*?
2. Il sito gira su `0.0.0.0:80`. Potresti metterlo su `192.168.20.20:80`: chi smetterebbe di raggiungerlo, e cosa ci guadagneresti? Perché in quel caso le righe `network-online.target` di `sito.service` diventano necessarie, e cosa leggeresti nel registro senza?
3. Un database ascolta su `0.0.0.0:3306`, ma il firewall non ha la porta nell'elenco. Da fuori non si raggiunge. È a posto? Cosa succede il giorno in cui qualcuno spegne il firewall «solo per una prova»?
4. Il monitoraggio controlla un server dei registri con `ncat -u` sulla porta 514, e segna verde se non riceve errori. In quali casi il verde è falso? Come lo controlleresti tu?
5. Dal client una porta risulta rifiutata; sul server `ss` mostra il programma giusto, sull'indirizzo giusto. Chi può aver mandato quel `RST`? Quale comando, e su quale macchina, ti dice se il `SYN` al server è arrivato?

---

## Tornare allo stato di partenza

- Il guasto lo togli con la riparazione che hai trovato, e resta.
- La bacheca e la porta 8080 le hai tolte alla fine del passo 8, il buco nero al passo 6.
- La Rocky torna quindi com'era alla fine della lezione 06, con il sito acceso su `0.0.0.0:80`: è il punto di partenza della lezione 08.

> [!example]- Sulla Debian e sulla Rocky: è rimasto qualcosa?
> ```sh
> ip route show type blackhole
> systemctl is-active bacheca
> systemctl --failed
> ```
>
> La prima riga non stampa niente. La seconda dice `inactive`, su tutte e due le macchine. La terza `0 loaded units listed`.

> [!example]- Sul Mac
> ```sh
> make rete-spegni
> make rete-stato
> ```
>
> Devono risultare tutte `poweroff`.

**Per rifare la lezione da capo** non serve altro: ricomincia da «La bacheca», in «Prima di cominciare». Se qualcosa resta storto, torna all'inizio con l'istantanea.

> [!example]- Sul Mac, a VM spente
> ```sh
> NOME=inizio-07 make rete-ripristina
> ```

## Da verificare al primo giro

Ho rifatto i passi due volte, dalla partenza al ritorno, con i comandi copiati dal testo, e il guasto dopo il primo giro, su tre VM con i sistemi veri: Arch (`ncat` 7.993, `curl` 8.24.0), Debian 13.8 (`ncat` 7.95, `tcpdump` 4.99.5), Rocky 9.8 (kernel 5.14, systemd 252, `firewalld` 1.3.4, `ncat` 7.92, `curl` 7.76). Le accendeva QEMU al posto di VirtualBox, con le stesse schede e gli stessi MAC. Il Mac era un Linux con un `VBoxManage` simulato. Ogni esito l'ho ripetuto tre volte, da connessioni nuove: messaggio e codice erano sempre gli stessi.

Con VirtualBox e macOS veri restano da vedere:

- **`curl` di macOS** (passi 5 e 6): la frase cambia con la versione. Contano la pagina e il codice: 0 per «sì», 7 per «no».
- **`nc` di macOS**, se lo usi al posto di `curl`: deriva da quello di OpenBSD, e non l'ho provato. `nc -v -w 5 192.168.56.20 80`, sul Mac, dovrebbe dire `succeeded!`.
- **Le porte in ascolto** (passo 1): `sudo ss -tlnp` sulla tua Rocky può avere righe in più o in meno di quelle scritte. Devono esserci le tre della Verifica.
- **I tempi:** la Rocky del banco era lenta, e Python ci metteva da tre a dieci secondi per mettersi in ascolto. Su una VM di VirtualBox `sleep 5` dovrebbe avanzare: se `ss` non mostra ancora la riga, ripeti.
- **Il messaggio per `192.168.20.99`** (passo 3): `No route to host` dopo circa tre secondi, con l'ICMP mandato da `192.168.10.1`. Lo mostra la cattura sulla Debian.
- **Il guasto:** `LEZIONE=07 make rete-guasto` deve finire con `guasto pronto`, e subito dopo il sintomo dev'essere quello scritto sopra.

## Fonti

- **RFC:**
  - RFC 9293: la stretta di mano a tre (3.5, figura 6), quando si manda un `RST` (3.5.2);
  - RFC 768: UDP, in tre pagine; RFC 1122: a un datagramma per una porta senza nessuno si risponde con *port unreachable* (4.1.3.1), i codici del tipo 3 (3.2.2.1);
  - RFC 792: *Destination Unreachable*; RFC 1812: il codice 13, *communication administratively prohibited* (5.2.7.1);
  - RFC 6335: le tre fasce delle porte (6).
- **Pagine di manuale:**
  - `ss(8)`: opzioni e filtri; `tcpdump(1)`: le lettere dei `Flags`; `ncat(1)`: `-w`, `-u`, `-l`; `curl(1)`: i codici 7 e 28; `nmap(1)`: gli stati delle porte;
  - `connect(2)`: `ECONNREFUSED`, `ETIMEDOUT`; `ip(7)`: `EHOSTUNREACH`, `EADDRINUSE`; `udp(7)`: gli errori che arrivano dopo; `ip-route(8)`: `blackhole`;
  - `systemctl(1)`: `daemon-reload`, `enable`, `kill`; `firewall-cmd(1)`: `--permanent`, `--reload`.
- **Kernel:** `Documentation/networking/ip-sysctl.rst`: `tcp_syn_retries`, `tcp_syn_linear_timeouts`, `icmp_ratelimit`, `ip_unprivileged_port_start`.

## Diario

Domande numerate, risposte e correzioni dei passi. Per il guasto: sintomi, ipotesi, indizi usati e cosa me l'ha fatto capire.

## Sintesi

Da scrivere a lezione finita, con le tue parole.

---

← [[06-dns|Lezione 06 — DNS]] · → Lezione 08 — Il firewall (in preparazione) · ↑ [[networking/00-percorso|Il percorso]] · [[mappa-networking|Networking]]
