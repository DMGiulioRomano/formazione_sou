---
tags:
  - lezione
  - networking
aliases:
  - Networking 06 — DNS
---
# Networking 06 — DNS

In filiale c'è un sito interno nuovo, e l'avviso è arrivato a tutti: «aprite `http://sito.filiale.internal`». Con l'indirizzo il sito si apre, con il nome no. Finora hai usato quasi solo indirizzi, e la domanda era dove andasse il pacchetto. Qui ce n'è una che viene prima: **chi ha risposto a questo nome?** A ogni passo aggiungi un punto alla catena che va dal nome all'indirizzo: un file sulla macchina, il server della filiale, il risolutore, la cache, i server su internet. Riferimenti: [[networking/00-percorso|Il percorso]], [[05-dhcp|Networking 05]], [[dns|DNS]], [[nss-utenti|Da dove vengono gli utenti]], `man nsswitch.conf`, `man resolv.conf`, `man dig`, `man dnsmasq`. Le fonti, con le pagine, sono in fondo.

## La topologia

```text
                              Mac 192.168.56.1
                                     │
 ──┬─────────────────────────┬───────┴────────────────┬───── gestione 192.168.56.0/24
   │ enp0s8 .10              │ enp0s8 .30             │ enp0s8 .20
┌──┴─────────┐       ┌───────┴────────┐         ┌─────┴──────┐
│  net-arch  │       │   net-debian   │         │ net-rocky  │
│   client   │       │ router e DHCP, │         │  il sito   │
│            │       │   e ora DNS    │         │            │
└──┬─────────┘       └─┬─────┬──────┬─┘         └─────┬──────┘
   │ enp0s9 .10     .1 │     │      │ .1              │ enp0s9 .20
   └─────[ lan ]───────┘     │      └─────[ srv ]─────┘
     192.168.10.0/24         │        192.168.20.0/24
                             │ enp0s3 10.0.2.15
                             └── NAT di VirtualBox ── internet: 1.1.1.1
```

| VM | In questa lezione | `enp0s3`, NAT | `enp0s8`, gestione | `enp0s9` | `enp0s10` |
|---|---|---|---|---|---|
| `net-arch` | il client che apre il sito | cavo staccato | `192.168.56.10` | `lan`, `192.168.10.10/24` dal DHCP | — |
| `net-debian` | router, server DHCP e dal passo 3 server DNS | `10.0.2.15/24` dal DHCP di VirtualBox | `192.168.56.30` | `lan`, `192.168.10.1/24` | `srv`, `192.168.20.1/24` |
| `net-rocky` | il server del sito | cavo staccato | `192.168.56.20` | `srv`, `192.168.20.20/24` | — |

**Stato di partenza.** La fine della [[05-dhcp|lezione 05]]: il router inoltra, maschera e distribuisce gli indirizzi della `lan`; la Arch riceve `192.168.10.10` e, come DNS, `1.1.1.1`. La Rocky sta su `srv` con l'indirizzo scritto a mano e il gateway `192.168.20.1`. `net-arch2` resta spenta.

**Cosa serve da internet.** Solo il passo 1 e il passo 8 parlano apposta con un server su internet. Ai passi 2 e 5 qualche domanda esce ancora, perché non tutte le macchine conoscono già il server della filiale: se la tua rete la blocca il passo riesce lo stesso, con un'attesa più lunga o un codice diverso, e le Verifiche dei passi 1 e 2 dicono quali. Per riparare il guasto internet non serve.

## Prima di cominciare

> [!example]- Sul Mac, con le VM spente
> ```sh
> make rete-stato
> NOME=inizio-06 make rete-istantanea
> make rete-avvia
> ```
>
> `rete-stato` deve dare tutte le VM `poweroff`. `rete-avvia`, senza `QUALI`, accende le tre di sempre. Se `inizio-06` c'è già da un giro precedente, `rete-istantanea` la rifiuta: salta la riga e torna a quella, a VM spente, con `NOME=inizio-06 make rete-ripristina`.

Poi apri quattro terminali: il Mac; la Arch, con `ssh remoto@192.168.56.10` e `su -` per i comandi da root; la Debian, con `ssh remoto@192.168.56.30`; la Rocky, con `ssh remoto@192.168.56.20`. Sulle ultime due i comandi da root passano da `sudo`. Entri sempre per indirizzo, dalla rete di gestione: qualunque cosa succeda ai nomi, tu resti dentro.

**Il sito.** Sulla Rocky metti la pagina e il programma che la serve, come servizio che riparte da solo.

> [!example]- Sulla Rocky
> ```sh
> sudo mkdir -p /srv/sito
> echo 'Sito della filiale' | sudo tee /srv/sito/index.html
> sudo tee /etc/systemd/system/sito.service << 'FINE'
> [Unit]
> Description=Sito della filiale
> Wants=network-online.target
> After=network-online.target
>
> [Service]
> ExecStart=/usr/bin/python3 -m http.server 80 --bind 0.0.0.0 --directory /srv/sito
> DynamicUser=yes
> AmbientCapabilities=CAP_NET_BIND_SERVICE
>
> [Install]
> WantedBy=multi-user.target
> FINE
> sudo systemctl daemon-reload
> sudo systemctl enable --now sito
> sudo firewall-cmd --permanent --add-service=http
> sudo firewall-cmd --reload
> sleep 5; curl -sS http://127.0.0.1/; echo "codice $?"
> ```
>
> `python3 -m http.server` è il server web che Python ha già dentro: per una pagina interna di prova basta, e non c'è niente da scaricare. `DynamicUser` lo fa girare con un utente senza privilegi creato al momento, e `AmbientCapabilities` gli lascia l'unico permesso da root che gli serve, prendere una porta sotto la 1024. Le due righe di `firewall-cmd` aprono il web sul firewall della Rocky: cosa fanno davvero è la lezione 08.
>
> L'ultima riga stampa `Sito della filiale`, codice 0. Se esce codice 7, `Failed to connect`, il programma non ha ancora finito di partire: aspetta venti secondi e ripeti l'ultima riga.

> [!example]- Sulla Debian: la rete lascia uscire le domande?
> ```sh
> dig +short +tries=1 +time=3 @1.1.1.1 example.com
> cat /etc/resolv.conf
> ```
>
> Se escono uno o più indirizzi, la rete del Mac lascia uscire le domande verso `1.1.1.1`: vai avanti. Alcune reti d'ufficio le bloccano, e allora esce `no servers could be reached`: annota l'indirizzo IPv4 della riga `nameserver`, che la Debian ha ricevuto da VirtualBox, e scrivilo al posto di `1.1.1.1` nel file `nomi.conf` del passo 3.

**Se rifai un passo.** Una risposta già ricevuta può restare in memoria, e allora il comando risponde senza chiedere a nessuno: l'esercizio sembra riuscito, o fallito, per una cosa di prima. Prima di ripetere un passo lancia `resolvectl flush-caches` («svuota le cache») sulla Arch e, dal passo 3 in poi, `sudo systemctl restart dnsmasq` sulla Debian, che si ricorda i nomi di internet. La Rocky non tiene niente. Come accorgersi che ha risposto una cache è il passo 6.

## La mappa

| # | Passo | Stato |
|---|---|---|
| 1 | La rete o il nome? | — |
| 2 | Il file locale | — |
| 3 | Il server della filiale | — |
| 4 | Il risolutore sulla macchina | — |
| 5 | Chi scrive `/etc/resolv.conf` | — |
| 6 | La cache, e due TTL | — |
| 7 | Spostare il sito | — |
| 8 | Un nome di internet | — |
| G | Il guasto: il controllo dice che il sito è giù | — |

---

## 1. La rete o il nome?

**Situazione.** Dalla Arch il sito non si apre. Prima di toccare qualcosa stabilisci di chi è il guasto: della rete, che porta i pacchetti, o del nome, che deve diventare un indirizzo. Bastano due comandi, sempre in quest'ordine: prima l'indirizzo, poi il nome.

> [!info] Il contesto
> **Lo scenario.** «Il sito non va» è la stessa frase nei due casi, e chi la dice non può saperlo.
> - **Risolvere** un nome: trovare l'indirizzo che gli corrisponde. Il programma o la libreria che lo fa per te è il **risolutore** (*resolver*).
> - **DNS** (*Domain Name System*, «sistema dei nomi di dominio», RFC 1034 e 1035, 1987): la base di dati, divisa fra moltissimi server, che lega i nomi agli indirizzi. Prima c'era un file solo, `HOSTS.TXT`, che tutte le macchine della rete si copiavano.
> - **`getent hosts`** (*get entries*, «prendi le voci»): chiede un nome come lo chiede un'applicazione.
> - **`.internal`**: il suffisso che l'ICANN, l'ente che assegna i nomi di internet, ha riservato nel 2024 alle reti private: su internet non esisterà mai.
>
> **Perché conta.** Chi salta la prova con l'indirizzo passa la mattina sul firewall per un nome che nessuno ha mai scritto da nessuna parte.

