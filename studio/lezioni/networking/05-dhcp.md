---
tags:
  - lezione
  - networking
aliases:
  - Networking 05 — DHCP
---
# Networking 05 — DHCP

In filiale arriva un portatile nuovo, preparato clonando il disco di uno che funzionava già. Lo colleghi, prende un indirizzo da solo, e nello stesso momento un collega dall'altra parte dell'ufficio perde la rete. Finora gli indirizzi della `lan` li hai scritti a mano, una macchina alla volta. Qui li distribuisce il router, e per capire il portatile clonato devi prima vedere come una macchina senza indirizzo ne ottiene uno, per quanto tempo, e da cosa il server la riconosce. Riferimenti: [[networking/00-percorso|Il percorso]], [[04-il-nat|Networking 04]], [[dhcp|DHCP]], [[clonazione-vm-cloud-init|Clonazione VM e cloud-init]], `man dnsmasq`, `man systemd.network`, `man machine-id`. Le fonti, con le pagine, sono in fondo.

## La topologia

```text
                                   Mac 192.168.56.1
                                          │
 ──┬──────────────────┬───────────────────┴───┬──────────────── gestione 192.168.56.0/24
   │ enp0s8 .10       │ enp0s8 .40            │ enp0s8 .30
┌──┴─────────┐  ┌─────┴──────┐        ┌───────┴───────┐
│  net-arch  │  │ net-arch2  │        │  net-debian   │ enp0s10 .1
│   client   │  │  il clone  │        │ router e DHCP ├───────────[ srv ]─── net-rocky, spenta
└──┬─────────┘  └─────┬──────┘        └──┬─────────┬──┘     192.168.20.0/24
   │ enp0s9           │ enp0s9           │ enp0s9  │ enp0s3 10.0.2.15
   │ dal DHCP         │ dal DHCP         │ .1      │
   └──────────────────┴─────[ lan ]──────┘         └─── NAT di VirtualBox ─── internet: 1.1.1.1
                       192.168.10.0/24
```

| VM | In questa lezione | `enp0s3`, NAT | `enp0s8`, gestione | `enp0s9` | `enp0s10` |
|---|---|---|---|---|---|
| `net-arch` | client | cavo staccato | `192.168.56.10` | `lan`: scritto a mano fino al passo 1, poi dal DHCP | — |
| `net-debian` | router, e ora server DHCP della `lan` | `10.0.2.15/24` dal DHCP di VirtualBox | `192.168.56.30` | `lan`, `192.168.10.1/24` | `srv`, `192.168.20.1/24` |
| `net-arch2` | il portatile clonato, accesa dal passo 5 | cavo staccato | `192.168.56.40` | `lan`, dal DHCP | — |
| `net-rocky` | spenta: sul Mac ci stanno tre VM accese | cavo staccato | `192.168.56.20` | `srv`, `192.168.20.20/24` | — |

**Stato di partenza.** La fine della [[04-il-nat|lezione 04]]: la Arch ha `192.168.10.10` e il gateway `192.168.10.1` scritti in `10-lan.network`, il router inoltra e maschera anche dopo un riavvio. In più c'è `net-arch2`, preparata come al [[networking/00-percorso#Preparare le macchine|passo 5 della preparazione]] e mai usata.

## Prima di cominciare

> [!example]- Sul Mac, con le VM spente
> ```sh
> make rete-stato
> NOME=inizio-05 make rete-istantanea
> QUALI="net-debian net-arch" make rete-avvia
> ```
>
> `rete-stato` deve elencare quattro VM, tutte `poweroff`, e sotto `net-arch2` il cavo della scheda 1 dev'essere `off`. Se dice `net-arch2  non creata`, o il cavo è `on`, manca il passo 5 della preparazione: fallo adesso, poi torna qui. L'istantanea prende tutte e quattro. Se `inizio-05` c'è già da un giro precedente, `rete-istantanea` la rifiuta: salta la riga e torna a quella, a VM spente, con `NOME=inizio-05 make rete-ripristina`.

Poi apri tre terminali:

- il Mac;
- la Arch, con `ssh remoto@192.168.56.10`, e `su -` per i comandi da root;
- la Debian, con `ssh remoto@192.168.56.30`, dove i comandi da root passano da `sudo`.

Entri sempre dalla rete di gestione, che ha indirizzi fissi: quando la `lan` resta senza indirizzi, tu resti dentro.

> [!example]- Sulla Arch: il punto di partenza
> ```sh
> cat /etc/systemd/network/10-lan.network
> ping -c 2 1.1.1.1; echo "codice $?"
> ```
>
> Nel file ci sono `Address=192.168.10.10/24` e `Gateway=192.168.10.1`, e il ping risponde, codice 0. Se non risponde, la lezione 04 non è finita: torna alla sua ultima sezione.

## La mappa

| # | Passo | Stato |
|---|---|---|
| 1 | Il server che distribuisce | — |
| 2 | Quattro messaggi | — |
| 3 | Il rinnovo | — |
| 4 | Il server è spento | — |
| 5 | Il portatile clonato | — |
| 6 | Un'identità nuova | — |
| 7 | La prenotazione | — |
| G | Il guasto: il portatile non naviga | — |

---

## 1. Il server che distribuisce

**Situazione.** Il router è sempre acceso e sta già sulla `lan`: è il posto naturale per il servizio che distribuisce gli indirizzi. Lo installi e lo configuri, con una condizione: deve rispondere solo sulla `lan`. Sulla rete di gestione un server DHCP c'è già, quello del Mac, e due server sulla stessa rete danno risposte diverse alla stessa domanda.

> [!info] Il contesto
> **Lo scenario.** In un ufficio nessuno scrive indirizzi sui portatili: li dà un server, e li può cambiare da un punto solo.
> - **DHCP** (*Dynamic Host Configuration Protocol*, «protocollo di configurazione dinamica delle macchine», RFC 2131, 1997): una macchina appena accesa chiede, e un server le dà indirizzo, maschera, gateway e DNS. «Dinamica» perché l'indirizzo è in prestito, non assegnato per sempre. Discende da **BOOTP** (*Bootstrap Protocol*, 1985), fatto per macchine senza disco: per questo `tcpdump` scrive ancora `BOOTP/DHCP`.
> - **`dnsmasq`**: un solo programma piccolo che fa DNS e DHCP per una rete. Qui usi solo la parte DHCP; il DNS arriva nella lezione 06.
> - **Intervallo** (*range*, spesso *pool*): gli indirizzi che il server può dare a chi si presenta.
> - **Lease** («affitto»): la concessione di un indirizzo per una durata.
>
> **Perché conta.** Un server DHCP in più, acceso per sbaglio sulla rete sbagliata, basta a togliere la rete a un ufficio intero. In inglese ha un nome suo: *rogue DHCP server*, un server «abusivo».

