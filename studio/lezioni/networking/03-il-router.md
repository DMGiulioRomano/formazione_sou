---
tags:
  - lezione
  - networking
aliases:
  - Networking 03 — Il router
---
# Networking 03 — Il router

La filiale ha due reti: i PC su `lan`, i server su `srv`. In mezzo c'è un router, e i pacchetti dei PC partono ma non tornano. Per capire dove si fermano si segue un pacchetto lungo tutta la strada, quella di andata e quella di ritorno. Le decide ogni volta una macchina diversa. Riferimenti: [[networking/00-percorso|Il percorso]], [[02-indirizzi-maschere|Networking 02]], [[27-rotte-ping|Scripting 27]] (problema 0), `man ip-route`, `man systemd.network`, `man interfaces`, `man sysctl.d`, `man nmcli`, `man traceroute`. Le fonti, con le pagine, sono in fondo.

## La topologia

```text
                                  Mac 192.168.56.1
                                         │
 ──┬─────────────────────────────────────┴──┬──────────────────────────────┬──── gestione 192.168.56.0/24
   │ enp0s8 .10                  enp0s8 .30 │                   enp0s8 .20 │
┌──┴─────────┐                  ┌───────────┴─┐                     ┌──────┴─────┐
│  net-arch  │ enp0s9    enp0s9 │ net-debian  │ enp0s10      enp0s9 │ net-rocky  │
│   client   ├──────[ lan ]─────┤   router    ├───────[ srv ]───────┤   server   │
└──┬─────────┘ .10           .1 └──────┬──────┘ .1              .20 └──────┬─────┘
   │           192.168.10.0/24         │         192.168.20.0/24           │
   ✕ enp0s3: NAT, cavo staccato        │ enp0s3: NAT, cavo attaccato       ✕ enp0s3: NAT, cavo staccato
```

| VM | In questa lezione | `enp0s8`, gestione | `enp0s9` | `enp0s10` |
|---|---|---|---|---|
| `net-arch` | client | `192.168.56.10` | `lan`, `192.168.10.10/24` | — |
| `net-debian` | router | `192.168.56.30` | `lan`, `192.168.10.1/24` (passo 1) | `srv`, `192.168.20.1/24` (passo 1) |
| `net-rocky` | server | `192.168.56.20` | da `lan` a `srv`, `192.168.20.20/24` (passo 2) | — |

**Stato di partenza.** La fine della [[02-indirizzi-maschere|lezione 02]]: il server riparato, `192.168.10.10/24` sulla Arch e `192.168.10.20/24` sulla Rocky nel profilo `lan`, senza l'indirizzo della contabilità. La Debian ha solo l'indirizzo di gestione del percorso e il cavo NAT attaccato: è l'unica macchina che esce su internet. Il NAT fatto da te arriva nella lezione 04: qui il router collega soltanto `lan` e `srv`.

## Prima di cominciare

> [!example]- Sul Mac, con le VM spente
> ```sh
> make rete-stato
> NOME=inizio-03 make rete-istantanea
> VBoxManage modifyvm net-rocky --intnet3 srv
> make rete-stato
> make rete-avvia
> ```
>
> Senza `QUALI` l'istantanea prende tutte e tre le VM: la Debian entra in scena ora. Se `inizio-03` c'è già da un giro precedente, `rete-istantanea` la rifiuta: salta la riga e torna a quella, a VM spente, con `NOME=inizio-03 make rete-ripristina`; poi prosegui con la riga `modifyvm`.
>
> `modifyvm --intnet3 srv` sposta il cavo della scheda 3 della Rocky dalla rete interna `lan` a `srv`. Il secondo `rete-stato` deve mostrare, sotto `net-rocky`, `scheda 3  intnet  srv`. Un'istantanea conserva anche le schede: se torni a `inizio-03`, la Rocky torna su `lan` e la riga `modifyvm` va rifatta.

Poi apri quattro terminali:

- il Mac;
- la Arch, con `ssh remoto@192.168.56.10`, e `su -` per i comandi da root;
- la Debian, con `ssh remoto@192.168.56.30`, dove i comandi da root passano da `sudo`;
- la Rocky, con `ssh remoto@192.168.56.20`, con `sudo` anche qui.

Sulla Debian l'utente normale non ha `/usr/sbin` nel `PATH`: per questo anche `sysctl` e `ifup` passano da `sudo`.

> [!example]- Sul Mac: il punto di partenza
> ```sh
> for h in 10 20 30; do ssh remoto@192.168.56.$h 'hostname; ip -br addr show enp0s9'; done
> ```
>
> La Arch deve avere `192.168.10.10/24`, la Rocky ancora `192.168.10.20/24`. La Debian non ha indirizzi su `enp0s9`: glieli dai al passo 1.

## La mappa