**Previsione.** Quando apri il sito con l'indirizzo, quanti pacchetti andranno a un server DNS? E con il nome, a chi arriverà la domanda? Cosa può rispondere un server su internet a un nome che esiste solo nella tua filiale?

> [!example]- Sulla Debian
> ```sh
> sudo tcpdump -n -i enp0s9 'port 53 or tcp port 80'
> ```
>
> La porta 53 è quella del DNS, la 80 quella del web. Lascialo acceso, e guardalo dopo ogni comando.

> [!example]- Sulla Arch
> ```sh
> curl -sS -m 5 http://192.168.20.20/; echo "codice $?"
> getent hosts sito.filiale.internal; echo "codice $?"
> curl -sS -m 5 http://sito.filiale.internal/; echo "codice $?"
> dig sito.filiale.internal | grep status
> ```
>
> `dig` è l'altro strumento della lezione: fa una domanda a un server DNS e ti mostra la risposta com'è. Per ora guarda solo lo stato.

> [!check]- Verifica
> Con l'indirizzo esce `Sito della filiale`, codice 0: la rete funziona, dal cavo al server. Con il nome `getent` non stampa niente, codice 2, che per lui è «voce non trovata». `curl` dice perché non ha neanche provato: `curl: (6) Could not resolve host: sito.filiale.internal`, codice 6. `dig` dà `status: NXDOMAIN`.
>
> In `tcpdump`, per il `curl` con l'indirizzo passano solo pacchetti della porta 80, da `192.168.10.10` a `192.168.20.20`: nessuno ha chiesto niente al DNS. Con il nome è il contrario:
>
> ```text
> 192.168.10.10.… > 1.1.1.1.53: … AAAA? sito.filiale.internal. …
> 1.1.1.1.53 > 192.168.10.10.…: … NXDomain …
> ```
>
> Alla porta 80 non parte niente: senza un indirizzo non c'è un posto dove mandare un pacchetto. `AAAA?` chiede l'indirizzo IPv6, `A?` quello IPv4: di solito partono tutte e due, ma se la prima risposta è «questo nome non esiste» la seconda non serve. E i comandi con il nome erano tre, le domande una sola: la Arch si è tenuta la risposta, ed è il passo 6.
>
> La domanda va a `1.1.1.1` perché l'hai scritto tu nella lezione 05, fra le cose che il DHCP consegna. La risposta è giusta: quel nome su internet non c'è, e `1.1.1.1` non può sapere come si chiamano le macchine della tua filiale.
>
> Quindi: rete sana, nome sconosciuto a chi riceve la domanda. **Chi ha risposto?** Un server pubblico, a una domanda che non è per lui.
>
> Se la tua rete blocca `1.1.1.1`, la domanda parte e non torna niente. `getent` resta fermo anche per minuti, qui e al passo 2: fermalo con Ctrl+C. `curl` si arrende dopo cinque secondi con `Resolving timed out`, codice 28. La conclusione è la stessa, rete sana e nome che non si risolve, e dal passo 4 la Arch non chiederà più là fuori.

**Perché `.internal`.** Un nome inventato, come `sito.filiale`, oggi non esiste e domani può essere venduto a qualcuno: da quel giorno le tue domande hanno una risposta sbagliata. Per questo si usa un suffisso riservato, o un sottodominio di un dominio che l'azienda possiede già.

| Suffisso | Riservato da | A cosa |
|---|---|---|
| `.internal` | ICANN, luglio 2024 | reti private: è quello della lezione |
| `home.arpa` | RFC 8375 | reti di casa |
| `.test`, `.example` | RFC 2606 e 6761 | prove ed esempi nei documenti |
| `.local` | RFC 6762 | **mDNS** (*multicast DNS*), i nomi che le macchine si annunciano da sole sul cavo. Non usarlo per un DNS normale: macOS, e i Linux con mDNS acceso, quei nomi li chiedono in giro sul cavo, non al server |

---

## 2. Il file locale

**Situazione.** La prima fonte di nomi non è un server: è un file sulla macchina, più vecchio del DNS. Sulla Rocky fai aprire il sito per nome senza nessun server, e poi guardi chi se ne accorge.

> [!info] Il contesto
> **Lo scenario.** «Da me funziona», dice il collega. Sei mesi fa si è scritto un nome in un file, e se n'è dimenticato.
> - **`/etc/hosts`**: una riga per indirizzo, seguito dai suoi nomi. È il discendente di `HOSTS.TXT`.
> - **NSS** (*Name Service Switch*, «commutatore dei servizi di nomi»): la libreria C, quando un programma chiede un nome, legge in `/etc/nsswitch.conf` a quali fonti chiedere e in che ordine. L'hai incontrato con gli [[nss-utenti|utenti]]: la riga `passwd` decide da dove vengono loro, la riga **`hosts`** da dove vengono i nomi delle macchine.
> - **`files`** e **`dns`**: due di quelle fonti, `/etc/hosts` e il DNS.
>
> **Perché conta.** Una riga dimenticata in `/etc/hosts` vince sul DNS, in silenzio, solo su quella macchina.

**Previsione.** Scrivi il nome in `/etc/hosts` sulla Rocky. `getent` lo troverà? E `curl`? E `dig`, che parla con i server DNS e basta? La Arch, che non hai toccato?

> [!example]- Sulla Rocky
> ```sh
> grep '^hosts' /etc/nsswitch.conf
> cat /etc/resolv.conf
> echo '192.168.20.20 sito.filiale.internal' | sudo tee -a /etc/hosts
> getent hosts sito.filiale.internal; echo "codice $?"
> curl -sS -m 5 http://sito.filiale.internal/; echo "codice $?"
> dig +tries=1 +time=3 sito.filiale.internal; echo "codice $?"
> ```

> [!example]- Sulla Arch
> ```sh
> getent hosts sito.filiale.internal; echo "codice $?"
> ```

> [!example]- Sulla Rocky: togli la riga
> ```sh
> sudo sed -i '/sito\.filiale\.internal/d' /etc/hosts
> getent hosts sito.filiale.internal; echo "codice $?"
> ```

> [!check]- Verifica
> Sulla Rocky `getent` stampa `192.168.20.20   sito.filiale.internal`, codice 0, e `curl` stampa la pagina. `dig`, nello stesso momento e sulla stessa macchina, dice `status: NXDOMAIN`: il nome non esiste. Il suo codice è comunque 0, perché una risposta l'ha avuta: con `dig` si legge lo stato, non il codice di uscita.
>
> Nessuno dei due sbaglia. La riga di `nsswitch.conf` comincia con `files dns`, prima il file e poi il DNS: chi passa da NSS trova il nome nel file e si ferma lì. Una domanda al DNS parte lo stesso, perché `getent hosts` cerca prima un indirizzo IPv6, e nel file c'è solo quello IPv4. `dig` non legge `nsswitch.conf` né `/etc/hosts`: manda la domanda al server di `/etc/resolv.conf`, e in fondo, alla riga `SERVER`, scrive quale.
>
> **Chi ha risposto?** A `getent` e a `curl` un file. A `dig` il server che la Rocky aveva ricevuto da VirtualBox quando la sua scheda NAT era ancora collegata: la riga `nameserver` è rimasta da allora, e i pacchetti ci arrivano passando dal router. Anche per lui il nome non esiste. Se invece `dig` dice `no servers could be reached`, codice 9, quel server non si raggiunge o la riga `nameserver` non c'è: il file basta a `getent` anche così, a `dig` no.
>
> Sulla Arch `getent` non stampa niente, codice 2: il file vale solo per la macchina in cui è scritto. Tolta la riga, anche la Rocky torna subito al codice 2.

**Il metodo che resta.** Per un nome che non va, sempre in quest'ordine: prima l'indirizzo, poi il nome; e per il nome prima `getent hosts`, che fa la strada dell'applicazione, poi `dig`, che interroga un server preciso. Se i due non sono d'accordo, la differenza sta fra l'applicazione e il server: un file, una cache, una riga di `nsswitch.conf`.

---

## 3. Il server della filiale

**Situazione.** I nomi della filiale devono stare in un posto solo, e rispondere a tutti. Il router ha già il programma giusto: `dnsmasq` fa anche il DNS, e nella lezione 05 gliel'hai spento con `port=0`. Lo riaccendi e gli dai i nomi delle macchine e del sito.