**Perché `dnsmasq`.** Una filiale con una rete e un router ha bisogno di un file di dieci righe e di un log che si legge a occhio: `dnsmasq` è questo, e gira anche dentro molti router domestici e strumenti di virtualizzazione. In azienda troverai altro, con le stesse parole:

| Dove | Che server DHCP | Cosa cambia |
|---|---|---|
| Rete con Active Directory | il ruolo DHCP di Windows Server | si configura da finestra o PowerShell; l'intervallo si chiama *scope* |
| Reti Linux grandi | Kea, dell'ISC | configurazione in JSON, lease in un database, due server in coppia. Prende il posto di `dhcpd`, sempre dell'ISC, che trovi ancora su macchine più vecchie |
| Sedi piccole | il router o il firewall stesso | poche caselle in una pagina web |

Intervallo, opzioni, lease e prenotazioni ci sono in tutti e tre.

**Previsione.** L'intervallo che scriverai va da `.100` a `.199`. Perché lasciare fuori `.1` e gli altri indirizzi bassi? E se il servizio ascoltasse su tutte le schede del router, chi altro potrebbe ricevere un suo indirizzo?

> [!example]- Sulla Debian
> ```sh
> sudo apt update && sudo apt install -y dnsmasq
> sudo tee /etc/dnsmasq.d/lan.conf << 'FINE'
> # DHCP della filiale, solo sulla lan
> port=0
> interface=enp0s9
> bind-interfaces
> dhcp-range=192.168.10.100,192.168.10.199,2m
> dhcp-option=option:router,192.168.10.1
> dhcp-option=option:dns-server,1.1.1.1
> FINE
> sudo dnsmasq --test --conf-file=/etc/dnsmasq.d/lan.conf; echo "codice $?"
> sudo systemctl restart dnsmasq
> systemctl is-active dnsmasq; systemctl is-enabled dnsmasq
> sudo ss -lunp 'sport = :67 or sport = :68'
> ```
>
> Riga per riga:
>
> - `port=0`: niente DNS. Appena installato, `dnsmasq` fa anche quello, sulla porta 53;
> - `interface=enp0s9`: rispondi solo sulla `lan`;
> - `bind-interfaces` (*bind*, «legare»): prendi la porta solo su quella scheda. Senza, `dnsmasq` ascolterebbe su tutte e scarterebbe da sé ciò che arriva dalle altre;
> - `dhcp-range`: primo indirizzo, ultimo indirizzo, durata del lease. Due minuti sono pochissimi: servono a vedere rinnovo e scadenza senza aspettare ore. Al passo 7 la durata diventa quella vera;
> - `dhcp-option`: le altre cose da consegnare. Ogni opzione DHCP ha un numero, e `dnsmasq` accetta anche il nome: `option:router` è la 3, il gateway; `option:dns-server` è la 6.
>
> La maschera non c'è perché `dnsmasq` la prende dall'indirizzo di `enp0s9`.

> [!check]- Verifica
> Il controllo stampa `dnsmasq: syntax check OK.`, codice 0; il servizio è `active` ed `enabled`, quindi riparte anche dopo un riavvio. `ss` mostra due righe:
>
> ```text
> 0.0.0.0%enp0s9:67    users:(("dnsmasq",…))
> 10.0.2.15:68         users:(("dhcpcd",…))
> ```
>
> La prima è il tuo server: porta 67, e `%enp0s9` dice che il kernel gli consegna solo ciò che entra da quella scheda. La seconda non l'hai messa tu: `dhcpcd` è un **client**, sulla porta 68. Verso internet il router è lui stesso un cliente del DHCP, quello di VirtualBox. Server da una parte, client dall'altra: è la situazione di ogni router di casa.
>
> `.1` è il router, e gli indirizzi bassi restano alle macchine che ne vogliono uno fisso. Se l'intervallo li comprendesse, il server potrebbe dare a un portatile l'indirizzo che qualcuno ha scritto a mano su una stampante. Su tutte le schede, invece, il servizio risponderebbe anche a chi chiede su `gestione`, Mac compreso, e distribuirebbe lì gli indirizzi di un'altra rete.
>
> Attento al controllo: `sudo dnsmasq --test`, senza altro, dice `OK` anche se `lan.conf` è sbagliato. Guarda solo `/etc/dnsmasq.conf`, che su Debian contiene soltanto commenti; la cartella `/etc/dnsmasq.d` gliela passa il servizio quando parte. Per questo il file va nominato.

---

## 2. Quattro messaggi

**Situazione.** Togli alla Arch l'indirizzo scritto a mano e le dici di chiederlo. Ascolti dal router mentre lo fa.

> [!info] Il contesto
> **Lo scenario.** «Non prende l'indirizzo» è una segnalazione da primo giorno. La cattura dice subito a che punto si ferma: il client chiede? Il server offre? Il client accetta?
> - **Discover, Offer, Request, Ack** («scopri, offri, chiedi, conferma»): i quattro messaggi dello scambio, in sigla **DORA**.
> - **Porte 67 e 68**, UDP: la prima è del server, la seconda del client.
> - **Broadcast**: a tutti quelli sul cavo. L'indirizzo IP è `255.255.255.255`, il MAC `ff:ff:ff:ff:ff:ff`.
> - **`0.0.0.0`** come origine: «non ho ancora un indirizzo». Vale come origine solo per chi sta chiedendo un indirizzo.
>
> **Perché conta.** Un broadcast non passa i router. Il server deve stare sulla stessa rete dei client, oppure il router deve portargli le richieste: quel servizio si chiama *DHCP relay*, e nelle aziende con molte reti e un solo server è la norma.

**Previsione.** La Arch non ha un indirizzo e non sa chi sia il server: a chi manda il primo messaggio? Il server come risponde a una macchina senza indirizzo: a tutti o solo a lei? E quando la Arch accetta l'offerta, il server ormai lo conosce: gli scrive direttamente?

> [!example]- Sulla Debian
> ```sh
> sudo tcpdump -n -e -i enp0s9 -U -w /tmp/dora.pcap 'port 67 or port 68'
> ```
>
> `-w` scrive i pacchetti in un file invece di stamparli, così li rileggi con calma; `-U` li scrive appena arrivano. Lascialo acceso.