| # | Passo | Stato |
|---|---|---|
| 1 | Il router e le sue schede | — |
| 2 | Il server trasloca | — |
| 3 | La strada per andare | — |
| 4 | L'inoltro | — |
| 5 | La strada per tornare | — |
| 6 | Chi scrive l'errore | — |
| 7 | `traceroute` | — |
| G | Il guasto: la filiale | — |

---

## 1. Il router e le sue schede

**Situazione.** La Debian ha una scheda per ogni rete: `lan` e `srv`, oltre a gestione e NAT. Le dai un indirizzo su `lan` e uno su `srv`, scritti nei file, così restano dopo un riavvio.

> [!info] Il contesto
> **Lo scenario.** In una filiale il router è la macchina con un piede in ogni rete. Spesso è un apparato dedicato; qui è una Debian qualsiasi, perché un router è prima di tutto un sistema operativo con più schede.
> - **Router** (dall'inglese *route*, «strada»; in italiano *instradatore*): la macchina che passa i pacchetti da una rete all'altra. Ha un indirizzo in ogni rete che collega.
> - **ifupdown**: il servizio di rete classico di Debian, del 1999. Legge `/etc/network/interfaces`, e i suoi comandi sono `ifup` e `ifdown` (*interface up*, *interface down*).
> - **Stanza** (*stanza*): in `interfaces`, il blocco che descrive una scheda. Comincia con `iface <scheda> inet static`: famiglia IPv4 (`inet`), indirizzo scritto a mano (`static`). La riga `auto` la accende all'avvio.
>
> **Perché conta.** Ogni distribuzione ha il suo servizio di rete, ma il risultato finisce nello stesso kernel, e `ip` lo mostra uguale ovunque.

**Previsione.** Prima e dopo `ifup`: quali righe avrà `ip route` sulla Debian? Ce n'è una `default`, e da dove viene? Poi: dalla Arch, `192.168.10.1` risponderà al ping?

> [!example]- Sulla Debian
> ```sh
> ip -br link
> ip route
> printf '\nauto enp0s9\niface enp0s9 inet static\n    address 192.168.10.1/24\n\nauto enp0s10\niface enp0s10 inet static\n    address 192.168.20.1/24\n' \
>     | sudo tee -a /etc/network/interfaces
> sudo ifup enp0s9 enp0s10
> ip -br addr
> ip route
> ```
>
> Come nel percorso, `tee -a` aggiunge in fondo al file, e i quattro spazi davanti a `address` sono solo per leggerlo meglio. Se `/etc/network/interfaces` non esiste, la rete della Debian la gestisce un altro servizio: fermati e chiedi.

> [!example]- Sulla Arch
> ```sh
> ping -c 2 192.168.10.1; echo "codice $?"
> ```

> [!check]- Verifica
> `ip -br link` mostra quattro schede oltre a `lo`, da `enp0s3` a `enp0s10`. Già prima di `ifup`, in `ip route` c'è `default via 10.0.2.2 dev enp0s3`: viene dal DHCP del NAT di VirtualBox, come nelle VM di partenza. Dopo `ifup` si aggiungono due rotte connesse, `192.168.10.0/24 dev enp0s9` e `192.168.20.0/24 dev enp0s10`. `ip addr` mostra anche `brd`: `ifup` calcola il broadcast da solo e lo passa al kernel. Il ping dalla Arch risponde, con il codice 0: `.1` sta sullo stesso cavo della Arch, e qui il router non fa ancora niente da router.

---

## 2. Il server trasloca

**Situazione.** Il server va nella rete dei server. Il cavo l'hai già spostato prima di accendere, ma il server ha ancora l'indirizzo di `lan`. Gli dai il suo indirizzo nuovo, `192.168.20.20/24`, e al profilo di NetworkManager il nome della rete in cui vive ora.

> [!info] Il contesto
> **Lo scenario.** Cambiare l'indirizzo di una macchina che esiste già è il lavoro tipico di un trasloco di rete. Prima di cominciare si decide cosa resta raggiungibile, e da chi.
> - **Rinumerare** (*renumbering*): dare indirizzi nuovi a macchine che ne hanno già. Il nome viene dalla RFC 2071, del 1997, che ne elenca i motivi: si cambia fornitore, si divide una rete, si fondono due uffici.
> - **Rete interna** di VirtualBox (*internal network*): uno switch virtuale che esiste finché una VM accesa ne usa il nome. Due nomi diversi sono due switch diversi, anche sulla stessa macchina.
> - **`connection.id`**: il nome del profilo di NetworkManager. È una proprietà come l'indirizzo: si cambia con `nmcli connection modify`, e il nome del file sul disco non cambia.
>
> **Perché conta.** Dopo un trasloco ogni vecchio indirizzo rimasto in giro, in un profilo o in un documento, porta a una macchina che non c'è più.

**Previsione.** La Rocky ha ancora `192.168.10.20`, ma il suo cavo sta su `srv`. Prima di cambiare il profilo: cosa stampa il ping della Arch verso `192.168.10.20`, e chi scrive il messaggio? Dopo il cambio: dalla Rocky, `192.168.20.1` risponde? E `192.168.10.1`, che è sempre la Debian?

> [!example]- Sulla Arch, prima di toccare la Rocky
> ```sh
> ping -c 3 192.168.10.20; echo "codice $?"
> ```

> [!example]- Sulla Rocky
> ```sh
> sudo nmcli connection modify lan connection.id srv ipv4.addresses 192.168.20.20/24
> sudo nmcli connection up srv
> ip -br addr show enp0s9
> ip route
> nmcli -f NAME,DEVICE,FILENAME connection show
> sudo grep '^id=' /etc/NetworkManager/system-connections/lan.nmconnection
> ping -c 2 192.168.20.1; echo "codice $?"
> ping -c 2 192.168.10.1; echo "codice $?"
> ```
>
> `FILENAME` dice in quale file sta ogni profilo. Il file lo legge solo root, perché un profilo può contenere password (quelle del Wi-Fi, per esempio): per guardarci dentro serve `sudo`.

> [!check]- Verifica
> Il ping della Arch stampa tre righe `From 192.168.10.10 … Destination Host Unreachable` e il codice 1. Il messaggio lo scrive il kernel della Arch: la richiesta ARP per `.20` va sullo switch `lan`, e la Rocky ora sta su un altro switch.
>
> Sulla Rocky, `enp0s9` ha `192.168.20.20/24`, e in `ip route` c'è `192.168.20.0/24` con `metric`. Nella colonna `FILENAME` il profilo `srv` sta ancora in `/etc/NetworkManager/system-connections/lan.nmconnection`, e `grep` trova dentro `id=srv`: il nome del profilo è cambiato, quello del file no. `192.168.20.1` risponde, codice 0. Per `192.168.10.1` risponde subito `ping: connect: Network is unreachable`, codice 2, come per `192.168.20.20` dalla Arch al passo 3 della lezione 02. È lo stesso router, ma la Rocky non ha una rotta per quella rete.

---

## 3. La strada per andare

**Situazione.** Dalla Arch `192.168.20.20` non si raggiunge: non c'è una rotta. Le dici che, per tutto ciò che non sta sul suo cavo, il varco è il router, `192.168.10.1`. Poi provi a passare.

> [!info] Il contesto
> **Lo scenario.** È la configurazione di ogni PC d'ufficio: un indirizzo, una maschera e un gateway. Il gateway lo consegna di solito il DHCP (lezione 05); qui lo scrivi a mano.
> - **Gateway predefinito** (*default gateway*): il router a cui si consegna tutto ciò per cui non c'è una rotta più precisa. In `ip route` è la riga `default`, cioè `0.0.0.0/0`: un prefisso lungo 0, che comprende ogni indirizzo.
> - **Consegna indiretta**: la trama va al MAC del gateway, ma il pacchetto dentro ha ancora come destinazione il server. L'indirizzo IP dice dove deve arrivare il pacchetto, il MAC dice a chi passarlo adesso.
> - **Salto** (*hop*): ogni passaggio da un router all'altro.
> - **`Gateway=`**: in un file `.network` di `systemd-networkd`, il gateway della scheda (`man systemd.network`).
>
> **Perché conta.** Il gateway decide solo l'andata. Chi risponde deve trovare da solo la strada del ritorno.

**Previsione.** Dopo aver aggiunto il gateway alla Arch: quale riga nuova comparirà in `ip route`, e cosa risponderà `ip route get 192.168.20.20`? Poi due ping: verso `192.168.20.1` e verso `192.168.20.20`. Per ognuno: risponde? Su quali schede della Debian `tcpdump` vedrà passare la richiesta?

> [!example]- Sulla Arch, come root
> ```sh
> echo 'Gateway=192.168.10.1' >> /etc/systemd/network/10-lan.network
> cat /etc/systemd/network/10-lan.network
> networkctl reload
> networkctl reconfigure enp0s9
> ip route
> ip route get 192.168.20.20
> ```
>
> La riga va in fondo al file perché l'ultima sezione è `[Network]`, quella del gateway. `reload` rilegge i file; `reconfigure` riapplica il file alla scheda.

> [!example]- Sulla Debian: lascialo acceso
> ```sh
> sudo tcpdump -n -i any icmp
> ```
>
> `-i any` ascolta tutte le schede insieme. Ogni riga dice su quale scheda è passato il pacchetto e in che direzione: `In` se è entrato, `Out` se è uscito.

> [!example]- Sulla Arch
> ```sh
> ping -c 2 192.168.20.1; echo "codice $?"
> ping -c 3 192.168.20.20; echo "codice $?"
> ```

> [!example]- Sulla Debian, fermato `tcpdump`
> ```sh
> sudo nstat -n
> ```
>
> Poi fai rifare alla Arch il ping verso `192.168.20.20`, e subito dopo:
>
> ```sh
> sudo nstat
> ```
>
> `nstat -n` azzera i contatori del kernel senza stamparli; `nstat` poi mostra quelli saliti da allora. La prima volta può dire `history is aged out, resetting`: va bene così.

> [!check]- Verifica
> In `ip route` compare `default via 192.168.10.1 dev enp0s9 proto static`. La risposta di `ip route get` ha `via 192.168.10.1`: la strada passa dal router.
>
> `192.168.20.1` risponde, codice 0, e `tcpdump` mostra solo righe su `enp0s9`: la richiesta entra e la risposta esce dalla stessa scheda, anche se l'indirizzo sta su `enp0s10`. Linux risponde per tutti i suoi indirizzi da qualsiasi scheda: la RFC 1122 lo chiama *modello debole* (*weak end system model*).
>
> `192.168.20.20` non risponde: nessun messaggio, codice 1. Le richieste entrano su `enp0s9` e non escono su `enp0s10`. In `nstat`, `IpInAddrErrors` sale di 3, una per richiesta. La RFC 4293 lo definisce così: i pacchetti scartati perché la destinazione non è un indirizzo di questa macchina, su una macchina che non inoltra.

---

## 4. L'inoltro

**Situazione.** La Debian riceve pacchetti per il server e li butta: ha le schede giuste, ma non fa ancora da router. Accendi l'inoltro, in modo che resti anche dopo un riavvio, e rifai il ping.

> [!info] Il contesto
> **Lo scenario.** È il primo controllo quando una macchina Linux deve fare da router, da VPN o da host per i container: senza questa impostazione tutto il resto non serve.
> - **Inoltro** (*IP forwarding*): passare a un'altra rete un pacchetto che non è per sé. Un sistema operativo nasce come *host*, una macchina finale: la RFC 1812 descrive cosa deve fare un router, e inoltrare è una scelta esplicita.
> - **`ip_forward`**: il parametro del kernel che accende l'inoltro IPv4. È il file `/proc/sys/net/ipv4/ip_forward`, che `sysctl` legge e scrive con il nome `net.ipv4.ip_forward`.
> - **`sysctl`** (*system control*): il comando che legge e scrive i parametri del kernel a macchina accesa. Il valore dura fino allo spegnimento; per renderlo permanente lo si scrive in un file di `/etc/sysctl.d/`, che `systemd-sysctl` legge a ogni avvio.
>
> **Perché conta.** Un `sysctl -w` senza il file funziona fino al primo riavvio del router, cioè di solito fino al primo giorno in cui nessuno se lo ricorda.

**Previsione.** Con l'inoltro acceso: il ping della Arch verso `192.168.20.20` risponderà? Quali righe vedrà `tcpdump` sulla Debian, e quali sulla Rocky?

> [!example]- Sulla Debian
> ```sh
> sudo sysctl net.ipv4.ip_forward
> sudo sysctl -w net.ipv4.ip_forward=1
> echo 'net.ipv4.ip_forward = 1' | sudo tee /etc/sysctl.d/90-router.conf
> sudo tcpdump -n -i any icmp
> ```

> [!example]- Sulla Rocky: lascialo acceso
> ```sh
> sudo tcpdump -n -i enp0s9 icmp
> ```

> [!example]- Sulla Arch
> ```sh
> ping -c 3 192.168.20.20; echo "codice $?"
> ```

> [!example]- Sulla Rocky, fermato `tcpdump`
> ```sh
> ip route get 192.168.10.10
> nstat -n
> ```
>
> Poi fai rifare alla Arch il ping verso `192.168.20.20`, e subito dopo:
>
> ```sh
> nstat
> ```
>
> Come al passo 3 sulla Debian: `nstat -n` azzera, `nstat` mostra i contatori saliti da allora. Qui non serve `sudo`: i contatori li legge chiunque.

> [!check]- Verifica
> Prima del cambio `ip_forward` vale 0. Dopo, il ping non risponde ancora: codice 1, nessun messaggio. Sulla Debian ogni richiesta compare due volte, `enp0s9 In` ed `enp0s10 Out`: il router adesso inoltra. Sulla Rocky le richieste arrivano, e non riparte niente.
>
> `ip route get 192.168.10.10` sulla Rocky risponde `RTNETLINK answers: Network is unreachable`: il server non sa come tornare alla `lan`. In `nstat` sale di 3 `TcpExtIPReversePathFilter`, lo stesso contatore del «Dopo» 2 della lezione 02: la Rocky butta ogni richiesta appena entra, perché non ha una rotta per tornare al mittente. Un pacchetto deve anche tornare, e la strada del ritorno la decide il server, non il router.

---

## 5. La strada per tornare

**Situazione.** Dai al server il suo gateway, nel profilo di NetworkManager, e guardi tornare le risposte. Nelle righe di `ping` c'è un numero che finora hai lasciato da parte: `ttl`.

> [!info] Il contesto
> **Lo scenario.** Un server senza gateway risponde solo alla sua rete. Succede con i server che nascono su una rete isolata e poi vengono messi in produzione.
> - **`ipv4.gateway`**: la proprietà del profilo di NetworkManager con il gateway. NetworkManager ne fa una rotta `default` con lo stesso `metric` della scheda.
> - **TTL** (*Time To Live*, «tempo di vita», RFC 791): un byte nell'intestazione di ogni pacchetto IP. Doveva contare i secondi; in pratica conta i salti. Ogni router lo diminuisce di 1, e a 0 butta il pacchetto. Così un pacchetto che gira in tondo fra due router sbagliati prima o poi sparisce.
> - **TTL iniziale**: lo sceglie chi manda il pacchetto. Su Linux è `net.ipv4.ip_default_ttl`.
>
> **Perché conta.** Il TTL di una risposta dice quanti router ha attraversato: è un indizio sulla strada, anche senza strumenti.

**Previsione.** Con il gateway del server: il ping della Arch risponde? Che `ttl` avranno le risposte di `192.168.10.1`, e quelle di `192.168.20.20`? Perché diversi, se lo sono?

> [!example]- Sulla Rocky
> ```sh
> sudo nmcli connection modify srv ipv4.gateway 192.168.20.1
> sudo nmcli connection up srv
> ip route
> ip route get 192.168.10.10
> ```

> [!example]- Sulla Arch
> ```sh
> sysctl net.ipv4.ip_default_ttl
> ping -c 2 192.168.10.1
> ping -c 2 192.168.20.20; echo "codice $?"
> ```

> [!check]- Verifica
> Sulla Rocky compare `default via 192.168.20.1 dev enp0s9 proto static metric` e un numero; `ip route get` risponde con `via 192.168.20.1`. Il ping risponde, codice 0. `ip_default_ttl` vale 64. Le risposte di `192.168.10.1` hanno `ttl=64`, quelle di `192.168.20.20` `ttl=63`: la Rocky le ha mandate con 64, e la Debian, inoltrandole, ha tolto 1. Il `ttl` che stampa `ping` è quello della risposta, non quello della richiesta.

---

## 6. Chi scrive l'errore

**Situazione.** Ora la strada c'è. Provi due pacchetti che non arriveranno: uno con un TTL troppo corto, uno verso un indirizzo di `srv` dove non c'è nessuno. Vuoi sapere chi ti avvisa, e da quale indirizzo.

> [!info] Il contesto
> **Lo scenario.** Davanti a un errore di `ping`, la prima domanda è chi l'ha scritto: la tua macchina, un router a metà strada o la destinazione. L'indirizzo dopo `From` lo dice.
> - **Tempo scaduto** (*Time Exceeded*, ICMP tipo 11, RFC 792): lo manda il router che porta il TTL a 0, all'indirizzo d'origine del pacchetto buttato.
> - **Destinazione irraggiungibile** (*Destination Unreachable*, ICMP tipo 3): con il codice ICMP 1, *host unreachable*, quando nessuno risponde all'ARP sull'ultimo cavo. Lo scrive chi doveva mandare la trama su quel cavo.
> - **`ping -t`**: sceglie il TTL della richiesta (`man ping`).
>
> **Perché conta.** Chi scrive l'errore è l'ultima macchina che ha visto il pacchetto: il guasto è subito dopo.

**Previsione.** Per ognuno dei due ping: quale messaggio, con quale indirizzo dopo `From`, quale codice di uscita? Su quale scheda della Debian vedrai le richieste ARP per `192.168.20.99`? Confronta con il passo 3 della lezione 02, dove `.200` non c'era.

> [!example]- Sulla Debian: lascialo acceso
> ```sh
> sudo tcpdump -n -i any icmp or arp
> ```

> [!example]- Sulla Arch
> ```sh
> ping -c 2 -t 1 192.168.20.20; echo "codice $?"
> ping -c 3 192.168.20.99; echo "codice $?"
> ```

> [!check]- Verifica
> Il primo stampa due righe `From 192.168.10.1 icmp_seq=… Time to live exceeded`, codice 1. Sulla Debian ogni richiesta entra su `enp0s9`, e dalla stessa scheda esce `ICMP time exceeded in-transit`.
>
> Il secondo stampa tre righe `From 192.168.10.1 … Destination Host Unreachable`, codice 1. Sulla Debian le richieste ARP per `192.168.20.99` escono su `enp0s10`, una al secondo. Poi su `enp0s9` escono tre `ICMP host 192.168.20.99 unreachable`.
>
> Nella lezione 02 lo stesso messaggio veniva da `192.168.10.10`, la Arch stessa: l'ultimo cavo era il suo. Qui l'ultimo cavo è `srv`, e la trama doveva mandarla il router.

---

## 7. `traceroute`

**Situazione.** Con il TTL hai fermato un pacchetto al primo router. Con un TTL alla volta, da 1 in su, potresti farti dire il nome di ogni router della strada. È ciò che fa `traceroute`.

> [!info] Il contesto
> **Lo scenario.** «Il server è lento» o «non arriva»: `traceroute` mostra fin dove arrivano i pacchetti e quanto ci mettono a ogni salto. È il primo strumento per una strada lunga, dove non controlli i router di mezzo.
> - **`traceroute`**: scritto da Van Jacobson al Lawrence Berkeley Laboratory alla fine degli anni '80. Manda sonde con TTL 1, 2, 3…, e ogni router che porta una sonda a 0 risponde con un *Time Exceeded*: così si fa riconoscere.
> - **Sonda** (*probe*): su Linux, di serie, un pacchetto UDP verso una porta alta, dalla 33434 in su, dove di solito non ascolta nessuno (`man traceroute`). Tre sonde per salto.
> - **La fine**: quando la sonda arriva alla destinazione, il TTL non scade. Risponde la destinazione, con un ICMP che dice «porta irraggiungibile».
>
> **Perché conta.** `traceroute` mostra il percorso di andata. Una stella vuol dire «nessuna risposta», non per forza «nessun pacchetto».

**Previsione.** Quante righe stamperà `traceroute`, con quali indirizzi? Sulla Rocky c'è `firewalld` acceso, quello che il [[laboratorio-port-scanner|port scanner]] ha trovato: come risponderà la Rocky alle sonde UDP, e cosa cambia nell'ultima riga?

> [!example]- Sulla Rocky
> ```sh
> systemctl is-active firewalld
> sudo tcpdump -n -i enp0s9 udp or icmp
> ```

> [!example]- Sulla Arch
> ```sh
> traceroute -n 192.168.20.20; echo "codice $?"
> ```
>
> `-n`: indirizzi senza nomi. Il DNS arriva nella lezione 06.

> [!check]- Verifica
> `firewalld` è `active`. `traceroute` stampa due righe: `1  192.168.10.1` con tre tempi, poi `2  192.168.20.20` con tre tempi seguiti da `!X`, codice 0. `!X` vuol dire «comunicazione proibita dall'amministratore»: alla sonda non risponde il kernel con «porta irraggiungibile», ma il firewall. Sulla Rocky arrivano le sonde UDP dalla porta 33437 in su: le prime tre sono scadute alla Debian. Indietro riparte `ICMP host 192.168.20.20 unreachable - admin prohibited filter`, ma non per ogni sonda: nel collaudo erano 6 su 16. Il kernel limita i messaggi ICMP d'errore che manda alla stessa destinazione (`net.ipv4.icmp_ratelimit`): ne lascia partire alcuni di fila, poi uno ogni tanto. Le sonde del salto 2 arrivano per prime, e la loro risposta parte. È il rifiuto del firewall che avevi visto con il port scanner, e che studierai nella lezione 08. `traceroute` manda molte sonde insieme, senza aspettare ogni salto: per questo alla Rocky ne arrivano più di tre.

---

## Il guasto: la filiale

**Situazione.** Nel fine settimana un collega ha fatto manutenzione al server. Lunedì mattina i PC della filiale non lo raggiungono più. Il collega giura che il gateway del server l'ha controllato: è `192.168.20.1`, giusto. E dal router il server risponde.

> [!info] Il contesto
> **Lo scenario.** «I pacchetti partono e non tornano» è il caso classico delle reti con un router in mezzo: l'andata funziona, ed è lì che tutti guardano.
> - **Finestra di manutenzione** (*maintenance window*): l'intervallo concordato in cui si possono toccare i sistemi. Il lunedì dopo è il momento in cui escono i suoi errori.
> - **Percorso di ritorno** (*return path*): la strada delle risposte. La decide la tabella di instradamento di chi risponde, non quella di chi ha mandato la richiesta.
>
> **Perché conta.** Quando l'andata è giusta e la risposta non arriva, il guasto sta su un'altra macchina, e spesso in un posto che nessuno ha toccato di recente.

> [!example]- Sul Mac: prepara il guasto
> ```sh
> LEZIONE=03 make rete-guasto
> ```
>
> Come nella lezione 02, il kit entra nel server dalla rete di gestione e `sudo` ti chiede la password di `remoto`. Non aprire `lab/networking/guasti/03.sh`: è la soluzione.

**Il sintomo.**

> [!example]- Sulla Arch
> ```sh
> ping -c 3 192.168.20.20; echo "codice $?"
> ping -c 2 192.168.20.1; echo "codice $?"
> ```

> [!example]- Sulla Debian
> ```sh
> ping -c 2 192.168.20.20; echo "codice $?"
> ```

Il primo non risponde, senza messaggi; gli altri due sì.

**Compito.** Trova perché il server non risponde ai PC della `lan`, riparalo in modo che la riparazione resti dopo un riavvio, e dimostra che funziona. La Arch e la Debian sono giuste: non vanno cambiate. Valgono «Indizi» e «Comandi e soluzioni» della Modalità problema: niente soluzione, un indizio alla volta.

**Verifica.** Dalla Arch `ping -c 3 192.168.20.20` risponde, e `traceroute -n 192.168.20.20` finisce in due righe, come al passo 7. Poi riavvia la Rocky con `sudo systemctl reboot`, aspetta che SSH risponda, e rifai tutti e due: rispondono ancora.

> [!question]- Indizio 1
> Le richieste della Arch arrivano al server? E cosa fa il server subito dopo? Ascolta sulla Rocky, con i MAC, sia ARP sia ICMP, mentre la Arch rifà il ping.

> [!question]- Indizio 2
> La Rocky cerca il MAC di un indirizzo. Perché proprio quello? Chiedi alla Rocky la sua decisione per tornare a `192.168.10.10`, come al passo 4, e poi per `192.168.20.1`.

> [!question]- Indizio 3
> Il gateway predefinito è giusto, eppure per la `lan` la Rocky non lo usa. Guarda tutte le righe di `ip route` sulla Rocky. Al passo 5 della lezione 02: quando due rotte comprendono la stessa destinazione, quale vince?

> [!question]- Indizio 4
> Se la riga resta dopo un riavvio, qualcuno la scrive a ogni avvio. Guarda le proprietà `ipv4.` del profilo con `nmcli connection show srv`. In `man nmcli`, alla voce `connection modify`, c'è come togliere un solo valore da una proprietà che ne ha più d'uno.

**Dopo.** Una domanda alla volta, a guasto risolto.

1. Perché il router riceveva risposta e la Arch no? Quali mittenti avrebbero avuto risposta dal server guasto, e quali no? Rifai il guasto e prova dalla Debian `ping -c 2 -I 192.168.10.1 192.168.20.20`: prima di lanciarlo, prevedi.
2. Al passo 6 il router aveva scritto «Destination Host Unreachable» per `192.168.20.99`. Durante il guasto anche la Rocky non trovava un MAC: perché alla Arch non è arrivato nessun messaggio? Guarda `ip neigh show dev enp0s9` sulla Rocky, subito dopo un ping della Arch.
3. Con il guasto ancora presente, lancia dalla Arch `traceroute -n -m 5 192.168.20.20`. Perché le stelle dal salto 2 in poi, se le sonde arrivano alla Rocky? A cosa serve `-m 5`? Poi ripara di nuovo.
4. La rotta del guasto e la `default` avevano lo stesso `metric`. Se la rotta del guasto avesse avuto un `metric` altissimo, la Rocky avrebbe usato la `default` per tornare alla `lan`?
5. Dalla Arch, `ping -c 3 1.1.1.1`, con `sudo tcpdump -n -i enp0s3 icmp` acceso sulla Debian. Con quale indirizzo di origine esce il pacchetto dal router? Un server su internet, a chi risponderebbe? Se una risposta arriva, guarda chi l'ha mandata: la lezione 04 parte da qui.

---

## Tornare allo stato di partenza

- Il guasto lo togli con la riparazione che hai trovato, e resta.
- Tutto il resto rimane: gli indirizzi del router, l'inoltro, i due gateway e il server su `srv` sono il punto di partenza della lezione 04.
- Prima di chiudere, controlla che la rete regga a un riavvio di tutte e tre le VM.

> [!example]- Sul Mac
> ```sh
> make rete-spegni
> make rete-stato
> make rete-avvia
> ```
>
> `rete-spegni` torna subito: rilancia `rete-stato` finché le tre VM sono spente, poi accendile.

> [!example]- Sulla Arch, dopo il riavvio
> ```sh
> ip route
> ping -c 2 192.168.20.20; echo "codice $?"
> traceroute -n 192.168.20.20
> ```
>
> Se il ping non risponde, cerca chi ha dimenticato qualcosa al riavvio. Sulla Debian: `sudo sysctl net.ipv4.ip_forward` e `ip -br addr`. Sulla Arch e sulla Rocky: `ip route`.

> [!example]- Sul Mac, alla fine
> ```sh
> make rete-spegni
> ```

Se qualcosa resta storto, torna all'inizio della lezione. L'istantanea riporta le tre VM com'erano alla fine della lezione 02, con la Rocky su `lan`: dopo il ripristino rifai `VBoxManage modifyvm net-rocky --intnet3 srv` e la lezione dal passo 1.

> [!example]- Sul Mac, a VM spente
> ```sh
> NOME=inizio-03 make rete-ripristina
> ```

## Da verificare al primo giro

Ho collaudato la lezione in emulazione. La Rocky era una Rocky 9.9 da immagine cloud, accesa in QEMU con le schede negli slot di VirtualBox e il cavo NAT staccato: NetworkManager 1.54.4, iproute 6.17, `tcpdump` 4.99.0, `firewalld` 1.3.4 acceso nella zona `public`. Aveva il profilo `lan` della lezione 01 e un profilo `gestione` come quello del percorso. La Arch e la Debian erano network namespace sugli stessi switch, con iproute2 6.1, iputils 20240117, `tcpdump` 4.99.4 e `traceroute` 2.1.5. Gli indirizzi della Debian li ha messi `ifup`, da ifupdown 0.8.41, con le stanze del passo 1.

Ho provato tutti i passi, lo script del guasto e i suoi messaggi d'errore, il sintomo, i comandi degli indizi, la riparazione con il riavvio della Rocky e una riparazione che non resta al riavvio: la Verifica la boccia.

Poi ho rifatto la lezione da studente, un comando alla volta, partendo dalla Rocky di fine lezione 02 (profilo `lan`, senza gateway) e con la Debian in un network namespace con il suo cavo NAT finto. Ho corretto tre punti: al passo 2 la Verifica citava `id=srv` dentro un file che solo root legge, senza un comando per vederlo; al passo 4 nominava un contatore che nessun comando mostrava; al passo 7 diceva che a ogni sonda riparte un rifiuto, mentre il kernel ne manda solo alcuni. In più, al passo 6 «codice 1» poteva essere letto come codice di uscita: ora dice «codice ICMP».

Sulle VM restano da vedere:

- **Debian:**
  - che usi ifupdown, e quale riga `default` arriva dal NAT;
  - le righe di `tcpdump -i any` della sua versione;
  - che `nstat` ci sia e che salga `IpInAddrErrors`;
  - che dopo un riavvio `ip_forward` valga 1 grazie al file in `/etc/sysctl.d/`, e che `enp0s9` ed `enp0s10` tornino su.
- **Arch:** che `networkctl reload` e `reconfigure` aggiungano la rotta `default` con `proto static`, e i messaggi del suo `ping` e del suo `traceroute`.
- **Rocky 9.8:**
  - che `firewalld` sia acceso e dia `!X`;
  - che il file resti `lan.nmconnection` dopo il cambio di nome;
  - le righe di `ip route` con `metric`.
- **VirtualBox:** che `modifyvm --intnet3` cambi la rete con la VM spenta, e che `rete-ripristina` la riporti su `lan`.
- **Il «Dopo» 5:** cosa fa il NAT di VirtualBox con un pacchetto che ha l'origine `192.168.10.10` e non l'indirizzo della Debian. Non l'ho potuto provare: dimmi cosa vedi.

## Fonti

- **Pagine di manuale:**
  - `ip-route(8)`: `default`, `via`, `proto static`, `ip route get`;
  - `systemd.network(5)`: `Gateway=`; `networkctl(1)`: `reload` e `reconfigure`;
  - `interfaces(5)` e `ifup(8)`: le stanze `auto` e `iface … inet static`, con `address` in forma CIDR;
  - `sysctl(8)` e `sysctl.d(5)`: il valore a macchina accesa e i file letti all'avvio;
  - `nmcli(1)`: `connection modify`, con i prefissi `+` e `-` per le proprietà con più valori; `nm-settings-nmcli(5)`: `connection.id`, `ipv4.gateway`, `ipv4.routes`;
  - `ping(8)`: `-t` e `-I`; `traceroute(8)`: le sonde UDP dalla porta 33434, `-m`, `-N`, il significato di `!X`;
  - `tcpdump(1)`: `-i any`; `nstat(8)`.
- **Il kernel:** `Documentation/networking/ip-sysctl.rst`, per `ip_forward`, `ip_default_ttl`, `rp_filter` e `icmp_ratelimit`.
- **VirtualBox User Guide 7.2:** «Internal Networking» per le reti interne; `VBoxManage modifyvm`, l'opzione `--intnet<N>`.
- **RFC:**
  - RFC 791, il TTL; RFC 792, *Time Exceeded* e *Destination Unreachable*;
  - RFC 1122, §3.3.4.2, il modello debole e quello forte; RFC 1812, i requisiti dei router;
  - RFC 4293, la definizione di `ipSystemStatsInAddrErrors`; RFC 2071, la rinumerazione; RFC 1918, gli indirizzi privati, per il «Dopo» 5.
- **Libri:**
  - Peterson e Davie, *Computer Networks: A Systems Approach*: §3.3.4, «Datagram Forwarding in IP», per consegna diretta e indiretta; §3.3.8, ICMP;
  - Dordal, *An Introduction to Computer Networks*: cap. 7, «IP version 4», le parti su TTL, ICMP e `traceroute`.

## Diario

Domande numerate, risposte e correzioni dei passi. Per il guasto: sintomi, ipotesi, indizi usati e cosa me l'ha fatto capire.

## Sintesi

Da scrivere a lezione finita, con le tue parole.

---

← [[02-indirizzi-maschere|Lezione 02 — Indirizzi e maschere]] · → Lezione 04 — Il NAT fatto da te (in preparazione) · ↑ [[networking/00-percorso|Il percorso]] · [[mappa-networking|Networking]]