> [!info] Il contesto
> **Lo scenario.** Il giorno in cui un server cambia indirizzo, la modifica dev'essere una riga in un file, non una visita a ogni computer.
> - **Record** («registrazione»): una riga dei dati del DNS, con un nome, un tipo e un valore. **A** (*address*) dà l'indirizzo IPv4 di un nome, **AAAA** quello IPv6, lungo quattro volte tanto.
> - **PTR** (*pointer*, «puntatore»): il verso opposto, da un indirizzo al nome.
> - **CNAME** (*canonical name*, «nome canonico»): «questo nome è un altro nome per…». Serve a dare al servizio un nome suo, diverso da quello della macchina che oggi lo ospita.
> - **Autorevole** (*authoritative*): un server che risponde con dati suoi, non riferiti da altri.
>
> **Perché conta.** Chi apre `sito` non deve sapere che sta sulla `net-rocky`. Quando il sito cambia macchina, cambi un record e gli utenti non se ne accorgono: al passo 7 lo fai.

**Previsione.** Cosa risponderà il server a chi chiede un nome che non c'è? E a chi chiede l'indirizzo IPv6 di `net-rocky`, che c'è ma ha solo l'IPv4: sarà la stessa risposta? Chiedendo il nome di `192.168.20.20`, uscirà `sito` o `net-rocky`?

> [!example]- Sulla Debian
> ```sh
> sudo tee /etc/dnsmasq.d/lan.conf << 'FINE'
> # DHCP della filiale, solo sulla lan; DNS sulla lan e su srv
> interface=enp0s9
> interface=enp0s10
> no-dhcp-interface=enp0s10
> bind-interfaces
> dhcp-range=192.168.10.100,192.168.10.199,12h
> dhcp-option=option:router,192.168.10.1
> dhcp-option=option:dns-server,1.1.1.1
> # net-arch, dal MAC di enp0s9
> dhcp-host=08:00:27:00:0a:03,192.168.10.10
> FINE
> sudo tee /etc/dnsmasq.d/nomi.conf << 'FINE'
> # I nomi della filiale
> domain=filiale.internal
> local=/filiale.internal/
> host-record=net-debian.filiale.internal,192.168.10.1
> host-record=net-debian.filiale.internal,192.168.20.1
> host-record=net-rocky.filiale.internal,192.168.20.20
> cname=sito.filiale.internal,net-rocky.filiale.internal
> local-ttl=0
> # Tutto il resto lo sa qualcun altro
> no-hosts
> no-resolv
> server=1.1.1.1
> bogus-priv
> FINE
> sudo dnsmasq --test --conf-dir=/etc/dnsmasq.d; echo "codice $?"
> sudo systemctl restart dnsmasq
> systemctl is-active dnsmasq
> sudo ss -lnp 'sport = :53'
> ```
>
> Nel primo file `port=0` non c'è più, e c'è `enp0s10`, perché anche i server chiedono nomi: `no-dhcp-interface` dice che lì si risponde al DNS e non al DHCP. Il secondo è nuovo:
>
> - `domain`: il dominio della filiale. Le macchine che prendono l'indirizzo dal DHCP ci finiscono dentro con il nome che dichiarano;
> - `local=/filiale.internal/`: le domande su quel dominio si fermano qui, anche quando la risposta è «non c'è». Senza, i nomi sbagliati della filiale uscirebbero su internet;
> - `host-record`: un record A e il suo PTR, in una riga. Il router ne ha due, perché ha un piede su ogni rete. `man dnsmasq` dice che per un nome con più indirizzi solo il primo ha il PTR: scritti così, in due righe, ce l'hanno tutti e due, e lo vedi al passo 5;
> - `cname`: il nome del servizio, che rimanda al nome della macchina;
> - `local-ttl`: per ora zero, e al passo 6 vedi cosa misura;
> - `no-hosts`: non usare `/etc/hosts` del router come fonte. Su Debian contiene `127.0.1.1 net-debian`, un indirizzo che ha senso solo per il router stesso: dato a un'altra macchina, la manderebbe a parlare da sola;
> - `no-resolv` e `server`: le domande su tutto il resto vanno a `1.1.1.1`, qualunque cosa dica `/etc/resolv.conf`;
> - `bogus-priv` (*bogus*, «fasullo»): le domande al contrario sugli indirizzi privati non escono. Là fuori nessuno può sapere di chi è il tuo `192.168.20.77`.

> [!example]- Sulla Arch: leggere `dig`
> ```sh
> dig @192.168.10.1 sito.filiale.internal
> dig @192.168.10.1 stio.filiale.internal
> dig @192.168.10.1 net-rocky.filiale.internal AAAA
> dig @192.168.10.1 -x 192.168.20.20
> ```
>
> `@` sceglie a chi chiedere: senza passare da nessun file, dritto al server. `-x` fa la domanda al contrario. `stio` è un errore di battitura voluto.

> [!check]- Verifica
> Sulla Debian `--test` dice `syntax check OK`, il servizio è `active`, e `ss` mostra `dnsmasq` sulla porta 53, UDP e TCP, di `127.0.0.1`, `192.168.10.1` e `192.168.20.1`, più gli indirizzi IPv6 delle stesse schede. Sulla rete di gestione non ascolta.
>
> Di ogni risposta di `dig` guarda tre posti: lo stato e i `flags` in cima, la risposta in mezzo, `SERVER` in fondo.
>
> | Domanda | `status` | `aa` fra i `flags` | Risposta |
> |---|---|---|---|
> | `sito` | `NOERROR` | sì | due record: `sito` è un CNAME per `net-rocky`, `net-rocky` ha l'A `192.168.20.20` |
> | `stio` | `NXDOMAIN` | no | niente, `ANSWER: 0` |
> | `net-rocky`, `AAAA` | `NOERROR` | no | niente, `ANSWER: 0` |
> | `-x 192.168.20.20` | `NOERROR` | sì | un PTR: `net-rocky.filiale.internal.` |
>
> - **`NXDOMAIN`** (*non-existent domain*): quel nome non esiste. **`NOERROR`** con zero risposte: il nome esiste, ma non ha quel tipo di dato. Chi confonde i due corregge un nome che era giusto.
> - **`aa`** (*authoritative answer*): il server risponde con dati suoi. `dnsmasq` lo mette quando ha un record da darti, e non quando ti dice di no.
> - Il PTR dà il nome della macchina, non quello del servizio: `sito` è un altro nome, e di questi una macchina può averne dieci. Nella domanda l'indirizzo è scritto al contrario, `20.20.168.192.in-addr.arpa`, perché i nomi si leggono da destra, dal generale al particolare, e gli indirizzi da sinistra.
>
> **Chi ha risposto?** `SERVER: 192.168.10.1`, il router, e con dati suoi.

---

## 4. Il risolutore sulla macchina

**Situazione.** Il server sa i nomi, ma la Arch continua a chiedere a `1.1.1.1`. Non la tocchi: chi le ha detto a chi chiedere è il DHCP, ed è lì che si cambia. Poi spegni il server e guardi che aspetto ha un nome quando nessuno può rispondere.

> [!info] Il contesto
> **Lo scenario.** Il DNS della sede si ferma. Al telefono dicono «non va internet», perché per chi lavora i nomi *sono* internet.
> - **Risolutore stub** (*stub*, «moncone»): quello di una macchina normale. Non cerca da sé: passa la domanda a un server che lo fa.
> - **`systemd-resolved`**: su Arch, il servizio che fa da risolutore per tutta la macchina. Sta in ascolto su `127.0.0.53`, un indirizzo di loopback, e a sua volta chiede al DNS che ogni scheda ha ricevuto.
> - **`SERVFAIL`** (*server failure*): «non sono riuscito a saperlo». È diverso da `NXDOMAIN`, che è «lo so, e non esiste».
>
> **Perché conta.** `NXDOMAIN` è un nome sbagliato o mai scritto, `SERVFAIL` è un server che non ce la fa. Si riparano in due posti diversi, e l'applicazione li racconta con la stessa frase.

**Previsione.** Cambiata l'opzione sul server DHCP, la Arch lo sa subito? Con `dig`, senza `@`, chi risulterà aver risposto: `192.168.10.1` o qualcun altro? E a server DNS spento, l'indirizzo `http://192.168.20.20/` si aprirà ancora?

> [!example]- Sulla Debian
> ```sh
> sudo sed -i 's/dns-server,1\.1\.1\.1/dns-server,192.168.10.1/' /etc/dnsmasq.d/lan.conf
> grep dns-server /etc/dnsmasq.d/lan.conf
> sudo systemctl restart dnsmasq
> ```

> [!example]- Sulla Arch
> ```sh
> networkctl reconfigure enp0s9; sleep 8
> resolvectl status enp0s9 --no-pager
> grep '^hosts' /etc/nsswitch.conf
> cat /etc/resolv.conf
> getent hosts sito.filiale.internal; echo "codice $?"
> dig sito.filiale.internal | grep -E 'status|SERVER'
> curl -sS -m 5 http://sito.filiale.internal/; echo "codice $?"
> ```