> [!example]- Sulla Arch
> ```sh
> printf '[Match]\nName=enp0s9\n\n[Network]\nDHCP=ipv4\n' > /etc/systemd/network/10-lan.network
> networkctl reload
> sleep 8; ip -4 addr show enp0s9
> ip route
> networkctl status enp0s9 --no-pager
> ping -c 2 1.1.1.1; echo "codice $?"
> ```
>
> Il file è lo stesso delle lezioni 01 e 03, riscritto da capo: `Address=` e `Gateway=` non ci sono più. Chi aggiunge `DHCP=ipv4` e lascia le righe vecchie si ritrova due indirizzi sulla scheda, quello scritto a mano e quello ricevuto.

> [!example]- Sulla Debian, fermato `tcpdump`
> ```sh
> sudo tcpdump -n -e -r /tmp/dora.pcap
> sudo tcpdump -n -v -r /tmp/dora.pcap
> cat /var/lib/misc/dnsmasq.leases
> sudo journalctl -u dnsmasq -n 4 --no-pager -o cat
> ```
>
> `-r` rilegge il file. Il primo comando dà una riga per messaggio, con i MAC; il secondo apre i messaggi, opzione per opzione.

> [!check]- Verifica
> La Arch ha un indirizzo dell'intervallo, `192.168.10.1xx/24`, con la parola `dynamic` e un `valid_lft` sotto i 120 secondi. Nel collaudo era `192.168.10.130`. Il ping esce, codice 0.
>
> La prima rilettura dà quattro righe, accorciate qui:
>
> | Messaggio | MAC | IP e porte |
> |---|---|---|
> | Discover | Arch → `ff:ff:ff:ff:ff:ff` | `0.0.0.0.68 > 255.255.255.255.67` |
> | Offer | router → Arch | `192.168.10.1.67 > 192.168.10.130.68` |
> | Request | Arch → `ff:ff:ff:ff:ff:ff` | `0.0.0.0.68 > 255.255.255.255.67` |
> | Ack | router → Arch | `192.168.10.1.67 > 192.168.10.130.68` |
>
> `tcpdump` li chiama tutti `Request` o `Reply`, con le due parole di BOOTP: il nome vero è nella seconda rilettura, alla riga `DHCP-Message (53)`.
>
> - **Discover, a tutti.** La Arch non ha un indirizzo e non sa chi sia il server: non ha alternative.
> - **Offer, solo alla Arch.** Il server non può chiedere con ARP «chi ha `.130`?», perché nessuno ce l'ha ancora: prende il MAC dal messaggio ricevuto e scrive la trama direttamente a lui. Può farlo perché la Arch ha detto di accettarlo (`Flags [none]`). Un client che non ci riesce accende il flag *broadcast*, e allora anche Offer e Ack vanno a tutti: su altre reti li vedrai così.
> - **Request, di nuovo a tutti.** Il server ormai è noto, ed è scritto dentro il messaggio (`Server-ID`). Va a tutti perché, se avessero risposto in due, anche l'altro deve sapere che la sua offerta non è stata presa.
> - **Ack, solo alla Arch.** Da qui l'indirizzo è suo.
>
> Dentro l'Ack ci sono le righe che hai scritto tu: `Lease-Time (51)` 120, `Default-Gateway (3)`, `Domain-Name-Server (6)`. La maschera (`Subnet-Mask (1)`) l'ha messa `dnsmasq`. `RN (58)` e `RB (59)` tornano al passo 3, il `Client-ID (61)` che manda la Arch al passo 5.
>
> Fra Discover e Offer passano circa tre secondi: prima di offrire un indirizzo nuovo il server prova a contattarlo, e aspetta che non risponda nessuno.
>
> In `ip route`, `proto dhcp` dice chi ha scritto la rotta: nella lezione 04 la stessa riga aveva `proto static`. La rotta per `1.1.1.1` l'aggiunge `systemd-networkd` da sé, perché il DNS ricevuto resti raggiungibile dalla scheda che l'ha portato.
>
> Il file dei lease ha una riga: scadenza (in secondi dal 1970), MAC, indirizzo, nome host, client identifier. Il log del servizio racconta gli stessi quattro messaggi, con i loro nomi.

**Chi risponde su ogni rete.** `nmap` ha uno script che manda un Discover e stampa le offerte che arrivano, senza accettarne nessuna: è il modo di chiedere a una rete quanti server DHCP ha. Provalo sulla `lan` e sulla gestione, dove il router ha una scheda ma non deve rispondere.

> [!example]- Sulla Debian, all'ascolto su `gestione`
> ```sh
> sudo tcpdump -n -e -i enp0s8 'port 67 or port 68'
> ```

> [!example]- Sulla Arch: chi c'è?
> ```sh
> nmap --script broadcast-dhcp-discover -e enp0s9
> nmap --script broadcast-dhcp-discover -e enp0s8
> ```

> [!check]- Verifica
> Su `enp0s9` c'è una risposta, `Response 1 of 1`: `Server Identifier: 192.168.10.1` è il tuo router, e sotto ci sono il gateway, il DNS e la durata che hai scritto. Il file dei lease non cambia: un Discover senza Request non prende niente.
>
> Su `enp0s8` la risposta è di nuovo una sola, ma non è tua: `Server Identifier: 192.168.56.1` è il Mac. In `tcpdump`, sul router, la richiesta arriva: una riga da `0.0.0.0.68`, con il MAC inventato `de:ad:c0:de:ca:fe` che `nmap` mette dentro il messaggio. Poco dopo c'è la risposta di `192.168.56.1.67`, e nessuna di `192.168.56.30`: il router ha visto la domanda e non ha risposto. La risposta del Mac va a `255.255.255.255`, a differenza di quelle di prima: `nmap` accende il flag *broadcast*, ed ecco il caso in cui anche l'Offer va a tutti.
>
> Tieni a mente il comando: su una rete vera, due risposte con due `Server Identifier` diversi sono un server DHCP di troppo, trovato in dieci secondi.

---

## 3. Il rinnovo

**Situazione.** L'indirizzo è in prestito per due minuti, e ne passano di più senza che la Arch lo perda. Guardi chi se ne occupa.

> [!info] Il contesto
> **Lo scenario.** In un ufficio con lease da otto ore questi messaggi passano tutto il giorno, e nessuno li nota.
> - **T1** e **T2**: due orari dentro il lease, contati da quando comincia. Il server li manda insieme all'indirizzo; di norma T1 è a metà e T2 ai sette ottavi.
> - **Rinnovo** (*renewing*), a T1: il client chiede di restare a chi gli ha dato il lease.
> - **Riaggancio** (*rebinding*), a T2: chi gli ha dato il lease non risponde, e il client chiede a chiunque.
>
> **Perché conta.** Una modifica al server DHCP non arriva subito ai client: arriva al loro rinnovo. Con un lease da un giorno, fino a mezza giornata dopo.

**Previsione.** Fra quanto vedrai passare qualcosa? Quanti messaggi: di nuovo quattro? E stavolta la Arch un indirizzo ce l'ha, e il server lo conosce: broadcast o **unicast** (*uni-*, «uno»: a un destinatario solo)?

> [!example]- Sulla Debian
> ```sh
> sudo tcpdump -n -e -i enp0s9 'port 67 or port 68 or icmp'
> ```
>
> Lascialo acceso per due minuti, e anche per il passo 4: lì serve `icmp`.

> [!example]- Sulla Arch, ogni tanto
> ```sh
> ip -4 addr show enp0s9
> ```
>
> `valid_lft` (*valid lifetime*, «durata di validità») sono i secondi che restano all'indirizzo.

> [!check]- Verifica
> Ogni 50-60 secondi passano due righe, non quattro:
>
> ```text
> 08:00:27:00:0a:03 > 08:00:27:00:1e:03, … 192.168.10.130.68 > 192.168.10.1.67: BOOTP/DHCP, Request …
> 08:00:27:00:1e:03 > 08:00:27:00:0a:03, … 192.168.10.1.67 > 192.168.10.130.68: BOOTP/DHCP, Reply …
> ```
>
> Un Request e un Ack, tutti e due unicast: la Arch ha un indirizzo con cui parlare e sa a chi. Non c'è niente da scoprire né da offrire. È T1, metà dei 120 secondi (`RN (58)`, 60). A ogni rinnovo `dnsmasq` ne toglie qualche secondo a caso, e il client ne aggiunge o toglie al massimo un altro: così cento macchine accese insieme non rinnovano tutte nello stesso istante. Con `-v` si vede: nell'Ack di un rinnovo `RN (58)` è per esempio 55, non 60.
>
> `valid_lft` sulla Arch scende verso 60 e torna a 120: finché il server risponde, non arriva mai vicino a zero. L'indirizzo resta lo stesso, e i programmi aperti non si accorgono di niente. Questo smentisce un'idea comune: DHCP non vuol dire un indirizzo diverso ogni volta.

---

## 4. Il server è spento

**Situazione.** Il server DHCP si ferma, il router no. Guardi quando se ne accorge la Arch, e che aspetto ha una macchina rimasta senza lease.

> [!info] Il contesto
> **Lo scenario.** Il server DHCP si rompe alle due di notte. Le segnalazioni arrivano la mattina, una per volta, e non dai computer rimasti accesi con un lease lungo.
> - **Scadenza** (*expiration*): finito il lease il client deve smettere di usare l'indirizzo, che il server può dare a un altro.
> - **Link-local** («locale al collegamento», RFC 3927): gli indirizzi `169.254.0.0/16`, che una macchina si dà da sola quando nessuno risponde. Lo fanno macOS e Windows, dove la funzione si chiama **APIPA** (*Automatic Private IP Addressing*). `systemd-networkd`, configurato così, non lo fa: la scheda resta senza IPv4.
>
> **Perché conta.** Un portatile con un indirizzo `169.254.…` ti sta dicendo una cosa precisa: il cavo c'è, ho chiesto un indirizzo e non mi ha risposto nessuno.

**Previsione.** Fermi il servizio adesso. La Arch naviga ancora? Per quanto, al massimo? A T1 a chi scriverà, e cosa le risponderà una macchina accesa su cui nessuno ascolta più la porta 67? E a T2?

> [!example]- Sulla Debian, in un secondo terminale
> ```sh
> sudo systemctl stop dnsmasq
> ```
>
> `tcpdump` resta acceso nel primo.

> [!example]- Sulla Arch
> ```sh
> ping -c 1 1.1.1.1; echo "codice $?"
> ip -4 -t monitor address dev enp0s9
> ```
>
> `ip monitor` stampa ogni cambiamento appena avviene; `-t` ci mette l'ora. Quando compare la riga `Deleted` fermalo con Ctrl+C, e guarda com'è rimasta la macchina:
>
> ```sh
> ip -br addr show enp0s9
> ip route
> networkctl list --no-pager
> journalctl -u systemd-networkd -n 3 --no-pager
> ping -c 1 192.168.10.1; echo "codice $?"
> ```

> [!example]- Sulla Debian: il server torna
> ```sh
> sudo systemctl start dnsmasq
> ```
>
> Poi, sulla Arch, aspetta un minuto e riguarda `ip -4 addr show enp0s9`.

> [!check]- Verifica
> Subito dopo lo `stop` il ping risponde, codice 0. L'indirizzo è ancora valido, e il router inoltra e maschera senza bisogno di `dnsmasq`: sono due servizi diversi, sulla stessa macchina.
>
> In `tcpdump`, contando dall'ultimo rinnovo riuscito:
>
> | Quando | Cosa si vede |
> |---|---|
> | T1, verso 60 s | Request unicast al router; risponde il kernel, con `ICMP 192.168.10.1 udp port 67 unreachable`: la macchina c'è, su quella porta non ascolta nessuno |
> | T2, verso 100 s | Request a tutti: qualcuno mi rinnova? `systemd-networkd` lo manda da `0.0.0.0`, anche se l'indirizzo è ancora suo e in uso |
> | 120 s | la riga `Deleted` sulla Arch: l'indirizzo sparisce |
> | dopo | un Discover, poi altri, aspettando ogni volta circa il doppio: 5 secondi, 8, 16, 32, 64 |
>
> Quindi la Arch naviga ancora fino a due minuti, secondo quanto era vecchio il lease quando hai fermato il server. Con un lease di 12 ore, fino a 12 ore.
>
> Una macchina senza lease ha questo aspetto:
>
> - `ip -br addr`: la scheda è `UP`, e ha solo l'indirizzo IPv6 `fe80::…`, che si dà da sola;
> - `ip route`: resta la rete di gestione. Rete `192.168.10.0/24` e `default` sono andate via con l'indirizzo;
> - `networkctl list`: `enp0s9` è `degraded`, «degradata». `systemd-networkd` chiama così una scheda che funziona ma ha solo indirizzi link-local;
> - il log: `enp0s9: DHCP lease lost`. L'altra riga, `Could not set hostname: Access denied`, è innocua: `systemd-networkd` prova a usare il nome host ricevuto dal server e non ne ha il permesso;
> - il ping: `connect: Network is unreachable`, codice 2. Non è `Destination Host Unreachable`, che nella lezione 01 voleva dire «ho cercato con ARP e nessuno ha risposto»: qui il kernel non ha neanche una rotta, e non manda niente.
>
> Riacceso il server, la Arch riprende entro un minuto circa, al Discover successivo. Di norma riceve lo stesso indirizzo di prima, anche se il lease era scaduto: `dnsmasq` non prende il primo libero, lo ricava dal client con un calcolo, apposta perché ognuno ritrovi il suo.