> [!check]- Verifica
> `resolvectl status` dà `Current DNS Server: 192.168.10.1`: è arrivato con il lease. `networkctl reconfigure` serviva a chiederlo subito: da sola la Arch l'avrebbe saputo al prossimo rinnovo, anche dopo sei ore, e una modifica al DHCP va sempre pensata così.
>
> Il nome adesso c'è: `getent` stampa `192.168.20.20   net-rocky.filiale.internal`, codice 0, con il nome canonico al posto di quello che hai chiesto, e `curl` la pagina. `dig` dà `status: NOERROR`, ma `SERVER: 127.0.0.53`: ha risposto un programma che sta sulla Arch, e in `/etc/resolv.conf` l'unico `nameserver` è lui. Il server vero sta un passo più indietro, e te lo dice `resolvectl status`.
>
> La riga `hosts` è diversa da quella della Rocky: c'è `resolve`, che è `systemd-resolved` interrogato senza passare dalla porta 53. `[!UNAVAIL=return]` vuol dire: se è in funzione, la sua risposta è quella buona e ci si ferma. Quindi `files` non viene quasi mai letto. Il file però conta lo stesso, perché `systemd-resolved` legge `/etc/hosts` per conto suo: su questa macchina una riga lì dentro la vede **anche `dig`**, finché non scrivi `@192.168.10.1`. Sulla Rocky, al passo 2, era il contrario.

**Il server è spento.** Fermi solo `dnsmasq`: il router continua a inoltrare.

> [!example]- Sulla Debian
> ```sh
> sudo systemctl stop dnsmasq
> ```

> [!example]- Sulla Arch
> ```sh
> curl -sS -m 5 http://192.168.20.20/; echo "codice $?"
> curl -sS -m 5 http://sito.filiale.internal/; echo "codice $?"
> dig sito.filiale.internal | grep -E 'status|SERVER'
> dig @192.168.10.1 +tries=1 sito.filiale.internal; echo "codice $?"
> ```

> [!example]- Sulla Debian: il server torna
> ```sh
> sudo systemctl start dnsmasq
> ```

> [!check]- Verifica
> Con l'indirizzo il sito si apre, come prima: la rete non ha perso niente. Con il nome, `curl: (6) Could not resolve host`, codice 6: è **la stessa frase** del passo 1, quando il nome non esisteva. Dal messaggio dell'applicazione i due casi non si distinguono.
>
> Con `dig` sì. Da `127.0.0.53` arriva `status: SERVFAIL`: il risolutore della Arch è vivo, ma non è riuscito a saperlo. Chiedendo dritto al router esce `communications error to 192.168.10.1#53: connection refused` e poi `no servers could be reached`, codice 9: la macchina c'è e ha rifiutato, su quella porta non ascolta nessuno.
>
> | Cosa vedi | Chi parla | Cosa cercare |
> |---|---|---|
> | `NXDOMAIN` | un server che sa la risposta | il nome, o il server sbagliato |
> | `SERVFAIL` | un server che non ha potuto saperla | il server **dopo** quello che ti ha risposto |
> | `connection refused` | la macchina, senza il servizio | il servizio DNS |
> | `timed out` | nessuno | la rete, un firewall, la macchina spenta |
>
> L'ultima riga qui non l'hai vista. Si riconosce dall'attesa: `dig` si arrende dopo una quindicina di secondi, un'applicazione dopo dieci secondi sulla Rocky e dopo minuti sulla Arch.

---

## 5. Chi scrive `/etc/resolv.conf`

**Situazione.** La Rocky e la Debian chiedono ancora altrove. La mossa che viene in mente è aprire `/etc/resolv.conf` e scriverci il server giusto. La fai, vedi che funziona, e poi vedi quanto dura.

> [!info] Il contesto
> **Lo scenario.** Un collega «sistema il DNS» alle sei di sera, prova, funziona. La macchina si riavvia dopo due settimane, di notte, e nessuno collega più le due cose.
> - **`/etc/resolv.conf`** (*resolver configuration*): il file in cui la libreria C legge a quale server DNS chiedere, alla riga `nameserver`. Ne accetta tre al massimo.
> - Una volta si scriveva a mano. Oggi di solito lo scrive il programma che configura la rete, ogni volta che una scheda si attiva o un lease si rinnova, e butta via quello che c'era.
>
> **Perché conta.** Una modifica che regge fino al riavvio è peggio di nessuna modifica: mentre la provi, funziona. Prima di toccare quel file si cerca chi lo scrive, e si cambia lì.

**Previsione.** Sulla Debian scrivi il server a mano. Il nome si risolverà? E dopo che la scheda si è spenta e riaccesa? Guarda la prima riga del file prima di rispondere.

> [!example]- Sulla Debian: a mano
> ```sh
> cat /etc/resolv.conf
> echo 'nameserver 127.0.0.1' | sudo tee /etc/resolv.conf
> getent hosts sito.filiale.internal; echo "codice $?"
> sudo ifdown enp0s3; sudo ifup enp0s3
> cat /etc/resolv.conf
> getent hosts sito.filiale.internal; echo "codice $?"
> ```
>
> `127.0.0.1` è la macchina stessa: il server DNS gira qui. `ifdown` e `ifup` spengono e riaccendono la scheda verso internet; quella di gestione, da cui sei entrato, resta com'è.

> [!example]- Sulla Debian: dove si cambia davvero
> ```sh
> grep -q '^static domain_name_servers' /etc/dhcpcd.conf || printf '\ninterface enp0s3\nstatic domain_name_servers=127.0.0.1\n' | sudo tee -a /etc/dhcpcd.conf
> sudo ifdown enp0s3; sudo ifup enp0s3
> cat /etc/resolv.conf
> getent hosts sito.filiale.internal; echo "codice $?"
> ```

> [!example]- Sulla Rocky
> ```sh
> cat /etc/resolv.conf
> sudo nmcli connection modify srv ipv4.dns 192.168.20.1
> sudo nmcli connection up srv
> cat /etc/resolv.conf
> getent hosts sito.filiale.internal; echo "codice $?"
> dig sito.filiale.internal | grep -E 'status|SERVER'
> echo '# riga scritta a mano' | sudo tee -a /etc/resolv.conf
> sudo nmcli connection up srv
> cat /etc/resolv.conf
> ```

> [!example]- Sulla Arch
> ```sh
> ls -l /etc/resolv.conf
> cat /etc/resolv.conf
> resolvectl dns
> ```

> [!check]- Verifica
> **Debian.** Scritto a mano, il nome si risolve subito, codice 0. Dopo `ifdown` e `ifup` la riga `nameserver` è di nuovo quella di prima e `getent` torna al codice 2. L'autore si firma nella prima riga, `# Generated by dhcpcd from enp0s3.dhcp`: **`dhcpcd`** (*DHCP client daemon*) è il client DHCP, e riscrive il file a ogni lease. In `/etc/dhcpcd.conf` gli dici che su quella scheda, qualunque cosa arrivi dal DHCP, il DNS è `127.0.0.1`: dopo la riaccensione il file dice `nameserver 127.0.0.1`, l'ha scritto lui, e il nome si risolve. Dalla 7.1 il NAT di VirtualBox parla anche IPv6 e può annunciare un secondo DNS: allora la prima riga nomina pure `enp0s3.ra`, e sotto c'è un `nameserver` in più, lungo e con i due punti. Non cambia niente: `127.0.0.1` resta il primo, e la libreria C passa all'altro solo se il primo non le dà una risposta.
>
> **Rocky.** Prima riga: `# Generated by NetworkManager`. Il DNS sta nel profilo, accanto all'indirizzo e al gateway. Con `ipv4.dns` nel profilo il file dice `nameserver 192.168.20.1`, il nome si risolve e `dig` dà `SERVER: 192.168.20.1`. La riga aggiunta a mano sparisce alla riattivazione successiva. Attenzione alla riga che c'era all'inizio, rimasta da una scheda ormai staccata: finché nessun profilo attivo ha un DNS, NetworkManager non riscrive il file né quando riattivi una connessione né al riavvio. Una modifica a mano, lì, sarebbe sembrata definitiva, fino al giorno in cui qualcuno mette un DNS in un profilo.
>
> **Arch.** Non è un file: è un collegamento a `/run/systemd/resolve/stub-resolv.conf`, e in cima c'è scritto `Do not edit`. Dentro c'è sempre `127.0.0.53`, qualunque sia il DNS vero, che `resolvectl dns` mostra per ogni scheda: `192.168.10.1` su `enp0s9`. Si cambia nel DHCP, come hai fatto al passo 4.
>
> | Macchina | Chi scrive il file | Dove si cambia |
> |---|---|---|
> | Debian | `dhcpcd` | `/etc/dhcpcd.conf` |
> | Rocky | NetworkManager | il profilo, con `nmcli` |
> | Arch | nessuno: è un collegamento a un file di `systemd-resolved` | il DHCP, o il file `.network` della scheda |
>
> Dipende da come è installata la macchina, non solo dalla distribuzione. Su un server che non conosci cominci da `ls -l /etc/resolv.conf` e dalle sue prime righe.