---

## 5. Il portatile clonato

**Situazione.** Arriva il portatile nuovo. Il tecnico ha clonato il disco di uno che andava bene, gli ha cambiato il nome e l'ha collegato alla `lan`. È `net-arch2`: due computer diversi, due MAC diversi, lo stesso disco di partenza.

> [!info] Il contesto
> **Lo scenario.** Preparare un disco e copiarlo su cento macchine è normale, e lo fanno anche il cloud e i laboratori. Il disco preparato si chiama **immagine** (*golden image*, «immagine d'oro»). Va svuotato di ciò che deve essere unico: se nessuno l'ha fatto, i cento computer sono lo stesso computer.
> - **Client identifier** («identificatore del client», opzione 61, RFC 2132): il dato con cui un client si presenta al server. Se c'è, il server riconosce il client da lì, non dal MAC.
> - **DUID** (*DHCP Unique Identifier*): l'identificativo della macchina dentro il client identifier. Lo prepara il programma client, non il kernel e non la scheda.
> - **`/etc/machine-id`**: 32 cifre esadecimali, scritte una volta sola sul disco all'installazione, che identificano quel sistema.
>
> **Perché conta.** I due computer funzionano, da soli. Il guasto c'è solo quando sono accesi insieme, e chi lo segnala è quello che c'era prima.

**Previsione.** Quale indirizzo riceverà `net-arch2`? Nel file dei lease quante righe ci saranno? E la Arch, che stava lavorando, se ne accorgerà?

> [!example]- Sulla Arch: un ping che resta acceso
> ```sh
> ip -4 addr show enp0s9
> ping -D -i 2 192.168.10.1
> ```
>
> `-D` stampa l'ora di ogni risposta (in secondi dal 1970), `-i 2` ne manda uno ogni due secondi.

> [!example]- Sul Mac
> ```sh
> QUALI=net-arch2 make rete-avvia
> ssh remoto@192.168.56.40
> ```
>
> È la terza VM accesa. SSH chiede conferma, e nel messaggio c'è una frase in più rispetto a una macchina mai vista: leggila.

> [!example]- Sulla `net-arch2`
> ```sh
> ip -br link show enp0s9
> ip -4 addr show enp0s9
> ping -c 5 192.168.10.1
> cat /etc/machine-id
> ```
>
> Non hai configurato niente: `20-wired.network`, che la VM di partenza ha dall'installazione, chiede in DHCP su ogni scheda `en*` senza un file suo.

> [!example]- Sulla Debian
> ```sh
> cat /var/lib/misc/dnsmasq.leases
> ip neigh show dev enp0s9
> sudo journalctl -u dnsmasq -n 6 --no-pager -o cat
> ```

> [!example]- Sulla Arch, senza fermare il ping, in un secondo terminale
> ```sh
> cat /etc/machine-id
> ip -br link show enp0s9
> ip -4 addr show enp0s9
> ```

> [!check]- Verifica
> `net-arch2` ha lo stesso indirizzo della Arch: nel collaudo `192.168.10.130` tutte e due, con due MAC diversi (`…:28:03` e `…:0a:03`). Nel file dei lease la riga è una sola, con il MAC e il nome di chi ha rinnovato per ultimo. Il log lo dice in chiaro: due `DHCPACK` per `192.168.10.130`, a due MAC diversi.
>
> Per il server non c'è nessun errore. I due client identifier sono identici, cifra per cifra, come i due `/etc/machine-id`: è lo stesso cliente, che si è ripresentato con un'altra scheda, e gli ridà il suo indirizzo. Un MAC diverso non basta, perché quando il client identifier c'è il server guarda quello.
>
> Nel ping della Arch mancano dei numeri: `icmp_seq` salta, da quando `net-arch2` ha cominciato a parlare. Quante risposte si perdono dipende da chi parla di più: nel collaudo 22 su 69 in un giro, 10 su 74 in un altro, tutte dopo il suo arrivo. `ip neigh` sul router spiega perché: per `192.168.10.130` c'è posto per un MAC solo. Ci sta quello di chi ha mandato l'ultimo messaggio ARP, e le risposte vanno tutte a lui. Poi parla l'altra macchina e il posto cambia padrone. Le due si tolgono la rete a vicenda, a tratti: «va e viene» è il sintomo tipico di un indirizzo doppio. Le altre righe, per esempio una `FAILED` per l'indirizzo offerto a `nmap`, sono resti dei passi prima.
>
> Il messaggio di SSH, alla prima connessione, l'aveva già detto: `This host key is known by the following other names/addresses`, e sotto `192.168.56.10`. Anche la chiave con cui il server SSH si identifica è la stessa. È la frase che avevi incontrato nella preparazione.

---

## 6. Un'identità nuova

**Situazione.** Il portatile clonato deve diventare una macchina a sé. Il nome l'hai già cambiato e il MAC è già diverso. Resta ciò che identifica il sistema ed è rimasto sul disco.

> [!info] Il contesto
> **Lo scenario.** È la lista da spuntare prima di mettere in rete un clone. Chi prepara un'immagine lo fa una volta sola, al contrario: toglie gli identificativi prima di copiare, e ogni macchina se li crea al primo avvio.
> - **`machine-id`** («identificativo della macchina»): `man machine-id` lo definisce unico per ogni sistema installato. Lo usano systemd, il registro di sistema, D-Bus, e qui `systemd-networkd`, che ne ricava il DUID.
> - **Chiavi dell'host** (*host key*): le chiavi con cui `sshd` dimostra di essere quella macchina. Con le stesse chiavi, chi possiede un clone può farsi passare per l'altro.
> - **D-Bus** (*Desktop Bus*): il canale con cui i programmi di una macchina si parlano. Ha avuto un suo identificativo prima di systemd: su Arch oggi è un collegamento a `/etc/machine-id`.
>
> **Perché conta.** Cambiare solo il nome è l'errore classico: il nome lo legge chi guarda, il DHCP no.

**Previsione.** Cambi il `machine-id` di `net-arch2` e la riavvii. Che indirizzo avrà dopo? Quante righe nel file dei lease? E mentre `net-arch2` si spegne, alla Arch succede qualcosa?

> [!example]- Sulla `net-arch2`, come root
> ```sh
> ls -l /etc/machine-id /var/lib/dbus/machine-id
> rm /etc/machine-id
> systemd-machine-id-setup
> cat /etc/machine-id
> rm /etc/ssh/ssh_host_*
> ssh-keygen -A
> ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
> reboot
> ```
>
> `systemd-machine-id-setup` scrive un identificativo nuovo solo se il file manca o è vuoto: per questo prima lo togli. `ssh-keygen -A` crea le chiavi dell'host che mancano, una per tipo. `-lf` stampa l'impronta (*fingerprint*) della chiave pubblica: annotala, fra poco serve.

> [!example]- Sul Mac, dopo il riavvio
> ```sh
> ssh remoto@192.168.56.40
> ```
>
> SSH si rifiuta di entrare, ed è giusto. Confronta l'impronta del messaggio con quella che hai annotato. Se è la stessa, togli la chiave vecchia e rientra:
>
> ```sh
> ssh-keygen -R 192.168.56.40
> ssh remoto@192.168.56.40
> ```

> [!example]- Sulla `net-arch2`
> ```sh
> ip -4 addr show enp0s9
> ping -c 5 192.168.10.1
> ```

> [!example]- Sulla Debian
> ```sh
> cat /var/lib/misc/dnsmasq.leases
> ip neigh show dev enp0s9
> sudo journalctl -u dnsmasq --no-pager | grep -E 'RELEASE|NAK'
> ```

> [!check]- Verifica
> Su Arch il file di D-Bus è un collegamento a `/etc/machine-id`: cambiato uno, cambia l'altro. `systemd-machine-id-setup` dice da dove ha preso il valore nuovo, per esempio `Initializing machine ID from random generator.`
>
> SSH dal Mac si ferma con un riquadro di `@` e `REMOTE HOST IDENTIFICATION HAS CHANGED!`: la chiave non è quella che il Mac ricordava per `192.168.56.40`. Di solito è un server reinstallato, ma l'avviso è lo stesso che avresti se qualcuno si fosse messo in mezzo. Per questo si confronta l'impronta prima di togliere la chiave vecchia, invece di cancellarla per abitudine. Al nuovo collegamento il messaggio dice `This key is not known by any other names`: è una macchina a sé.
>
> `net-arch2` ha un indirizzo suo (nel collaudo `192.168.10.100`), e tutti i ping rispondono. Nel file dei lease le righe sono due, con due client identifier che cominciano uguali e finiscono diversi: la parte che cambia è il DUID, ricavato dal `machine-id`. In `ip neigh`, due indirizzi e due MAC.
>
> Nel log ci sono due messaggi che non avevi ancora incontrato:
>
> - **`DHCPRELEASE`** («rilascio»), da `net-arch2`: spegnendosi, ha restituito l'indirizzo. Ma quel lease era anche della Arch, e il server l'ha cancellato;
> - **`DHCPNAK`** (*negative acknowledgment*, «conferma negativa»), alla Arch, con `lease not found`: al rinnovo successivo ha chiesto di tenere un indirizzo che per il server non era più di nessuno. L'ha perso, ha ricominciato dal Discover e nel giro di pochi secondi ne ha ripreso uno.
>
> È l'ultimo scherzo dell'identità condivisa: il clone si spegne, e la rete la perde l'altro.
>
> Il `Client-ID` che hai letto al passo 2 è fatto così: `ff`, il tipo; quattro byte per la scheda (**IAID**, *Identity Association Identifier*); poi il DUID. Come lo costruiscono gli altri client, e cosa cambia in un clone, è in [[dhcp|DHCP]].

---

## 7. La prenotazione

**Situazione.** Sulla `net-arch` tutti si collegano sempre allo stesso indirizzo, `192.168.10.10`: fino a stamattina era scritto a mano. Lo riavrà, ma questa volta glielo dà il server. Poi porti i lease a una durata da ufficio e controlli che tutto torni dopo un riavvio.

> [!info] Il contesto
> **Lo scenario.** Stampanti, telecamere, server piccoli: macchine che devono avere sempre lo stesso indirizzo. Scriverlo sulla macchina funziona, finché qualcuno la reinstalla o la rete cambia.
> - **Prenotazione** (*reservation*): il server tiene un indirizzo per un client preciso. In `dnsmasq` è una riga `dhcp-host`.
> - **Indirizzo statico**: scritto nella configurazione della macchina. Il DHCP non c'entra. Non sono sinonimi: con la prenotazione la macchina continua a chiedere, e la risposta sta sul server.
>
> **Perché conta.** Chi riceve cosa si decide in un punto solo, e si legge in un file.

**Previsione.** La prenotazione va legata a qualcosa che identifica la Arch: il nome host, il client identifier o il MAC? Quale dei tre resta uguale se domani la reinstalli? E l'indirizzo `.10`, che sta fuori dall'intervallo `.100`-`.199`: può funzionare?

> [!example]- Sulla `net-arch2`: per questa lezione ha finito
> ```sh
> poweroff
> ```
>
> Da root, con `su -`.

> [!example]- Sulla Debian
> ```sh
> sudo tee /etc/dnsmasq.d/lan.conf << 'FINE'
> # DHCP della filiale, solo sulla lan
> port=0
> interface=enp0s9
> bind-interfaces
> dhcp-range=192.168.10.100,192.168.10.199,12h
> dhcp-option=option:router,192.168.10.1
> dhcp-option=option:dns-server,1.1.1.1
> # net-arch, dal MAC di enp0s9
> dhcp-host=08:00:27:00:0a:03,192.168.10.10
> FINE
> sudo dnsmasq --test --conf-file=/etc/dnsmasq.d/lan.conf; echo "codice $?"
> sudo systemctl restart dnsmasq
> ```
>
> Il MAC è quello che `ip -br link show enp0s9` ha stampato sulla Arch al passo 5: controllalo.

> [!example]- Sulla Arch
> ```sh
> networkctl reconfigure enp0s9
> sleep 8; ip -4 addr show enp0s9
> ping -c 2 1.1.1.1; echo "codice $?"
> ```
>
> `reconfigure` fa ripartire la scheda da capo, con una richiesta nuova. Senza, la Arch arriverebbe a `.10` da sola al rinnovo successivo, entro un minuto: il server le rifiuterebbe l'indirizzo che ha, con un `DHCPNAK` e il motivo `static lease available`, e lei ricomincerebbe dal Discover. Con un lease di 12 ore il rinnovo può essere sei ore dopo.

> [!check]- Verifica
> La Arch ha `192.168.10.10/24`, `dynamic`, con `valid_lft` poco sotto 43200: dodici ore in secondi. Il ping esce, codice 0. Se sulla Debian riguardi `/var/lib/misc/dnsmasq.leases`, la riga è una sola, quella di `192.168.10.10`: `net-arch2`, spegnendosi, ha restituito il suo indirizzo.
>
> La prenotazione è legata al MAC, che sta sulla scheda e non sul disco: reinstalla la macchina e resta. Il client identifier, invece, cambierebbe, come hai visto al passo 6. Il nome host lo dichiara il client, e chiunque può dichiarare `net-arch`. `dnsmasq` accetta tutti e tre in `dhcp-host`, ma il MAC è quello che regge meglio. Il suo limite è l'altro caso: cambi la scheda, e la prenotazione va riscritta.
>
> `.10` sta fuori dall'intervallo, e va bene così: `man dnsmasq` chiede solo che stia nella stessa rete. Anzi, è comodo: chi legge `lan.conf` sa che da `.100` in su gli indirizzi sono di passaggio, e sotto sono di qualcuno.
>

**Il riavvio.** Manca la prova che conta: le macchine si spengono, si riaccendono, e tutto torna senza che tu scriva niente.

> [!example]- Sul Mac
> ```sh
> make rete-spegni
> make rete-stato
> QUALI="net-debian net-arch" make rete-avvia
> ```
>
> Fra il primo e il terzo comando aspetta che `rete-stato` le dia tutte `poweroff`: `rete-spegni` chiede lo spegnimento e torna subito.

> [!example]- Sulla Debian
> ```sh
> systemctl is-active dnsmasq
> sudo ss -lunp 'sport = :67'
> cat /var/lib/misc/dnsmasq.leases
> ```

> [!example]- Sulla Arch
> ```sh
> ip -4 addr show enp0s9
> ip route show default
> curl -sS -m 5 -o /dev/null -w '%{http_code}\n' http://1.1.1.1; echo "codice $?"
> ```

> [!check]- Verifica
> `dnsmasq` è `active` senza che tu l'abbia avviato, in ascolto su `0.0.0.0%enp0s9:67`. La Arch ha di nuovo `192.168.10.10`, `default via 192.168.10.1 dev enp0s9 proto dhcp`, e `curl` stampa `301`, codice 0. Il giro è completo: il router dà l'indirizzo (05), inoltra (03) e maschera (04).
>
> Se la Arch parte prima che il router sia pronto, ci mette di più: chiede, non le risponde nessuno, e riprova aspettando ogni volta di più, come al passo 4. Prima di cercare un guasto, aspetta un minuto e riguarda.

---

## Il guasto: il portatile non naviga

**Situazione.** Lunedì mattina il portatile della filiale si accende, prende il suo indirizzo di sempre e non naviga. Il router esce su internet. Venerdì c'è stata una manutenzione, e il biglietto lasciato dal collega dice: «tutto a posto, provato». Fra un'ora arrivano due colleghi con i loro portatili.

> [!info] Il contesto
> **Lo scenario.** «Ho l'indirizzo, quindi la rete c'è» è il ragionamento che allunga questa segnalazione. L'indirizzo è una sola delle cose che servono per uscire.
> - **Provato** (*tested*): su cosa, e quando? Una modifica può essere sbagliata e non vedersi per ore, finché le macchine continuano con quello che avevano.
> - **Raggio d'azione** (*blast radius*, «raggio dell'esplosione»): quante macchine tocca un errore. Su un portatile, una; su una macchina da cui le altre dipendono, tutte.
>
> **Perché conta.** Prima di riparare la macchina che si lamenta, chiediti se è la sola malata.

> [!example]- Sul Mac: prepara il guasto
> ```sh
> LEZIONE=05 make rete-guasto
> ```
>
> Servono accese la Debian e la Arch, come alla fine del passo 7. Il kit entra in una VM dalla rete di gestione, e `sudo` ti chiede la password di `remoto`. Poi accende il portatile: gli stacca e riattacca il cavo della `lan`. Ci mette fino a un minuto. Non aprire `lab/networking/guasti/05.sh`: è la soluzione.

**Il sintomo.**

> [!example]- Sulla Arch
> ```sh
> ip -4 -br addr show enp0s9
> ping -c 2 192.168.10.1; echo "codice $?"
> curl -sS -m 5 -o /dev/null -w '%{http_code}\n' http://1.1.1.1; echo "codice $?"
> ```

> [!example]- Sulla Debian
> ```sh
> ping -c 2 1.1.1.1; echo "codice $?"
> ```

La Arch ha `192.168.10.10/24`, e il ping verso il router risponde, codice 0. Il `curl` si ferma dopo circa tre secondi: `curl: (7) Failed to connect to 1.1.1.1:80 after 3067 ms: Could not connect to server`, poi `000`, codice 7. Dalla Debian `1.1.1.1` risponde, codice 0.

**Compito.** Trova perché il portatile non naviga e riparalo. La riparazione deve restare dopo un riavvio delle due VM, e valere anche per i portatili che arrivano fra un'ora: su quelli non metterai le mani. Valgono «Indizi» e «Comandi e soluzioni» della Modalità problema: niente soluzione, un indizio alla volta.