**Nei due versi.** Ora le tre macchine chiedono tutte al router. Controlla ogni nome, e poi ogni indirizzo.

> [!example]- Sulla Arch, sulla Debian e sulla Rocky
> ```sh
> for n in net-arch net-debian net-rocky sito; do getent hosts $n.filiale.internal || echo "$n: codice $?"; done
> for i in 192.168.10.10 192.168.10.1 192.168.20.1 192.168.20.20; do getent hosts $i || echo "$i: codice $?"; done
> ```

> [!check]- Verifica
> Le stesse righe sulle tre macchine:
>
> ```text
> 192.168.10.10   net-arch.filiale.internal
> 192.168.10.1    net-debian.filiale.internal
> 192.168.20.1    net-debian.filiale.internal
> 192.168.20.20   net-rocky.filiale.internal
> 192.168.20.20   net-rocky.filiale.internal
> ```
>
> e poi una riga per ciascuno dei quattro indirizzi, con il suo nome. Sulla Debian e sulla Rocky, accanto al nome canonico di `sito`, c'è anche quello che hai chiesto. Le due righe di `net-debian` possono uscire scambiate: quando un nome ha più indirizzi l'ordine non conta, e il server lo fa girare apposta.
>
> - `net-arch` non l'hai scritto da nessuna parte: `dnsmasq` ha preso il nome che la Arch dichiara quando chiede il lease, e gli ha messo dietro il `domain`. Per questo il server DNS sta bene insieme al server DHCP.
> - `getent hosts` con un indirizzo cerca **il nome**, cioè il PTR. Un codice 2 qui direbbe che manca il record al contrario, non che la macchina è spenta. `getent ahosts 192.168.20.77` invece stampa l'indirizzo e codice 0, anche se non esiste: gli hai già dato ciò che cercava, e non ha chiesto a nessuno.
>
> **Chi ha risposto?** A tutte e tre, il router.

---

## 6. La cache, e due TTL

**Situazione.** Fra due giorni il sito cambia macchina, e il cambio è una riga in `nomi.conf`. Prima devi sapere quanto ci mettono gli altri ad accorgersene, perché chi ha già ricevuto una risposta non la richiede ogni volta.

> [!info] Il contesto
> **Lo scenario.** «Ho corretto il record, ma da me va ancora sul server vecchio.» Il record è giusto: la risposta vecchia è rimasta da qualche parte lungo la strada.
> - **Cache** (dal francese *cacher*, «nascondere»; in informatica dagli anni Sessanta): una copia tenuta vicino, per non rifare la strada.
> - **TTL** di un record (*Time To Live*, «tempo da vivere»): per quanti **secondi** chi riceve la risposta può tenerla in cache. Lo decide chi ha i dati.
> - **TTL** di un pacchetto IP: lo stesso nome, un'altra cosa. È quello della [[03-il-router|lezione 03]]: quanti **router** il pacchetto può ancora attraversare.
>
> **Perché conta.** Il TTL è quanto a lungo un tuo errore, o un tuo cambiamento, resta in giro dopo che l'hai corretto.

**Previsione.** La Arch chiede due volte di fila lo stesso nome: quante domande arrivano al router? E se il record ha un TTL di 120 secondi? Che numero mostrerà `dig` alla seconda volta? E sulla Rocky, dove `systemd-resolved` non c'è?

> [!example]- Sulla Debian
> ```sh
> sudo tcpdump -n -i any 'port 53'
> ```
>
> `-i any` ascolta su tutte le schede, e davanti a ogni riga scrive quale. Lascialo acceso.

> [!example]- Sulla Arch
> ```sh
> dig +noall +answer sito.filiale.internal
> dig +noall +answer sito.filiale.internal
> ```
>
> `+noall +answer` stampa solo la risposta. Il secondo campo è il TTL.

> [!example]- Sulla Debian, in un secondo terminale: un TTL
> ```sh
> sudo sed -i 's/^local-ttl=.*/local-ttl=120/' /etc/dnsmasq.d/nomi.conf
> sudo systemctl restart dnsmasq
> ```
>
> `local-ttl` è il TTL dei nomi della filiale. Due minuti servono a non aspettare: su una rete vera si va di solito da qualche minuto a un giorno.

> [!example]- Sulla Arch
> ```sh
> dig +noall +answer sito.filiale.internal
> sleep 5; dig +noall +answer sito.filiale.internal
> resolvectl query sito.filiale.internal
> resolvectl flush-caches
> dig +noall +answer sito.filiale.internal
> dig @192.168.10.1 +noall +answer sito.filiale.internal
> ```

> [!example]- Sulla Rocky
> ```sh
> dig +noall +answer sito.filiale.internal
> sleep 5; dig +noall +answer sito.filiale.internal
> ```

> [!check]- Verifica
> **Senza TTL.** Le due risposte dicono `0`, e in `tcpdump` le domande che arrivano al router sono due: una risposta che vale zero secondi non si può tenere.
>
> **Con il TTL.** La prima volta esce `120`; cinque secondi dopo circa `115`, e al router non è arrivata nessuna domanda nuova. Il numero scende perché stai leggendo una copia, e il risolutore ti dice quanto le resta. `resolvectl query` lo scrive in chiaro: `Data from: cache`. Dopo `flush-caches` si torna a `120`, e la domanda al router riparte. Con `@192.168.10.1` è sempre `120`: chi ha i dati non ha copie che invecchiano. Se vedi passare un `AAAA?` per `net-rocky` è `resolvectl query`, che vuole sapere anche l'IPv6: la risposta è vuota, e quella non è finita in cache.
>
> **Sulla Rocky** è `120` tutte e due le volte, con due domande sulla scheda `enp0s10`. Qui il risolutore è la libreria C, che non ricorda niente.
>
> **Chi ha risposto?** Sulla Arch, la seconda volta, la sua cache. È così che ti accorgi di guardare una copia: **il TTL scende da una domanda all'altra**.

**I due TTL, uno accanto all'altro.**

> [!example]- Sulla Arch
> ```sh
> ping -c 1 192.168.20.20 | grep ttl; dig +noall +answer sito.filiale.internal
> sleep 10
> ping -c 1 192.168.20.20 | grep ttl; dig +noall +answer sito.filiale.internal
> ```

> [!check]- Verifica
> ```text
> 64 bytes from 192.168.20.20: icmp_seq=1 ttl=63 time=…
> sito.filiale.internal.	92	IN	CNAME	net-rocky.filiale.internal.
> net-rocky.filiale.internal. 92	IN	A	192.168.20.20
> 64 bytes from 192.168.20.20: icmp_seq=1 ttl=63 time=…
> sito.filiale.internal.	81	IN	CNAME	net-rocky.filiale.internal.
> net-rocky.filiale.internal. 81	IN	A	192.168.20.20
> ```
>
> I numeri del DNS da te sono altri, ma fra la prima e la seconda volta sono scesi di circa dieci. Il `ttl` di `ping` è rimasto `63`.
>
> | | TTL del pacchetto IP | TTL del record DNS |
> |---|---|---|
> | Cosa conta | router attraversati | secondi |
> | Chi lo fa scendere | ogni router, di uno | il tempo che passa, in una cache |
> | A zero | il pacchetto si butta | la copia si butta, e si richiede |
> | Il valore di partenza | lo sceglie chi spedisce, qui 64 | lo sceglie chi ha i dati, qui 120 |
> | Con che comando | `ping`, `ttl=` | `dig`, secondo campo |
>
> `63` è 64 meno un router, la Debian, e resta tale finché la strada non cambia: aspettare non serve a niente.

---

## 7. Spostare il sito

**Situazione.** Il sito passa a una macchina nuova, `192.168.20.21`. Una macchina in più il banco non ce l'ha: la fa la Rocky, che prende un secondo indirizzo. Lo sposti due volte: la prima di fretta, la seconda come si fa.