**Verifica.** Sulla Arch il `curl` del sintomo stampa `301`, codice 0. Poi `make rete-spegni`, `QUALI="net-debian net-arch" make rete-avvia`, e il `curl` stampa ancora `301`. La Arch ha sempre `192.168.10.10`. Resta la prova per i portatili che arrivano fra un'ora: `QUALI=net-arch2 make rete-avvia`, e anche sulla `net-arch2`, senza cambiarci niente, il `curl` stampa `301`. Poi spegnila.

> [!question]- Indizio 1
> Il ping al router risponde, `1.1.1.1` no. Il pacchetto per `1.1.1.1` arriva almeno al router? Ascolta sulla Debian, su `enp0s9`, senza filtri, mentre la Arch rifà il `curl`. Cosa sta cercando la Arch?

> [!question]- Indizio 2
> Chiedi alla Arch per dove manderebbe quel pacchetto (lezione 02), e leggi tutta la riga. In fondo alle righe di `ip route` c'è una parola che dice chi le ha scritte. Tu, sulla Arch, l'hai mai scritta quella rotta?

> [!question]- Indizio 3
> Al passo 2 hai aperto un messaggio opzione per opzione. Rifallo con quello che la Arch riceve oggi, e confronta ogni riga con lo schema in testa alla lezione. Per far chiedere di nuovo la Arch conosci già un comando.

> [!question]- Indizio 4
> Hai corretto, ma la Arch non naviga ancora? Rileggi «Perché conta» del passo 3: quando arriva a un client una modifica fatta sul server?

**Dopo.** Una domanda alla volta, a guasto risolto.

1. Sei in reperibilità. Alle 02:40 arriva l'allarme: il servizio DHCP della sede è fermo, i lease durano 12 ore, nessuno sta chiamando. Quanto tempo hai prima che qualcuno perda la rete, nel caso peggiore? Chi se ne accorge per primo: un portatile che si accende alle 8 o un computer rimasto acceso tutta la notte? Cosa controlli, in che ordine, prima di riavviare qualcosa?
2. Venerdì sera, finita la manutenzione, il collega ha provato a navigare dal portatile e funzionava: il biglietto non mente. Come è possibile? Cosa avrebbe dovuto fare per provare davvero la sua modifica?
3. Domani reinstalli `net-arch` da zero, sulla stessa VM. Che cosa cambia di ciò che manda al server, e cosa no? Quale indirizzo riceve con la prenotazione, e quale avrebbe ricevuto senza?
4. Devi preparare un disco da clonare su cinquanta portatili. Cosa togli prima di spegnerlo, invece di correggere i cinquanta dopo? Leggi in `man machine-id` la parte sulle immagini, e sulla Arch `systemctl cat sshdgenkeys`.
5. In sala riunioni qualcuno collega alla `lan` un router di casa, con il suo server DHCP acceso. Quali macchine se ne accorgono, e quando? Con quale comando del passo 2 lo troveresti, e quale riga della risposta ti dice chi è?

---

## Tornare allo stato di partenza

- Il guasto lo togli con la riparazione che hai trovato, e resta.
- Rimangono anche il server DHCP sul router, la prenotazione e la `net-arch` che chiede il suo indirizzo: sono il punto di partenza della lezione 06.
- `net-arch2` ha la sua identità nuova e resta spenta.

> [!example]- Sul Mac
> ```sh
> make rete-spegni
> make rete-stato
> ```
>
> Devono risultare tutte e quattro `poweroff`. Dalla lezione 06 torna accesa la Rocky, al posto di `net-arch2`: `make rete-avvia`, senza `QUALI`, accende le tre di sempre.

Se qualcosa resta storto, torna all'inizio della lezione. L'istantanea riporta tutte e quattro le VM com'erano alla fine della lezione 04, con l'indirizzo della Arch scritto a mano e il clone ancora da sistemare.

> [!example]- Sul Mac, a VM spente
> ```sh
> NOME=inizio-05 make rete-ripristina
> ```

## Da verificare al primo giro

Ho collaudato la lezione da capo a fondo, con i comandi copiati dal testo, su quattro VM con i sistemi veri: Debian 13.8 (`dnsmasq` 2.91, `dhcpcd` 10.1.0, systemd 257.13), Arch (systemd 263 sulla `net-arch` aggiornata nella preparazione, 262.2 sul clone; `nmap` 7.993), Rocky 9.8. Le accendeva QEMU al posto di VirtualBox, con le stesse schede e gli stessi MAC. Il Mac era un Linux, con un `VBoxManage` simulato, un server DHCP su `gestione` e un piccolo server web a fare da `1.1.1.1`. Ho provato anche il riavvio delle VM, lo script del guasto (rilanciato, interrotto, a VM spente, in pausa e in avvio), più riparazioni diverse, e il ritorno a `inizio-05`. Il kit gira anche con bash 3.2, la versione di macOS.

Con VirtualBox e macOS veri restano da vedere:

- **`net-arch2`:** `make rete-crea`, a banco già fatto, aggiunge solo lei. `make rete-stato` la mostra con la scheda 1 `off`, la 2 su `gestione` e la 3 sulla `lan`; le istantanee delle altre tre sono quelle di prima.
- **Chi risponde su `gestione`:** `nmap --script broadcast-dhcp-discover -e enp0s8` deve dare una risposta sola, con `Server Identifier: 192.168.56.1`. Il DHCP del Mac potrebbe presentarsi con un altro indirizzo, o rispondere a un MAC inventato in un altro modo. Quello che conta è che non compaia `192.168.56.30`.
- **La porta 68 sul router** (passo 1): il nome del programma, `dhcpcd`, dipende da come è stata installata la Debian. Con un altro client cambia la riga, non il senso.
- **SSH dal Mac** (passi 5 e 6): il testo dei due messaggi dipende dalla versione, `ssh -V`. Se i nomi in `known_hosts` sono cifrati, al posto di `192.168.56.10` compare `[hashed name]`.
- **Il cavo della scheda 3**, che lo script del guasto stacca e riattacca: `LEZIONE=05 make rete-guasto` deve finire con `guasto pronto`.
- **La memoria:** con tre VM accese (passi 5 e 6) guarda la pressione della memoria in Monitoraggio Attività: non deve arrivare al rosso.

## Fonti

- **RFC:**
  - RFC 2131: lo scambio e la tabella dei messaggi (3.1), quando si usa il broadcast (4.1 e 4.4.4), i tempi T1 e T2 (4.4.5), il `DHCPNAK` (4.3.2);
  - RFC 2132: le opzioni, con i numeri; il client identifier deve essere unico nella sottorete (9.14);
  - RFC 4361: il client identifier fatto di IAID e DUID; RFC 8415, cap. 11, i tipi di DUID;
  - RFC 951, BOOTP; RFC 3927, gli indirizzi `169.254.0.0/16`.
- **Pagine di manuale:**
  - `dnsmasq(8)`: `--port`, `--interface`, `--bind-interfaces`, `--dhcp-range`, `--dhcp-option`, `--dhcp-host`, `--test`, `--conf-dir`;
  - `systemd.network(5)`: `DHCP=`, la sezione `[DHCPv4]`; `networkd.conf(5)`: `DUIDType=`, per il DUID ricavato dal `machine-id`; `networkctl(1)`: `reload`, `reconfigure`, `status`;
  - `machine-id(5)`, `systemd-machine-id-setup(1)`; `ssh-keygen(1)`: `-A`, `-l`, `-R`;
  - `tcpdump(1)`: `-e`, `-w`, `-r`, `-U`; `ip-monitor(8)`; `ping(8)`: `-D`, `-I`.
- **Distribuzione e progetti:** il pacchetto `dnsmasq` di Debian 13, `/etc/default/dnsmasq` e `dnsmasq.service`; le note di rilascio di Debian 13, dove i pacchetti `isc-dhcp` sono dati per abbandonati e per il server si rimanda a Kea; il sito di `dnsmasq`; `nmap --script-help broadcast-dhcp-discover`, sulla Arch.
- **VirtualBox:** il manuale della 7.2, `clonevm` e l'opzione `KeepAllMACs`.

## Diario

Domande numerate, risposte e correzioni dei passi. Per il guasto: sintomi, ipotesi, indizi usati e cosa me l'ha fatto capire.

## Sintesi

Da scrivere a lezione finita, con le tue parole.

---

← [[04-il-nat|Lezione 04 — Il NAT fatto da te]] · → Lezione 06 — DNS (in preparazione) · ↑ [[networking/00-percorso|Il percorso]] · [[mappa-networking|Networking]]