> [!info] Il contesto
> **Lo scenario.** Venerdì sera, trasloco del sito. Il record è cambiato, dal tuo portatile si apre, si spegne la macchina vecchia. Lunedì metà degli utenti non entra.
> - **Migrazione** (*migration*): spostare un servizio da una macchina a un'altra mentre qualcuno lo usa.
> - **Disservizio** (*downtime*): il tempo in cui il servizio non risponde.
> - **Propagazione** (*propagation*): la parola con cui si racconta questa attesa. Inganna un po': nessuno spedisce il record nuovo in giro. Sono le copie vecchie che scadono, ognuna quando tocca a lei.
>
> **Perché conta.** Il tempo di attesa si decide prima del trasloco, non dopo: chi ha in mano una risposta che dura un giorno, la tiene un giorno.

**Previsione.** Cambi il record e nello stesso momento togli il vecchio indirizzo. Per quanto tempo, al massimo, la Arch non aprirà il sito? E per il server DNS il cambio quando è avvenuto? Poi: se vuoi che nessuno se ne accorga, cosa fai **prima** di cambiare il record, e quanto aspetti?

> [!example]- Sulla Arch, in un secondo terminale: un utente che ricarica la pagina
> ```sh
> while sleep 1; do printf '%s  ' "$(date +%T)"; curl -s -m 2 -o /dev/null -w '%{remote_ip} %{http_code}\n' http://sito.filiale.internal/; done
> ```
>
> Ogni riga dice l'ora, l'indirizzo da cui è arrivata la pagina e il codice: `200` è la pagina, `000` è nessuna risposta. Lascialo acceso per tutto il passo.

**Di fretta.** Prima il record, e subito dopo la macchina vecchia si spegne.

> [!example]- Sulla Debian
> ```sh
> sudo sed -i 's/^cname=.*/host-record=nuovo.filiale.internal,192.168.20.21\ncname=sito.filiale.internal,nuovo.filiale.internal/' /etc/dnsmasq.d/nomi.conf
> grep filiale.internal, /etc/dnsmasq.d/nomi.conf
> sudo systemctl restart dnsmasq
> dig @127.0.0.1 +noall +answer sito.filiale.internal
> ```

> [!example]- Sulla Rocky
> ```sh
> sudo nmcli connection modify srv ipv4.addresses 192.168.20.21/24
> sudo nmcli device reapply enp0s9
> ip -br -4 addr show enp0s9
> ```
>
> `reapply` («riapplica») porta sulla scheda ciò che è cambiato nel profilo, senza spegnerla e riaccenderla come fa `connection up`.

> [!example]- Sulla Arch, nel primo terminale
> ```sh
> dig +noall +answer sito.filiale.internal
> dig @192.168.10.1 +noall +answer sito.filiale.internal
> ```
>
> Poi guarda il ciclo finché non torna `200`.

> [!check]- Verifica
> Dal router, `dig @192.168.10.1` dà subito il valore nuovo: `sito` è un CNAME per `nuovo`, che ha `192.168.20.21`. Per il server il cambio è avvenuto nel momento in cui l'hai fatto.
>
> `dig` senza `@` dà ancora `net-rocky` e `192.168.20.20`, con un TTL più basso di 120: sono i secondi che mancano. E l'utente lo paga:
>
> ```text
> 14:38:49  192.168.20.20 200
> 14:38:51   000
> …
> 14:39:51   000
> 14:39:54  192.168.20.21 200
> ```
>
> Qui il sito è mancato per un minuto. Il buco dura quanto restava da vivere alla copia quando hai spento il vecchio indirizzo: al massimo due minuti con questo TTL, un giorno con un TTL di un giorno. Ricaricare la pagina non serve. `resolvectl flush-caches` riparerebbe la Arch, ma quella macchina sola: le cache degli altri non le puoi svuotare tu.
>
> **Chi ha risposto?** All'utente, per tutto quel tempo, la cache della sua macchina.

**Con metodo.** Il sito torna su `192.168.20.20`, che adesso è la macchina nuova. L'ordine è tutto.

> [!example]- 1. Sulla Rocky: la macchina nuova si accende, la vecchia resta
> ```sh
> sudo nmcli connection modify srv +ipv4.addresses 192.168.20.20/24
> sudo nmcli device reapply enp0s9
> ip -br -4 addr show enp0s9
> ```

> [!example]- 2. Sulla Debian: il TTL scende, il record no
> ```sh
> sudo sed -i 's/^cname=.*/cname=sito.filiale.internal,nuovo.filiale.internal,5/' /etc/dnsmasq.d/nomi.conf
> sudo systemctl restart dnsmasq
> dig @127.0.0.1 +noall +answer sito.filiale.internal
> ```
>
> Il numero in fondo a `cname` è il TTL di quel record soltanto: gli altri restano a 120.

> [!example]- 3. Sulla Arch: la macchina nuova risponde? E il TTL vecchio è scaduto?
> ```sh
> curl -sS -m 5 http://192.168.20.20/; echo "codice $?"
> while sleep 10; do dig +noall +answer sito.filiale.internal; done
> ```
>
> Ogni riga ha due record: guarda il primo, quello di `sito`. Quando il suo TTL è 5 o meno, ferma il ciclo con Ctrl+C.

> [!example]- 4. Sulla Debian: adesso cambia il record
> ```sh
> sudo sed -i 's/^cname=.*/cname=sito.filiale.internal,net-rocky.filiale.internal,5/' /etc/dnsmasq.d/nomi.conf
> sudo systemctl restart dnsmasq
> ```
>
> Guarda il ciclo sulla Arch: aspetta che dica `192.168.20.20`, e poi altri dieci secondi.

> [!example]- 5. Sulla Rocky: la macchina vecchia si spegne
> ```sh
> sudo nmcli connection modify srv -ipv4.addresses 192.168.20.21/24
> sudo nmcli device reapply enp0s9
> ip -br -4 addr show enp0s9
> ```

> [!example]- 6. Sulla Debian: il TTL torna alto
> ```sh
> sudo sed -i -e '/nuovo\.filiale\.internal,/d' -e 's/^cname=.*/cname=sito.filiale.internal,net-rocky.filiale.internal/' -e 's/^local-ttl=.*/local-ttl=300/' /etc/dnsmasq.d/nomi.conf
> cat /etc/dnsmasq.d/nomi.conf
> sudo systemctl restart dnsmasq
> dig @127.0.0.1 +noall +answer sito.filiale.internal
> ```
>
> `nuovo` non serve più a nessuno, e se ne va anche lui.

> [!check]- Verifica
> Nel ciclo dell'utente le righe passano da `192.168.20.21 200` a `192.168.20.20 200` senza nessun `000` in mezzo: il sito si è spostato e nessuno se n'è accorto. Alla fine `dig` sulla Debian dà `300` per tutti e due i record, e in `nomi.conf` non c'è più `nuovo`.
>
> Cosa ha fatto la differenza, passo per passo:
>
> - **1 e 5:** il vecchio e il nuovo rispondono insieme, per tutto il tempo in cui qualcuno può avere ancora la risposta vecchia;
> - **2:** il TTL si abbassa **prima**, con il record ancora quello di prima;
> - **3:** si aspetta il TTL **vecchio**, 120 secondi. Chi aveva chiesto un attimo prima del punto 2 ha una copia che dura ancora due minuti, e del TTL nuovo non sa niente;
> - **4:** adesso le copie in giro durano 5 secondi al massimo. Un errore qui si corregge in 5 secondi;
> - **6:** il TTL risale, perché un TTL basso vuol dire più domande al server, e un'interruzione del server che si sente prima.
>
> **Chi ha risposto?** Per i primi secondi dopo il punto 4 ancora la cache, poi il router: la catena è la stessa della volta prima, è cambiato quanto dura la copia.

**Il riavvio.** I nomi devono tornare da soli.

> [!example]- Sul Mac
> ```sh
> make rete-spegni
> make rete-stato
> make rete-avvia
> ```
>
> Fra il primo e il terzo comando aspetta che `rete-stato` le dia tutte `poweroff`: `rete-spegni` chiede lo spegnimento e torna subito.

> [!example]- Sulla Arch, sulla Debian e sulla Rocky
> ```sh
> cat /etc/resolv.conf
> for n in net-arch net-debian net-rocky sito; do getent hosts $n.filiale.internal || echo "$n: codice $?"; done
> for i in 192.168.10.10 192.168.10.1 192.168.20.1 192.168.20.20; do getent hosts $i || echo "$i: codice $?"; done
> ```

> [!example]- Poi, sulla Arch e sulla Rocky
> ```sh
> curl -sS -m 5 http://sito.filiale.internal/; echo "codice $?"
> ```

> [!check]- Verifica
> Le stesse righe del passo 5, sulle tre macchine: cinque nomi, quattro indirizzi. `/etc/resolv.conf` dice ancora `127.0.0.53` sulla Arch, `127.0.0.1` sulla Debian, `192.168.20.1` sulla Rocky, e il sito si apre per nome dalle altre due.
>
> Se subito dopo l'avvio un nome manca, aspetta un minuto e riprova: la Arch deve prima ricevere l'indirizzo dal router, e il router deve prima finire di accendersi.

---

## 8. Un nome di internet

**Questo passo ha bisogno di internet.** Se la rete del Mac blocca `1.1.1.1` e in `nomi.conf` non hai ancora messo l'altro indirizzo, vedi «Prima di cominciare». Se non esce niente comunque, saltalo: né il guasto né la lezione 07 ne hanno bisogno.

**Situazione.** La Arch chiede tutto al router, anche i nomi che il router non conosce. Segui la domanda oltre la filiale.

> [!info] Il contesto
> **Lo scenario.** I nomi interni vanno, quelli di internet no, o il contrario. Se sai dove le due strade si separano, sai già dove guardare.
> - **Inoltro** (*forwarding*): `dnsmasq` non cerca da sé un nome che non è suo; passa la domanda al server della riga `server=`.
> - **Risolutore ricorsivo** (*recursive resolver*): il server che fa la ricerca per intero al posto tuo, partendo dalla radice. `1.1.1.1` è uno di questi.
> - **Radice** (*root*), poi `com`, poi `example.com`: i nomi si leggono da destra. Ogni livello sa solo a chi passare la domanda per il successivo, e l'ultimo ha i dati.
> - **`example.com`**: un dominio vero, riservato per gli esempi (RFC 2606).
>
> **Perché conta.** Fra te e chi ha i dati ci sono almeno tre cache, e ognuna può avere una copia di un'età diversa.

**Previsione.** Chiedi due volte `example.com` direttamente al router. Quante domande usciranno da `enp0s3`? Fra le parole della riga `flags` ci sarà ancora `aa`? Il TTL sarà lo stesso?

> [!example]- Sulla Debian
> ```sh
> sudo tcpdump -n -i any 'port 53'
> ```

> [!example]- Sulla Arch
> ```sh
> dig @192.168.10.1 example.com | grep -E 'status|;; flags|^example'
> sleep 5; dig @192.168.10.1 example.com | grep -E 'status|;; flags|^example'
> getent hosts example.com
> getent ahostsv4 example.com
> ```

> [!check]- Verifica
> Qui conta la forma, non il valore: gli indirizzi e il TTL di `example.com` li decide chi lo gestisce, e oggi possono essere altri.
>
> - La prima volta la domanda della Arch entra nel router da `enp0s9`, ne parte un'altra da `enp0s3` verso `1.1.1.1`, e la risposta rifà la strada al contrario. La seconda volta da `enp0s3` non esce niente: il router ha una cache anche lui, e il TTL è sceso di circa cinque secondi.
> - Stato `NOERROR`, ma fra i `flags` non c'è `aa`: il router riferisce una risposta di altri. Confrontalo con `dig @192.168.10.1 sito.filiale.internal`, dove `aa` c'è.
> - `getent hosts` può stampare gli indirizzi IPv6, quelli lunghi con i due punti: se un nome ne ha, `getent hosts` mostra solo loro. `getent ahostsv4` («tutti gli indirizzi, versione 4») dà quelli IPv4.
>
> **Chi ha risposto?** La prima volta `1.1.1.1`, che a sua volta l'ha saputo da altri; la seconda, la cache del router. Se esce `SERVFAIL`, o non torna niente, i nomi di internet non vanno e quelli della filiale sì: il router sta bene, e il guasto è dalla riga `server=` in poi.

**La catena intera.**

```text
applicazione, getent ── nsswitch.conf ─┬─ /etc/hosts                              passo 2
                                       └─ il risolutore della macchina            passi 4 e 5
                                            │  Arch: 127.0.0.53, con una cache    passo 6
                                            │  Rocky e Debian: la libreria C, senza cache
                                            └─ 192.168.10.1, il server della filiale    passo 3
                                                 │  filiale.internal: risponde lui
                                                 └─ 1.1.1.1 ── radice ── com ── example.com   passo 8

dig @server ────────────────────────────── entra direttamente dal server che gli dici
```

---

## Il guasto: il controllo dice che il sito è giù

**Situazione.** Sulla Rocky gira ogni mattina un controllo che apre `http://sito.filiale.internal/`, e stamattina dice che il sito è giù. Gli utenti lo aprono senza problemi. Ieri un collega ha lavorato sulla Rocky per un aggiornamento, e sul biglietto ha scritto: «fatto, i nomi vanno».

> [!info] Il contesto
> **Lo scenario.** Un sito si controlla spesso da una macchina sola, e il risultato vale per quella macchina. Qui quella macchina è anche il server che ospita il sito.
> - **Monitoraggio** (*monitoring*): le prove che si ripetono da sole e avvisano quando falliscono.
> - **Falso allarme** (*false positive*): il controllo è rosso e il servizio funziona. Non vuol dire che non ci sia niente da riparare: qualcosa di diverso da ciò che credi si è rotto davvero.
>
> **Perché conta.** Un controllo che grida per il motivo sbagliato si finisce per ignorarlo, anche il giorno che ha ragione.

> [!example]- Sul Mac: prepara il guasto
> ```sh
> LEZIONE=06 make rete-guasto
> ```
>
> Servono accese le tre VM, come alla fine del passo 7. Il kit entra in una VM dalla rete di gestione, e `sudo` ti chiede la password di `remoto`. Ci mette fino a un minuto. Non aprire `lab/networking/guasti/06.sh`: è la soluzione.

**Il sintomo.**

> [!example]- Sulla Rocky
> ```sh
> curl -sS -m 30 http://sito.filiale.internal/; echo "codice $?"
> curl -sS -m 5 http://192.168.20.20/; echo "codice $?"
> ```

> [!example]- Sulla Arch
> ```sh
> curl -sS -m 5 http://sito.filiale.internal/; echo "codice $?"
> ```

Sulla Rocky `curl: (6) Could not resolve host: sito.filiale.internal`, codice 6; poi, con l'indirizzo, `Sito della filiale`, codice 0. La prima risposta può farsi aspettare. Sulla Arch il nome si apre, codice 0.

**Compito.** Trova perché la Rocky non apre il sito per nome e riparala. La riparazione deve valere per tutti i nomi della filiale, nei due versi, e restare dopo un riavvio. Valgono «Indizi» e «Comandi e soluzioni» della Modalità problema: niente soluzione, un indizio alla volta.

**Verifica.** Sulla Rocky, prima e dopo un riavvio (`make rete-spegni`, poi `make rete-avvia`):

> [!example]- Sulla Rocky
> ```sh
> curl -sS -m 5 http://sito.filiale.internal/; echo "codice $?"
> for n in net-arch net-debian net-rocky sito; do getent hosts $n.filiale.internal || echo "$n: codice $?"; done
> for i in 192.168.10.10 192.168.10.1 192.168.20.1 192.168.20.20; do getent hosts $i || echo "$i: codice $?"; done
> grep filiale /etc/hosts
> echo '# riga scritta a mano' | sudo tee -a /etc/resolv.conf
> sudo nmcli connection up srv
> cat /etc/resolv.conf
> ```

Il `curl` stampa la pagina, codice 0. I due cicli danno le stesse righe della Verifica del riavvio, al passo 7. `grep` non stampa niente. Le ultime tre righe rifanno la prova del passo 5: `/etc/resolv.conf` è uguale, riga per riga e a partire dalla prima, a quello che hai visto sulla Rocky alla fine di quel passo, e la riga scritta a mano non c'è più. Se c'è ancora, se ne manca un'altra o se `tee` dà un errore, il nome si apre ma la riparazione non è finita.

> [!question]- Indizio 1
> Prima l'indirizzo, poi il nome: il sintomo ti ha già detto quale dei due è malato. Ora la domanda della lezione, sulla Rocky: **chi ha risposto?** Uno dei due strumenti lo scrive in fondo, e in cima scrive cosa.

> [!question]- Indizio 2
> A chi chiede oggi la Rocky, e a chi le hai detto di chiedere al passo 5? Guarda i due posti, quello che si legge e quello in cui si decide, e confrontali.

> [!question]- Indizio 3
> Al passo 5 hai visto cosa succede al file quando la connessione si riattiva. Rifai la prova. È successa la stessa cosa? Guarda la prima riga del file, e chiediti chi la scriveva.

> [!question]- Indizio 4
> Un programma che ha smesso di fare una cosa può essere rotto, oppure qualcuno gli ha chiesto di non farla. Dove tiene le sue impostazioni generali, quelle che non stanno in un profilo? `man` ha una pagina con il nome del programma e `.conf`; il programma stesso ha un'opzione per stampare la configurazione che sta usando.

**Dopo.** Una domanda alla volta, a guasto risolto.

1. Sei in reperibilità. Alle 03:10 arriva l'allarme «sito interno giù», e il controllo gira sulla Rocky. Hai il telefono e un portatile. Quali sono i primi tre comandi, su quali macchine, e cosa escludi con ognuno? Se invece fosse fermo `dnsmasq` sul router, chi se ne accorgerebbe subito e chi dopo qualche minuto?
2. Il trasloco del sito è venerdì alle 18:00 e il TTL del record è un giorno. Quando lo abbassi, al più tardi? Cosa succede se lo abbassi alle 17:55?
3. Un collega ha «risolto» un nome che non andava con una riga in `/etc/hosts` su trenta portatili. Funziona. Cosa succede il giorno del trasloco, e perché chi controlla con `dig` non trova niente di strano?
4. Aggiungi un record nuovo a un dominio pubblico, e per un'ora il tuo portatile continua a rispondere `NXDOMAIN`. Avevi provato il nome un minuto prima di crearlo. Dov'è finita quella risposta, e chi ha deciso quanto dura? Cerca *negative caching* nella RFC 2308.
5. Il router è l'unico server DNS della filiale. Cosa smette di funzionare quando lo riavvii per un aggiornamento? In `resolv.conf` ci stanno più righe `nameserver`: cosa succederebbe se la seconda fosse `1.1.1.1`?

---

## Tornare allo stato di partenza

- Il guasto lo togli con la riparazione che hai trovato, e resta.
- Restano anche il sito sulla Rocky, i nomi in `nomi.conf` e le tre macchine che chiedono al router: sono il punto di partenza della lezione 07.
- Il nome `nuovo` e l'indirizzo `192.168.20.21` non devono esserci più: li hai tolti al passo 7.

> [!example]- Sul Mac
> ```sh
> make rete-spegni
> make rete-stato
> ```
>
> Devono risultare tutte `poweroff`.

**Per rifare la lezione da capo senza spegnere niente**, togli i nomi e rimetti i tre risolutori com'erano. Il sito può restare.

> [!example]- Sulla Debian
> ```sh
> sudo rm -f /etc/dnsmasq.d/nomi.conf
> sudo sed -i -e '/enp0s10/d' -e '/^port=0$/d' -e 's/^interface=enp0s9$/port=0\n&/' -e 's/dns-server,.*/dns-server,1.1.1.1/' /etc/dnsmasq.d/lan.conf
> sudo systemctl restart dnsmasq
> sudo sed -i '/^interface enp0s3$/,/^static domain_name_servers/d' /etc/dhcpcd.conf
> sudo ifdown enp0s3; sudo ifup enp0s3
> ```

> [!example]- Sulla Rocky
> ```sh
> sudo nmcli connection modify srv ipv4.dns ''
> sudo nmcli connection up srv
> echo 'nameserver 10.0.2.3' | sudo tee /etc/resolv.conf
> ```
>
> L'ultima riga rimette ciò che `/etc/resolv.conf` diceva al passo 2: al posto di `10.0.2.3` scrivi l'indirizzo IPv4 che adesso leggi nella riga `nameserver` della Debian. Qui a mano va bene, perché il profilo è di nuovo senza DNS e NetworkManager il file non lo tocca. La riga con l'autore, `# Generated by NetworkManager`, così manca: la rivedi al passo 5, dopo `nmcli connection up srv`.

> [!example]- Sulla Arch
> ```sh
> networkctl reconfigure enp0s9
> resolvectl flush-caches
> ```

Se qualcosa resta storto, torna all'inizio con l'istantanea: riporta le VM com'erano alla fine della lezione 05, senza sito e senza nomi.

> [!example]- Sul Mac, a VM spente
> ```sh
> NOME=inizio-06 make rete-ripristina
> ```

## Da verificare al primo giro

Ho collaudato la lezione da capo a fondo, con i comandi copiati dal testo, su tre VM con i sistemi veri: Debian 13.8 (`dnsmasq` 2.91, `dhcpcd` 10.1.0), Arch (systemd 263, `dig` 9.20.32), Rocky 9.8 (NetworkManager 1.54.3, `dig` 9.16.23). Le accendeva QEMU al posto di VirtualBox, con le stesse schede e gli stessi MAC. Il Mac era un Linux con un `VBoxManage` simulato, e al posto di `1.1.1.1` rispondeva un piccolo server DNS del banco. A ogni passo il router catturava la porta 53, per controllare chi avesse risposto. L'ho ripetuta tre volte, di cui due di seguito senza riavviare le VM, l'ultima con le domande verso `1.1.1.1` bloccate; ho provato il riavvio, lo script del guasto (rilanciato, interrotto, a VM spente, in pausa e in avvio), più riparazioni diverse, e il ritorno a `inizio-06`. Il kit gira anche con bash 3.2, la versione di macOS.

Con VirtualBox e macOS veri restano da vedere:

- **Il DNS che VirtualBox consegna** («Prima di cominciare», passi 2 e 5): sul banco era `10.0.2.3`. Con VirtualBox può essere quello del Mac, per esempio `192.168.1.1`. Lo mostra `cat /etc/resolv.conf` sulla Debian. Cambia l'indirizzo, non il ragionamento; al passo 2 lo stato di `dig` dev'essere comunque `NXDOMAIN`. Sulla Rocky la riga potrebbe non esserci più: allora `dig` dà codice 9, come dice la Verifica.
- **`1.1.1.1` dalla tua rete:** `dig +short +tries=1 +time=3 @1.1.1.1 example.com` sulla Debian deve stampare almeno un indirizzo. Se non lo fa, vale la sostituzione scritta in «Prima di cominciare».
- **`example.com`** (passo 8): gli indirizzi e il TTL sono quelli del giorno. Devono tornare lo stato, `aa` assente e il TTL che scende.
- **Chi scrive `/etc/resolv.conf`** (passo 5): dipende da come sono state installate la Debian e la Rocky. La prima riga del file deve dire `dhcpcd` sulla Debian e `NetworkManager` sulla Rocky. Con un altro nome, o con un collegamento al posto del file, il passo va fatto con il programma che trovi.
- **I tempi del passo 7:** i secondi di `000` dipendono da quanto passa fra il riquadro della Debian e quello della Rocky, e non superano i 120.
- **Il guasto:** `LEZIONE=06 make rete-guasto` deve finire con `guasto pronto`, e subito dopo il sintomo dev'essere quello scritto sopra.

## Fonti

- **RFC:**
  - RFC 1034: `HOSTS.TXT` e la nascita del DNS (2.1), i nomi canonici (3.6.2), i risolutori stub (5.3.1);
  - RFC 1035: il TTL di un record (3.2.1), CNAME e PTR (3.3), `in-addr.arpa` (3.5), i codici di risposta e il bit `AA` (4.1.1);
  - RFC 2308: la differenza fra «il nome non esiste» e «esiste, senza quel dato» (2), quanto dura una risposta negativa (5);
  - RFC 2606 e 6761: `.test`, `.example`, `example.com`; RFC 6762, cap. 3: `.local`; RFC 8375: `home.arpa`;
  - RFC 9499: la terminologia di oggi (risolutore stub e ricorsivo, server autorevole).
- **ICANN:** la risoluzione del Board del 29 luglio 2024, che riserva `.internal` all'uso privato.
- **Pagine di manuale:**
  - `nsswitch.conf(5)`, `hosts(5)`, `getent(1)`, `resolv.conf(5)`: ordine delle fonti, tre `nameserver` al massimo;
  - `dig(1)`; `resolvectl(1)`: `query`, `status`, `flush-caches`; `systemd-resolved.service(8)`: `127.0.0.53`, `/etc/hosts`; `nss-resolve(8)`;
  - `dnsmasq(8)`: `--host-record`, `--cname`, `--local-ttl`, `--local`, `--no-hosts`, `--no-resolv`, `--bogus-priv`, `--no-dhcp-interface`;
  - `dhcpcd.conf(5)`: `static`, `interface`; `nmcli(1)`: `device reapply`; `nm-settings-nmcli(5)`: `ipv4.dns`; `NetworkManager.conf(5)`;
  - `systemd.exec(5)`: `DynamicUser=`, `AmbientCapabilities=`.
- **Pacchetti:** lo script `20-resolv.conf` di `dhcpcd-base` in Debian 13, che scrive `/etc/resolv.conf`; il modulo `http.server` nella documentazione di Python.

## Diario

Domande numerate, risposte e correzioni dei passi. Per il guasto: sintomi, ipotesi, indizi usati e cosa me l'ha fatto capire.

## Sintesi

Da scrivere a lezione finita, con le tue parole.

---

← [[05-dhcp|Lezione 05 — DHCP]] · → [[07-porte-tcp-udp|Lezione 07 — Porte, TCP e UDP]] · ↑ [[networking/00-percorso|Il percorso]] · [[mappa-networking|Networking]]
