---
tags:
  - glossario
aliases:
  - Glossario
---
# Glossario

**Fisico (Hardware):** Tutto ciò che è tangibile. Esempi: [[disco-settori|Disco e settori]], [[dispositivi-moduli-kernel|Dispositivi e moduli del kernel]].

**Logico (Software / Astratto):** Una rappresentazione creata dal codice. È il modo in cui il software organizza o "immagina" l'hardware. Esiste solo nella memoria del computer. Esempi: [[partizioni|Partizioni]], [[lvm|LVM]], [[filesystem|Filesystem]].

**Settore:** unità minima del disco, di solito 512 byte → [[disco-settori|Disco e settori]].

**Block / cluster:** unità minima del filesystem (4 KiB in ext4) → [[block-group|Block e block group]].

**Inode:** la scheda dei metadati di un file → [[inode|Inode e scrittura dei file]].

**Journal:** area circolare che registra le transazioni prima di applicarle → [[journaling|Journaling]].

**PV / VG / LV:** physical volume, volume group, logical volume → [[lvm|LVM]].

**PE (Physical Extent):** unità di allocazione di LVM → [[lvm|LVM]].

**ESP:** partizione di sistema EFI → [[partizioni|Partizioni]], [[firmware-bios-uefi|Firmware, BIOS e UEFI]].

**PID:** identificativo di un processo → [[gestione-processi|Gestione dei processi]], [[pseudo-filesystem-sys-proc|Pseudo-filesystem /sys e /proc]].

**Modulo del kernel:** codice caricabile a caldo nel kernel → [[dispositivi-moduli-kernel|Dispositivi e moduli del kernel]].

**Target:** obiettivo di avvio di systemd → [[systemd|systemd]].

**Namespace / cgroup:** isolamento e limiti dei processi → [[namespaces-cgroups|Namespaces e cgroups]].

**Layer:** strato in sola lettura di un'immagine container → [[immagini-container|Immagini container]].

**Kernel / userland / distro:** il nucleo che gestisce l'hardware, gli strumenti del sistema operativo, il pacchetto che li unisce → [[software-libero-gnu-linux|Software libero e GNU/Linux]], [[kernel|Kernel Linux]].

**Copyleft / GPL:** licenza che obbliga a mantenere libero il software derivato → [[software-libero-gnu-linux|Software libero e GNU/Linux]].

**chroot:** cambia la radice del file system vista da un processo, il proto-container → [[storia-virtualizzazione-kubernetes|Dal mainframe a Kubernetes]].

**Digest:** hash crittografico che identifica un contenuto → [[hashsum|Hash e checksum]], [[immagini-container|Immagini container]].

**File descriptor:** canale numerato su cui un processo legge o scrive (0 stdin, 1 stdout, 2 stderr) → [[file-descriptor|File descriptor]].

**Pipe:** coda di byte gestita dal kernel che collega l'output di un processo all'input di un altro → [[pipe|Come funziona una pipe]].

**Backpressure:** il processo più veloce viene sospeso fino al ritmo di quello più lento → [[pipe|Come funziona una pipe]].

**SIGPIPE:** segnale che riceve chi scrive su una pipe che nessuno legge più → [[pipe|Come funziona una pipe]].

**Sinossi:** la riga di una pagina di manuale che riassume la sintassi di un comando → [[leggere-man|Leggere la sintassi di man]].

**Interfaccia di rete:** il nome con cui il kernel presenta una scheda di rete; in `enp0s9`, Ethernet, bus PCI 0, slot 9 → [[01-un-cavo|Networking 01]], [[ip-addr|Leggere ip addr]].

**MAC (Media Access Control):** l'indirizzo di una scheda sul cavo, sei byte; i primi tre (OUI) indicano il produttore → [[01-un-cavo|Networking 01]].

**Portante (carrier):** il segnale che una scheda sente quando all'altro capo del cavo c'è qualcosa di acceso; `LOWER_UP` se c'è, `NO-CARRIER` se manca → [[01-un-cavo|Networking 01]].

**Switch:** apparato che inoltra ogni trama verso la porta del destinatario, imparando dai MAC di provenienza; i broadcast e le trame per un MAC che non conosce ancora vanno a tutte le porte → [[01-un-cavo|Networking 01]].

**Trama (frame):** il pacchetto come viaggia sul cavo, con in testa i MAC di destinazione e di provenienza → [[01-un-cavo|Networking 01]].

**Broadcast:** trama destinata a tutte le schede del cavo, MAC `ff:ff:ff:ff:ff:ff` → [[01-un-cavo|Networking 01]].

**ARP (Address Resolution Protocol):** trova il MAC che corrisponde a un indirizzo IP sullo stesso cavo (RFC 826) → [[01-un-cavo|Networking 01]].

**Tabella dei vicini (cache ARP):** gli IP e i MAC delle macchine sullo stesso cavo, con lo stato di ogni voce (`REACHABLE`, `STALE`, `FAILED`); si legge con `ip neigh` → [[01-un-cavo|Networking 01]].

**Rete di gestione:** rete riservata all'amministrazione delle macchine, separata da quella di lavoro → [[01-un-cavo|Networking 01]].

**Prefisso (CIDR):** quanti bit dell'indirizzo, da sinistra, indicano la rete (`/24`); la barra viene dal CIDR, *Classless Inter-Domain Routing* (1993), che ha sostituito le classi A, B e C → [[02-indirizzi-maschere|Networking 02]], [[14-aritmetica|Scripting 14]].

**Maschera di rete (netmask):** il prefisso scritto come indirizzo, 1 sui bit della rete e 0 su quelli dell'host (`/24` = `255.255.255.0`); in AND con l'indirizzo dà la rete → [[02-indirizzi-maschere|Networking 02]].

**Unicast:** pacchetto o trama per un destinatario solo (*uni-*, «uno»); è il contrario di *broadcast* → [[05-dhcp|Networking 05]].

**Indirizzo di rete / di broadcast:** il primo e l'ultimo indirizzo di un blocco; il broadcast IP vale «tutte le macchine della rete» ed è il `brd` di `ip addr`. Non è il broadcast MAC della trama → [[02-indirizzi-maschere|Networking 02]].

**Sottorete (subnet):** un blocco di indirizzi con gli stessi bit di rete (RFC 950, 1985) → [[02-indirizzi-maschere|Networking 02]], [[14-aritmetica|Scripting 14]].

**Rotta connessa (connected route):** la rete di un indirizzo della macchina, raggiungibile direttamente dalla scheda; in `ip route` ha `proto kernel scope link` → [[02-indirizzi-maschere|Networking 02]].

**Gateway:** il router a cui si consegnano i pacchetti per le reti che non sono sul cavo; in `ip route` compare dopo `via` → [[02-indirizzi-maschere|Networking 02]].

**Tabella `local`:** le rotte verso gli indirizzi della macchina stessa e i loro broadcast, tenuta dal kernel; si legge con `ip route show table local` → [[02-indirizzi-maschere|Networking 02]].

**Corrispondenza del prefisso più lungo (longest prefix match):** fra più rotte che comprendono la stessa destinazione vince quella con il prefisso più lungo → [[02-indirizzi-maschere|Networking 02]].

**ICMP (Internet Control Message Protocol):** i messaggi di servizio di IP: l'echo request e l'echo reply di `ping`, gli errori di consegna (RFC 792) → [[02-indirizzi-maschere|Networking 02]].

**Chiamata di sistema (system call):** la richiesta di un programma al kernel; se il kernel rifiuta, torna con un codice d'errore, `errno` → [[02-indirizzi-maschere|Networking 02]], [[kernel|Kernel Linux]].

**IPAM (IP Address Management):** l'inventario di quale indirizzo IP è assegnato a chi → [[02-indirizzi-maschere|Networking 02]].

**inet_aton:** la funzione della libreria C che trasforma il testo di un indirizzo IPv4 in numero; le forme che accetta sono in `man 3 inet_aton` → [[02-indirizzi-maschere|Networking 02]].

**Indirizzo secondario:** un altro indirizzo nella stessa rete di uno che la scheda ha già; `secondary` in `ip addr`. Il vecchio equivalente di `ifconfig` era l'alias `enp0s9:1` → [[02-indirizzi-maschere|Networking 02]].

**Indirizzo di origine (source address):** l'indirizzo del mittente scritto nel pacchetto; lo sceglie il kernel, con il `src` della rotta, o il programma, come `ping -I` → [[02-indirizzi-maschere|Networking 02]].

**Notazione decimale puntata (dotted-decimal notation):** quattro numeri decimali separati da punti, uno per byte: solo un modo di scrivere un indirizzo IPv4 di 32 bit → [[02-indirizzi-maschere|Networking 02]].

**VIP (virtual IP):** «IP virtuale», un indirizzo di servizio che passa da un server all'altro quando il primo si guasta; sulla scheda è un indirizzo in più → [[02-indirizzi-maschere|Networking 02]].

**Modello (template):** una configurazione scritta una volta e copiata su molte macchine, spesso da uno strumento di automazione come Ansible; ogni valore va bene dove è nato, non per forza altrove → [[02-indirizzi-maschere|Networking 02]].

**Segnalazione (ticket):** la richiesta d'aiuto registrata; la prima cosa da scriverci è cosa distingue chi funziona da chi no → [[02-indirizzi-maschere|Networking 02]].

**Annuncio ARP (gratuitous ARP):** una richiesta ARP che una macchina manda per il proprio indirizzo («chi ha `.20`? lo dice `.20`»), senza aspettarsi risposta, quando attiva un indirizzo: chi la riceve aggiorna la voce che ha già in tabella, anche se sta ancora aspettando una risposta, ma di solito non ne crea una nuova → [[02-indirizzi-maschere|Networking 02]].

**Router (instradatore):** la macchina che passa i pacchetti da una rete all'altra, con un indirizzo in ogni rete che collega; il nome viene da *route*, «strada» → [[03-il-router|Networking 03]].

**ifupdown:** il servizio di rete classico di Debian (1999): legge `/etc/network/interfaces`; `ifup` e `ifdown` accendono e spengono una scheda secondo la sua stanza → [[03-il-router|Networking 03]].

**Stanza (stanza):** in `/etc/network/interfaces`, il blocco che descrive una scheda: `iface <scheda> inet static` più le righe dell'indirizzo; `auto` la accende all'avvio → [[03-il-router|Networking 03]].

**Rinumerare (renumbering):** dare indirizzi nuovi a macchine che ne hanno già; il termine e i motivi sono nella RFC 2071 (1997) → [[03-il-router|Networking 03]].

**Rete interna (internal network, intnet):** in VirtualBox, uno switch virtuale identificato da un nome; due nomi diversi sono due switch diversi. Si sceglie con `--intnet<N>` di `modifyvm` → [[03-il-router|Networking 03]].

**Gateway predefinito (default gateway):** il router a cui va tutto ciò per cui non c'è una rotta più precisa; in `ip route` è la riga `default`, cioè `0.0.0.0/0` → [[03-il-router|Networking 03]].

**Consegna indiretta:** la trama va al MAC del gateway, ma il pacchetto dentro ha come destinazione l'indirizzo IP finale: l'IP dice dove arrivare, il MAC a chi passarlo adesso → [[03-il-router|Networking 03]].

**Salto (hop):** ogni passaggio da un router al successivo lungo la strada di un pacchetto → [[03-il-router|Networking 03]].

**Modello debole (weak end system model):** una macchina accetta e risponde per tutti i suoi indirizzi da qualsiasi scheda; è il comportamento di Linux. Il modello forte accetta un indirizzo solo dalla sua scheda (RFC 1122, §3.3.4.2) → [[03-il-router|Networking 03]].

**Inoltro (IP forwarding):** passare a un'altra rete un pacchetto che non è per sé; su Linux lo accende `net.ipv4.ip_forward = 1`. Senza, il pacchetto viene scartato e sale `IpInAddrErrors` → [[03-il-router|Networking 03]].

**sysctl (system control):** il comando che legge e scrive i parametri del kernel (`/proc/sys`) a macchina accesa; i file di `/etc/sysctl.d/` li rimettono a ogni avvio → [[03-il-router|Networking 03]].

**TTL (Time To Live):** un byte dell'intestazione IP che ogni router diminuisce di 1; a 0 il pacchetto viene buttato e il router manda un *Time Exceeded*. Nato come secondi (RFC 791), conta i salti → [[03-il-router|Networking 03]].

**Time Exceeded (tempo scaduto):** il messaggio ICMP di tipo 11 che il router manda all'origine quando porta il TTL a 0; `ping` lo stampa come `Time to live exceeded` → [[03-il-router|Networking 03]].

**Destination Unreachable (destinazione irraggiungibile):** il messaggio ICMP di tipo 3; con il codice 1, *host unreachable*, lo scrive chi doveva mandare la trama sull'ultimo cavo e non ha avuto risposta all'ARP: la macchina stessa o un router a metà strada → [[03-il-router|Networking 03]].

**traceroute:** manda sonde con TTL 1, 2, 3… e raccoglie i *Time Exceeded* dei router: mostra la strada di andata. Su Linux le sonde sono UDP verso le porte dalla 33434 in su; `!X` vuol dire «proibito dall'amministratore», un firewall → [[03-il-router|Networking 03]].

**Sonda (probe):** un pacchetto mandato solo per vedere chi risponde, come quelli di `traceroute` → [[03-il-router|Networking 03]].

**Limite dei messaggi ICMP (ICMP rate limit):** il kernel non manda tutti i messaggi ICMP d'errore che dovrebbe: verso la stessa destinazione ne lascia partire pochi di fila, poi uno ogni `net.ipv4.icmp_ratelimit` millisecondi. Per questo non ogni sonda di `traceroute` ha risposta → [[03-il-router|Networking 03]].

**Finestra di manutenzione (maintenance window):** l'intervallo concordato in cui si possono toccare i sistemi → [[03-il-router|Networking 03]].

**Percorso di ritorno (return path):** la strada delle risposte; la decide la tabella di instradamento di chi risponde, non quella di chi ha chiesto → [[03-il-router|Networking 03]].

**Indirizzo privato (private address):** un indirizzo dei blocchi riservati alle reti interne dalla RFC 1918 (1996): `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`. Su internet nessun router li instrada → [[04-il-nat|Networking 04]].

**Indirizzo pubblico:** un indirizzo unico al mondo, assegnato a chi lo usa; è quello con cui una rete privata esce, dopo il NAT → [[04-il-nat|Networking 04]].

**NAT (Network Address Translation):** il router cambia gli indirizzi nell'intestazione dei pacchetti che passano e si annota la traduzione, per rifarla al contrario sulle risposte (RFC 3022) → [[04-il-nat|Networking 04]].

**SNAT (source NAT):** il NAT che cambia l'indirizzo d'origine, per far uscire una rete privata con l'indirizzo del router → [[04-il-nat|Networking 04]].

**masquerade (mascheramento):** uno SNAT che usa l'indirizzo che la scheda d'uscita ha in quel momento; il nome viene da *IP Masquerade* di Linux 2.0. In nftables: `oifname "enp0s3" masquerade` → [[04-il-nat|Networking 04]].

**netfilter:** i punti del kernel Linux da cui passa ogni pacchetto (*hook*), a cui si appendono filtri, NAT e tracciamento delle connessioni → [[04-il-nat|Networking 04]].

**nftables (nft):** il linguaggio delle regole di netfilter, dal 2014 (Linux 3.13), con il comando `nft`; ha preso il posto di iptables → [[04-il-nat|Networking 04]].

**Tabella, catena e regola (table, chain, rule):** in nftables la tabella raccoglie le catene di una famiglia (`ip`, `inet`…); la catena è agganciata a un hook con un tipo e una priorità; la regola è una condizione e un'azione → [[04-il-nat|Networking 04]].

**postrouting:** l'hook di netfilter dopo la decisione d'instradamento, l'ultimo prima che il pacchetto esca: lì si fa lo SNAT, quando rotte e filtri hanno già visto l'origine vera → [[04-il-nat|Networking 04]].

**conntrack (connection tracking):** la parte di netfilter che registra ogni flusso con due tuple, il pacchetto com'è partito e la risposta attesa; il NAT si appoggia a lei. Il comando `conntrack -L` la elenca → [[04-il-nat|Networking 04]].

**Tupla (tuple):** ciò che identifica un flusso: protocollo, indirizzi e porte (per ICMP tipo, codice e `id`) → [[04-il-nat|Networking 04]].

**Porta effimera (ephemeral port):** la porta d'origine che il client prende per una connessione e lascia quando finisce; su Linux nell'intervallo `net.ipv4.ip_local_port_range`, di serie 32768-60999 → [[04-il-nat|Networking 04]].

**NAPT (Network Address Port Translation), PAT:** il NAT che traduce anche le porte, per esempio quando due macchine dietro lo stesso indirizzo usano la stessa porta d'origine (RFC 3022) → [[04-il-nat|Networking 04]].

**TIME_WAIT:** lo stato in cui resta una connessione TCP chiusa, perché eventuali pacchetti in ritardo non finiscano in una connessione nuova; in conntrack dura 120 secondi → [[04-il-nat|Networking 04]].

**flush ruleset:** l'istruzione di nftables che toglie tutte le regole; in testa a `/etc/nftables.conf` fa sì che rileggere il file non le raddoppi → [[04-il-nat|Networking 04]].

**Deriva della configurazione (configuration drift):** la distanza fra ciò che è scritto nei documenti e ciò che gira davvero sulle macchine → [[04-il-nat|Networking 04]].

**Mirror:** un server che tiene una copia dei pacchetti di una distribuzione; un server deve raggiungerne uno per aggiornarsi → [[04-il-nat|Networking 04]].

**awk:** linguaggio di *pattern scanning and processing*, dalle iniziali di Aho, Weinberger e Kernighan (Bell Labs, 1977); legge l'input un record alla volta ed esegue il programma su ciascuno → [[lezione-awk|Lezione — awk]].

**Record:** in awk, l'unità letta a ogni giro del ciclo; di default una riga (`RS = "\n"`); tutto il record è `$0` → [[lezione-awk|Lezione — awk]].

**Campo (field):** in awk, un pezzo del record, `$1` … `$NF`, separato secondo `FS`. Non va confuso con un argomento → [[lezione-awk|Lezione — awk]].

**Argomento:** parola passata a un comando sulla riga di comando (per `awk`: il programma e i file); in awk stanno in `ARGV`, contati da `ARGC`. Non è un campo → [[parametri-posizionali|Parametri posizionali]].

**FS / OFS / RS / ORS:** separatore di campo e di record, in entrata (*Field/Record Separator*) e in uscita (*Output …*) → [[lezione-awk|Lezione — awk]].

**NF (Number of Fields):** quanti campi ha il record corrente; `$NF` è l'ultimo campo → [[lezione-awk|Lezione — awk]].

**Occorrenza:** ogni punto di un testo in cui compare ciò che si cerca. Non «ricorrenza», che è il ripetersi nel tempo → [[lezione-awk|Lezione — awk]].

**Costante regex (regexp constant):** in awk, una regex scritta fra barre, `/…/`; da sola come condizione vale `$0 ~ /…/` → [[lezione-awk|Lezione — awk]].

**Condizione (pattern) e azione (action):** in awk, le due metà di una regola, `condizione { azione }`; senza condizione l'azione gira su ogni record, senza azione vale `{ print }` → [[lezione-awk|Lezione — awk]].

**`~` e `!~`:** in awk, operatori di corrispondenza (*match*): vero se la stringa contiene (o non contiene) un'occorrenza della regex → [[lezione-awk|Lezione — awk]].

**Shebang:** la prima riga `#!interprete` di uno script (*sharp* + *bang*); il kernel lancia `interprete percorso-script argomenti`. Per awk serve `#!/usr/bin/awk -f` → [[lezione-awk|Lezione — awk]].

**Condizione di intervallo (range pattern):** in awk, due condizioni separate da una virgola, `inizio, fine`: l'azione gira dal record in cui `inizio` è vera fino a quello in cui `fine` è vera → [[manipolare-testo|Manipolare testo]].

**`BEGIN` / `END`:** in awk, condizioni speciali: l'azione gira una volta prima di leggere l'input o dopo l'ultimo record → [[lezione-awk|Lezione — awk]].

**NR / FNR:** in awk, record letti finora in tutto (*Number of Records*) e nel file corrente (*File NR*) → [[lezione-awk|Lezione — awk]].

**Opzione, flag e argomento di un'opzione:** un'opzione modifica il comportamento di un comando (`-F`, `-n`); un *flag* è un'opzione senza valore, acceso o spento; `-F` invece vuole un argomento (il separatore) → [[lezione-awk|Lezione — awk]].

**Job / job control:** un *job* è un comando, una pipeline o una subshell lanciati e seguiti dalla shell. Il *job control* (modalità *monitor*, `set -m`) li numera e stampa `[n] PID` al lancio e `Exit n`/`Done` alla fine; è attivo solo nella shell interattiva → [[gestione-processi|Gestione dei processi]].

**`wait`:** builtin che blocca la shell finché i figli in background non sono terminati → [[gestione-processi|Gestione dei processi]].

**Subshell:** processo figlio della shell che esegue un gruppo di comandi tra `( … )`; ha variabili sue e il job control spento → [[gestione-processi|Gestione dei processi]].

---

↑ [[00-home|Home]]

**DHCP (Dynamic Host Configuration Protocol):** protocollo con cui una macchina riceve indirizzo, maschera, gateway e DNS da un server (Discover, Offer, Request, Ack) → [[dhcp|DHCP]].

**DORA:** la sigla dei quattro messaggi del DHCP, *Discover*, *Offer*, *Request*, *Ack*. Discover e Request vanno a tutti; Offer e Ack di solito solo al client → [[05-dhcp|Networking 05]].

**BOOTP (Bootstrap Protocol):** il protocollo del 1985 da cui discende il DHCP, fatto per macchine senza disco; il formato dei messaggi è ancora il suo, e `tcpdump` scrive `BOOTP/DHCP` → [[05-dhcp|Networking 05]].

**dnsmasq:** un programma piccolo che fa da server DHCP e DNS per una rete; su Debian si configura con file in `/etc/dnsmasq.d/` → [[05-dhcp|Networking 05]].

**Intervallo DHCP (range, pool; *scope* su Windows Server):** gli indirizzi che il server può dare a chi si presenta; le prenotazioni possono starne fuori → [[05-dhcp|Networking 05]].

**Opzione DHCP:** una delle cose che il server consegna insieme all'indirizzo, ognuna con un numero: 1 la maschera, 3 il gateway, 6 il DNS, 51 la durata del lease → [[05-dhcp|Networking 05]].

**Lease:** in DHCP, la concessione di un indirizzo per una durata limitata, che il client rinnova → [[dhcp|DHCP]].

**T1 e T2:** i due orari dentro un lease, di norma a metà e ai sette ottavi. A T1 (*renewing*, rinnovo) il client scrive al suo server; a T2 (*rebinding*, riaggancio) a chiunque → [[05-dhcp|Networking 05]].

**DHCPRELEASE:** il client restituisce l'indirizzo prima della scadenza, di solito quando si spegne; il server cancella il lease → [[05-dhcp|Networking 05]].

**DHCPNAK (negative acknowledgment):** il server rifiuta l'indirizzo che il client chiede; il client ricomincia dal Discover → [[05-dhcp|Networking 05]].

**Server DHCP abusivo (rogue DHCP server):** un server DHCP acceso sulla rete sbagliata, di solito un router di casa collegato a una presa d'ufficio: distribuisce indirizzi e gateway suoi → [[05-dhcp|Networking 05]].

**DHCP relay:** il servizio con cui un router porta le richieste DHCP di una rete a un server che sta in un'altra; serve perché i broadcast non passano i router → [[05-dhcp|Networking 05]].

**Indirizzo link-local (IPv4), APIPA:** un indirizzo di `169.254.0.0/16` che una macchina si dà da sola quando nessun server DHCP risponde (RFC 3927); APIPA (*Automatic Private IP Addressing*) è il nome di Windows → [[05-dhcp|Networking 05]].

**Client identifier (DUID):** in DHCP, l'identificativo con cui il server riconosce un client; lo genera il programma client DHCP, spesso salvato su disco (DUID), e cambia se si reinstalla il sistema. Non è il MAC → [[dhcp|DHCP]].

**DUID e IAID:** le due parti di un client identifier che comincia con `ff`: il DUID (*DHCP Unique Identifier*) dice quale macchina, l'IAID (*Identity Association Identifier*) quale delle sue schede → [[dhcp|DHCP]].

**`machine-id`:** 32 cifre esadecimali in `/etc/machine-id` che identificano un sistema installato. Un clone se lo porta dietro, e va rigenerato: systemd-networkd ne ricava il DUID → [[clonazione-vm-cloud-init|Clonazione VM e cloud-init]].

**Chiave dell'host (host key):** la coppia di chiavi con cui `sshd` dimostra al client di essere quella macchina; sta in `/etc/ssh/ssh_host_*` e ogni macchina deve avere la sua → [[clonazione-vm-cloud-init|Clonazione VM e cloud-init]].

**D-Bus (Desktop Bus):** il canale con cui i programmi di una macchina si parlano; aveva un suo identificativo della macchina prima di `machine-id` → [[05-dhcp|Networking 05]].

**Impronta (fingerprint):** l'hash di una chiave pubblica, abbastanza corto da confrontarlo a occhio; per le chiavi SSH lo stampa `ssh-keygen -lf` → [[05-dhcp|Networking 05]].

**Immagine da copiare (golden image):** un disco preparato una volta e copiato su molte macchine; prima della copia si toglie ciò che deve essere unico, come `machine-id` e chiavi dell'host → [[05-dhcp|Networking 05]].

**Prenotazione DHCP (reservation):** il server dà sempre lo stesso indirizzo a un client riconosciuto (in VirtualBox, dal MAC). Non è un indirizzo statico, che sta nella configurazione della macchina → [[dhcp|DHCP]].

**Raggio d'azione (blast radius):** quante macchine o persone tocca un errore; quello di un router è tutta la rete che ci passa → [[05-dhcp|Networking 05]].

**DNS (Domain Name System):** la base di dati, divisa fra molti server, che lega i nomi agli indirizzi (RFC 1034 e 1035, 1987); ha preso il posto del file unico `HOSTS.TXT` → [[dns|DNS]].

**Risolvere un nome, risolutore (resolver):** trovare l'indirizzo che corrisponde a un nome; il risolutore è il programma o la libreria che lo fa per te → [[06-dns|Networking 06]].

**NSS (Name Service Switch):** «commutatore dei servizi di nomi»: la libreria C legge in `/etc/nsswitch.conf` a quali fonti chiedere utenti e nomi di macchine, e in che ordine; `getent` interroga le stesse fonti, `dig` no → [[nss-utenti|Da dove vengono gli utenti]].

**Risolutore stub (*stub*, «moncone»):** quello di una macchina normale: non cerca da sé, passa la domanda a un server; su Arch è `systemd-resolved`, in ascolto su `127.0.0.53` → [[06-dns|Networking 06]].

**Risolutore ricorsivo (recursive resolver):** il server che fa la ricerca intera al posto di chi chiede, partendo dalla radice; `1.1.1.1` è uno di questi → [[06-dns|Networking 06]].

**Server DNS autorevole (authoritative):** risponde con dati suoi, non riferiti da altri; in `dig` è il flag `aa` → [[06-dns|Networking 06]].

**Inoltro DNS (forwarding):** un server passa a un altro le domande sui nomi che non sono suoi; in `dnsmasq` è la riga `server=`. Non è l'inoltro dei pacchetti di un router → [[06-dns|Networking 06]].

**Record DNS:** una riga dei dati del DNS: nome, TTL, tipo e valore. A dà l'indirizzo IPv4 di un nome, AAAA quello IPv6 → [[dns|DNS]].

**PTR (pointer):** il record che va al contrario, da un indirizzo al nome; è scritto a parte, e può mancare anche se il nome si risolve → [[06-dns|Networking 06]].

**CNAME (canonical name):** il record che dice «questo nome è un altro nome per quello»; dà a un servizio un nome diverso da quello della macchina che lo ospita → [[06-dns|Networking 06]].

**TTL di un record DNS:** per quanti secondi chi riceve la risposta può tenerla in cache; lo decide chi ha i dati. Con il TTL di un pacchetto IP ha in comune solo il nome → [[06-dns|Networking 06]].

**NXDOMAIN (non-existent domain):** lo stato di una risposta DNS che dice «quel nome non esiste»; vale per chi ha risposto, quindi conta a chi è stato chiesto → [[06-dns|Networking 06]].

**SERVFAIL (server failure):** lo stato di una risposta DNS che dice «non sono riuscito a saperlo»; il nome può esistere → [[06-dns|Networking 06]].

**Cache negativa (negative caching):** tenere in cache anche un «non esiste»; la durata sta nel record SOA del dominio (RFC 2308) → [[dns|DNS]].

**`/etc/resolv.conf` (resolver configuration):** il file in cui la libreria C legge a quale server DNS chiedere (`nameserver`); di solito lo scrive il programma che configura la rete, e una modifica a mano sparisce → [[06-dns|Networking 06]].

**`.internal`:** il suffisso riservato dall'ICANN nel 2024 alle reti private; su internet non esisterà mai. `.local` invece è di mDNS → [[06-dns|Networking 06]].

**mDNS (multicast DNS):** i nomi in `.local` che le macchine si annunciano da sole sul cavo, senza un server (RFC 6762) → [[06-dns|Networking 06]].

**Migrazione, disservizio (downtime):** spostare un servizio mentre qualcuno lo usa; il tempo in cui, nel frattempo, non risponde → [[06-dns|Networking 06]].

**Propagazione (propagation):** l'attesa dopo aver cambiato un record DNS; nessuno spedisce il record nuovo, sono le copie vecchie che scadono → [[06-dns|Networking 06]].

**Monitoraggio (monitoring):** le prove che si ripetono da sole e avvisano quando falliscono → [[06-dns|Networking 06]].

**Falso allarme (false positive):** un controllo è rosso e il servizio funziona; qualcosa di diverso da ciò che il controllo dice può essere rotto davvero → [[06-dns|Networking 06]].

**Porta (port):** un numero da 1 a 65535 scritto in ogni pacchetto TCP o UDP: l'indirizzo trova la macchina, la porta il programma. Le porte TCP e quelle UDP sono separate → [[07-porte-tcp-udp|Networking 07]].

**Porte di sistema, o note (well-known ports):** da 0 a 1023, per i servizi che tutti devono trovare; su Linux per ascoltarci serve un permesso da root. Da 1024 a 49151 sono registrate, da 49152 effimere (RFC 6335) → [[07-porte-tcp-udp|Networking 07]].

**TCP (Transmission Control Protocol):** il protocollo che apre una connessione, numera i byte e rimanda quelli persi (RFC 9293) → [[07-porte-tcp-udp|Networking 07]].

**UDP (User Datagram Protocol):** il protocollo che manda un datagramma e non tiene il conto di niente: né apertura, né conferma, né ritrasmissione (RFC 768) → [[07-porte-tcp-udp|Networking 07]].

**Datagramma (datagram):** un messaggio che sta in piedi da solo, senza una connessione a cui appartenere → [[07-porte-tcp-udp|Networking 07]].

**Socket in ascolto (listening):** la «presa» con cui un programma ha chiesto al kernel le connessioni dirette a un indirizzo e a una porta; si legge con `ss -tlnp` → [[07-porte-tcp-udp|Networking 07]].

**Fila delle connessioni (backlog):** le connessioni che il kernel ha già aperto e il programma non ha ancora preso; in `ss`, sulla riga di un socket in ascolto, `Recv-Q` le conta e `Send-Q` è il limite → [[07-porte-tcp-udp|Networking 07]].

**`bind`:** la chiamata con cui un programma sceglie l'indirizzo e la porta su cui ascoltare; `0.0.0.0` vuol dire tutti gli indirizzi IPv4 della macchina. Se quell'indirizzo con quella porta è già preso: `Address already in use` → [[07-porte-tcp-udp|Networking 07]].

**Stretta di mano a tre (three-way handshake):** l'apertura di una connessione TCP: `SYN`, `SYN` con `ACK`, `ACK`. La fanno i due kernel, prima che il programma lo sappia → [[07-porte-tcp-udp|Networking 07]].

**`SYN`, `ACK`, `FIN`, `RST`:** i segnali di TCP: *synchronize* apre, *acknowledge* conferma, *finish* chiude la propria metà, *reset* dice che la connessione non esiste → [[07-porte-tcp-udp|Networking 07]].

**Connessione rifiutata (connection refused, `ECONNREFUSED`):** la macchina ha risposto con un `RST`: la rete funziona, e su quell'indirizzo e quella porta non ascolta nessuno → [[07-porte-tcp-udp|Networking 07]].

**Connessione scaduta (timed out):** non è arrivata nessuna risposta entro il tempo massimo di attesa del client (*timeout*); non dice né dove né perché → [[07-porte-tcp-udp|Networking 07]].

**Ritrasmissione (retransmission):** TCP rimanda ciò di cui non riceve conferma; un `SYN` ripetuto nella cattura vuol dire che la risposta non torna → [[07-porte-tcp-udp|Networking 07]].

**Porta aperta, chiusa, filtrata:** i tre stati di uno scanner: qualcuno ascolta; la macchina risponde e non ascolta nessuno; qualcosa in mezzo impedisce di saperlo → [[07-porte-tcp-udp|Networking 07]].

**`port unreachable` (porta irraggiungibile):** il messaggio ICMP di tipo 3 e codice 3 con cui il kernel risponde a un datagramma UDP per una porta senza nessuno in ascolto → [[07-porte-tcp-udp|Networking 07]].

**`admin prohibited` (proibito dall'amministratore):** il codice di un ICMP di tipo 3 mandato da un firewall che rifiuta; il client lo racconta come `No route to host` → [[07-porte-tcp-udp|Networking 07]].

**netcat, `nc`, `ncat`:** «`cat` attraverso la rete»: apre una connessione e lascia scrivere e leggere. Ne esistono più versioni, con opzioni e messaggi diversi; `ncat` è quella del progetto Nmap → [[07-porte-tcp-udp|Networking 07]].

**Firewall («parete tagliafuoco»):** il programma che decide quali pacchetti entrano, escono o attraversano una macchina; su Rocky è `firewalld` → [[07-porte-tcp-udp|Networking 07]].

**Rotta `blackhole` («buco nero»):** una riga della tabella di instradamento che fa buttare in silenzio i pacchetti per quella destinazione → [[07-porte-tcp-udp|Networking 07]].

**Unità (unit) e `daemon-reload`:** il file che descrive un servizio a systemd, e il comando che glielo fa rileggere: senza, `restart` usa la versione che ha in memoria → [[07-porte-tcp-udp|Networking 07]].

**Demone (daemon):** un programma che gira senza terminale, in attesa di qualcosa da fare → [[07-porte-tcp-udp|Networking 07]].

**Regressione (regression):** una cosa che funzionava e ha smesso dopo una modifica → [[07-porte-tcp-udp|Networking 07]].

**Flusso (flow):** i pacchetti di una stessa conversazione, riconosciuti da protocollo, indirizzi e porte dei due lati; per una regola la porta di partenza di solito non conta, perché la sceglie il client → [[08-firewall|Networking 08]].

**Hook («gancio»):** uno dei punti di netfilter a cui si appende una catena: `prerouting`, `input`, `forward`, `output`, `postrouting` → [[08-firewall|Networking 08]].

**`input`, `forward`, `output`:** le catene per i pacchetti destinati alla macchina, per quelli che la attraversano e per quelli che genera lei. Un pacchetto non passa mai sia da `input` sia da `forward` → [[08-firewall|Networking 08]].

**Priorità (nftables):** il numero che ordina le catene sullo stesso hook: si legge prima quella con il numero più basso; `filter` vale 0 → [[08-firewall|Networking 08]].

**Verdetto (verdict):** la decisione di una regola: `accept` chiude solo la catena in cui sta, `drop` e `reject` chiudono tutto. `counter` e `log` non sono verdetti → [[08-firewall|Networking 08]].

**Policy:** il verdetto di chi arriva in fondo a una catena senza averne incontrato un altro; se non si scrive è `accept` → [[08-firewall|Networking 08]].

**Default deny («di partenza, no»):** scartare tutto e scrivere solo ciò che è permesso; il contrario lascia aperto ogni servizio che nascerà domani → [[08-firewall|Networking 08]].

**Firewall con stato (stateful):** un firewall che ricorda le conversazioni, con conntrack: giudica chi le comincia e lascia passare il resto → [[08-firewall|Networking 08]].

**`ct state`:** lo stato di un pacchetto secondo conntrack: `new` il primo di una conversazione, `established` uno di una che ha già avuto risposta, `related` uno legato a una che c'è (un errore ICMP), `invalid` uno che non appartiene a niente → [[08-firewall|Networking 08]].

**`drop` e `reject`:** i due modi di scartare: in silenzio, e il client scade; con un errore a chi ha mandato, e il client lo legge subito → [[08-firewall|Networking 08]].

**Ritorno automatico (rollback a tempo):** prima di cambiare le regole di una macchina lontana, un timer che rimette quelle di prima; si ferma solo dopo aver provato che si entra ancora → [[08-firewall|Networking 08]].

**`systemd-run`:** crea al volo un servizio o un timer di systemd senza scriverne il file; al riavvio non c'è più → [[08-firewall|Networking 08]].

**Handle («maniglia»):** il numero con cui nftables chiama una regola; lo mostra `nft -a` e serve per toglierla → [[08-firewall|Networking 08]].

**Traccia (trace):** il racconto del kernel sulla strada di un pacchetto segnato con `meta nftrace set 1`: ogni catena, ogni regola, il verdetto; si legge con `nft monitor trace` → [[08-firewall|Networking 08]].

**Runtime e permanent (firewalld):** la configurazione in funzione e quella su disco. Senza `--permanent` una modifica vale subito e sparisce con `--reload` o al riavvio; con `--permanent` vale solo dopo `--reload` → [[08-firewall|Networking 08]].

**IPv6 (Internet Protocol, versione 6):** la versione di IP con indirizzi di 128 bit, pensata quando si è visto che i 32 di IPv4 non bastavano (1995; oggi RFC 8200). Gira sulle stesse schede accanto a IPv4, e su Linux è acceso di serie → [[ipv6|IPv6]].

**Doppia pila (dual stack):** una macchina che parla IPv4 e IPv6 insieme, con indirizzi, rotte e regole separate per i due → [[10-ipv6|Networking 10]].

**Forma abbreviata di un indirizzo IPv6:** otto gruppi di quattro cifre esadecimali; in ogni gruppo si tolgono gli zeri davanti, e la fila più lunga di gruppi a zero diventa `::`, una volta sola (RFC 5952) → [[10-ipv6|Networking 10]].

**Indirizzo link-local (IPv6):** un indirizzo di `fe80::/10` che ogni scheda si dà da sola, sempre, appena si accende; vale solo su quel cavo e nessun router lo inoltra. In IPv4 il link-local è un ripiego, qui è la regola → [[10-ipv6|Networking 10]].

**Zona di un indirizzo (zone index, *scope id*):** la scheda scritta dopo `%` in un link-local, `fe80::1%enp0s9`; serve perché `fe80::/64` c'è su ogni scheda e da solo non dice da quale uscire (RFC 4007). Non ha a che fare con le zone di `firewalld` → [[10-ipv6|Networking 10]].

**Identificativo di interfaccia (interface identifier):** la seconda metà di un indirizzo IPv6, 64 bit, che distingue una scheda dalle altre dello stesso cavo; la prima metà è il prefisso → [[10-ipv6|Networking 10]].

**EUI-64 (Extended Unique Identifier, 64 bit):** il modo di ricavare l'identificativo di interfaccia dal MAC: `ff:fe` in mezzo e il settimo bit rovesciato, quindi `08:00:27:00:0a:03` diventa `a00:27ff:fe00:a03` (RFC 4291) → [[10-ipv6|Networking 10]].

**Identificativo stabile e opaco (stable privacy):** un identificativo di interfaccia calcolato da un segreto della macchina, dalla scheda e dal prefisso: sempre uguale sulla stessa rete, diverso su un'altra, e non mostra il MAC (RFC 7217). È ciò che fa NetworkManager → [[10-ipv6|Networking 10]].

**Indirizzo temporaneo (temporary address):** un indirizzo IPv6 a caso, in più, che cambia ogni giorno e si usa per le connessioni in uscita, così un sito non riconosce lo stesso portatile nel tempo (RFC 8981); in `ip addr` è `temporary` → [[10-ipv6|Networking 10]].

**Indirizzo ULA (Unique Local Address):** un indirizzo di `fd00::/8` per le reti interne, che su internet nessuno instrada; i 40 bit dopo `fd` si tirano a sorte, così due reti che un giorno si uniscono non hanno lo stesso prefisso (RFC 4193) → [[10-ipv6|Networking 10]].

**Indirizzo globale (global unicast):** un indirizzo IPv6 unico al mondo e raggiungibile da internet; oggi sono quelli di `2000::/3`. Negli esempi si usa `2001:db8::/32`, riservato alla documentazione (RFC 3849) → [[10-ipv6|Networking 10]].

**Multicast («a molti»):** un pacchetto per chi si è iscritto a un gruppo, invece che per tutti. In IPv6 prende il posto del broadcast, che non esiste più: `ff02::1` sono tutti quelli sul cavo, `ff02::2` i router → [[10-ipv6|Networking 10]].

**ICMPv6:** i messaggi di servizio di IPv6 (RFC 4443). Oltre a ping ed errori porta la scoperta dei vicini e gli annunci dei router: un firewall che lo scarta tutto spegne IPv6 → [[10-ipv6|Networking 10]].

**NDP (Neighbor Discovery Protocol), scoperta dei vicini:** i messaggi ICMPv6 con cui una macchina trova i vicini e i router del suo cavo; prende il posto di ARP (RFC 4861) → [[10-ipv6|Networking 10]].

**Neighbor Solicitation e Neighbor Advertisement:** «chi ha questo indirizzo?» e «ce l'ho io, il mio MAC è questo»: la richiesta e la risposta di NDP, tipi 135 e 136. La richiesta va al gruppo multicast di quell'indirizzo, non a tutti → [[10-ipv6|Networking 10]].

**Annuncio del router (Router Advertisement, RA):** il messaggio con cui un router dice ai vicini «sono qui, questo è il prefisso, questa la durata»; tipo 134. Lo manda ogni tanto a tutti, e subito a chi lo chiede con una Router Solicitation, tipo 133 → [[10-ipv6|Networking 10]].

**SLAAC (Stateless Address Autoconfiguration):** «configurazione automatica senza stato»: la macchina si costruisce l'indirizzo da sola, con il prefisso dell'annuncio e il suo identificativo di interfaccia. «Senza stato» perché nessun server tiene l'elenco di chi ha preso che cosa (RFC 4862) → [[10-ipv6|Networking 10]].

**Durata valida e durata preferita (valid, preferred lifetime):** per quanto un indirizzo ricevuto da un annuncio esiste, e per quanto si usa per le connessioni nuove; fra le due scadenze è `deprecated`. Ogni annuncio le fa ripartire → [[10-ipv6|Networking 10]].

**DAD (Duplicate Address Detection):** il controllo che una macchina fa prima di usare un indirizzo IPv6: chiede chi ce l'ha e aspetta che non risponda nessuno. Nel frattempo l'indirizzo è `tentative`; se è doppio, `dadfailed` → [[10-ipv6|Networking 10]].

**DHCPv6:** il DHCP di IPv6: dà indirizzi da un elenco, con il registro di chi li ha, o solo il DNS. Non dà il gateway: quello viene sempre dall'annuncio del router (RFC 9915) → [[10-ipv6|Networking 10]].

**Annuncio abusivo (rogue RA), RA Guard:** un router, o un portatile che condivide la connessione, che si annuncia sulla rete sbagliata: è il gemello del server DHCP abusivo. RA Guard è la funzione degli switch che lascia passare gli annunci solo dalla porta del router (RFC 6105) → [[10-ipv6|Networking 10]].

**RTC (Real-Time Clock):** l'orologio della scheda madre, a batteria; se la batteria è scarica la data torna a quella del firmware → [[orologio-firme-certificati|Orologio, firme e certificati]].

**NTP (Network Time Protocol):** protocollo per prendere l'ora esatta da un server in rete; sulla live di Arch lo accende `timedatectl set-ntp true` → [[orologio-firme-certificati|Orologio, firme e certificati]].

**Periodo di validità (Not Before / Not After):** le due date fra cui un certificato X.509 è valido; fuori dalla finestra il TLS lo rifiuta → [[orologio-firme-certificati|Orologio, firme e certificati]].

**Regex (espressione regolare):** una descrizione di un insieme di stringhe; `grep` stampa le righe che ne contengono un pezzo. Non è un glob: `*` ripete il pezzo prima, `.` è un carattere qualsiasi → [[regex|Espressioni regolari]].

**BRE / ERE:** *Basic* ed *Extended Regular Expressions*; in ERE (`grep -E`) `+ ? {} | ()` sono operatori senza barra. `egrep` è il vecchio nome di `grep -E` → [[regex|Espressioni regolari]].

**Quantificatore:** in una regex, il simbolo che dice quante volte si ripete il pezzo prima (`*`, `+`, `?`, `{m,n}`) → [[regex|Espressioni regolari]].

**Avido (greedy):** un quantificatore che, fra le ripetizioni ammesse, ne prende il maggior numero possibile → [[regex|Espressioni regolari]].

**Classe di caratteri:** `[…]`, un solo carattere fra quelli elencati; `[^…]` uno qualsiasi tranne quelli → [[regex|Espressioni regolari]].

**Àncora:** in una regex, un simbolo che indica una posizione e non un carattere: `^` inizio riga, `$` fine riga → [[regex|Espressioni regolari]].

**Ottetto:** gruppo di 8 bit, da 0 a 255; un indirizzo IPv4 ne ha quattro → [[ip-addr|ip addr]].

**Dotted decimal notation (notazione decimale puntata):** il modo di scrivere un indirizzo IPv4, con i quattro ottetti in decimale separati da punti → [[ip-addr|ip addr]].

**Concatenazione:** in una regex, pezzi affiancati: il primo e subito dopo il secondo (AND in ordine) → [[regex|Espressioni regolari]].

**Alternativa:** in una regex, `|`: il pezzo a sinistra oppure quello a destra (OR). Ha la precedenza più bassa, quindi spesso serve fra tonde → [[regex|Espressioni regolari]].

**Classe POSIX:** classe di caratteri con un nome, come `[[:space:]]` (spazi e tab) o `[[:digit:]]` (cifre) → [[regex|Espressioni regolari]].

**Processo orfano:** processo il cui padre è terminato; il kernel lo affida a un altro processo, di solito `systemd` (PID 1), e continua a girare → [[gestione-processi|Gestione dei processi]].

**Codice di uscita:** il numero che un comando restituisce alla shell: 0 successo, diverso da 0 fallimento. Non «status positivo»: i numeri positivi sono i fallimenti → [[02-decisioni|Scripting 02]].

**Account di sistema:** account di un servizio (`apache`, `sshd`), con UID sotto 1000 ma diverso da 0 e senza i privilegi di root → [[permessi|Permessi]].

**`enabled` / `active`:** `enabled`, systemd avvia il servizio a ogni avvio (`enable`); `active`, il servizio sta girando adesso (`start`) → [[laboratorio-installazione-arch-fisico|Installazione di Arch sul fisso]].

**Chiave privata / chiave pubblica:** in una firma, la privata firma e la conosce solo il proprietario, la pubblica verifica e può averla chiunque → [[laboratorio-installazione-arch-fisico|Installazione di Arch sul fisso]].

**Commit:** istantanea (*snapshot*) dei file tracciati, con autore, messaggio e riferimento al commit genitore → [[lezione-git-branch-merge|Git, branch e merge]].

**Branch:** puntatore mobile a un commit, l'ultimo del ramo → [[lezione-git-branch-merge|Git, branch e merge]].

**Antenato comune (*merge base*):** l'ultimo commit condiviso da due branch, terzo termine del merge a tre vie → [[lezione-git-branch-merge|Git, branch e merge]].

**Fast-forward:** merge che sposta solo in avanti il puntatore, senza creare commit → [[lezione-git-branch-merge|Git, branch e merge]].

**Superficie d'attacco:** tutto ciò che un attaccante può raggiungere, come i programmi in ascolto su una porta; si riduce fermando ciò che non serve e limitando chi raggiunge il resto → [[ss-porte|ss e porte]].

**Loopback (`lo`):** interfaccia di rete virtuale che riporta i dati alla macchina stessa, `127.0.0.1` in IPv4 e `::1` in IPv6; da fuori non è raggiungibile → [[ss-porte|ss e porte]].

**Zona (firewalld):** un insieme di regole applicato alle interfacce o agli indirizzi di origine che le sono assegnati, secondo la fiducia in quella rete; non contiene un singolo servizio → [[ss-porte|ss e porte]].

**Secure Boot:** controllo del firmware UEFI, che esegue un boot loader solo se la sua firma è verificata da una chiave pubblica che ha in memoria → [[firmware-bios-uefi|Firmware, BIOS e UEFI]].

**Ordine di avvio (boot order):** l'elenco dei dispositivi, o delle voci UEFI, che il firmware prova uno dopo l'altro; il *boot loader* è il programma che avvia dopo aver scelto → [[firmware-bios-uefi|Firmware, BIOS e UEFI]].

**Powerline:** coppia di adattatori che fa passare la rete ethernet sui fili della corrente, uno alla presa vicino al router e uno vicino alla macchina → [[laboratorio-installazione-arch-fisico|Installazione di Arch su un fisso]].

**Unborn branch (branch non ancora nato):** il branch indicato da `HEAD` prima del primo commit; il suo file in `refs/heads/` non esiste ancora → [[lezione-git-branch-merge|Lezione git]].

**Tree (albero):** oggetto di Git che elenca il contenuto di una cartella: nomi dei file e hash dei loro contenuti; ogni commit ne indica uno → [[lezione-git-branch-merge|Lezione git]].

**Blob:** oggetto di Git con il solo contenuto di un file, senza il nome; il suo nome è l'hash del contenuto → [[lezione-git-branch-merge|Lezione git]].

**Riferimento (*ref*) di Git:** file di testo in `.git/refs` con l'hash di un commit, come `refs/heads/main`; non è un oggetto: si chiama con un nome e il suo contenuto cambia → [[lezione-git-branch-merge|Lezione git]].

**HEAD:** file di Git che dice dove sono; di solito è un riferimento simbolico (*symbolic ref*), cioè contiene il nome del branch corrente → [[lezione-git-branch-merge|Lezione git]].

**Tag annotato:** quarto tipo di oggetto di Git, dopo blob, tree e commit: dà un nome fisso a un commit, con autore, data e messaggio → [[lezione-git-branch-merge|Lezione git]].

**Commit di merge:** commit con due (o più) genitori, creato quando si uniscono branch divergenti → [[lezione-git-branch-merge|Lezione git]].

**`ort`:** strategia di merge predefinita di Git, riscrittura di `recursive` (*Ostensibly Recursive's Twin*) → [[lezione-git-branch-merge|Lezione git]].

**Index (*staging area*, area di staging):** il file `.git/index`, con ogni percorso tracciato e l'hash del suo blob. Due nomi per la stessa cosa: `git add` lo aggiorna, `git commit` costruisce il commit da lì, non dalla working tree → [[git-remoti|Remoti in Git]].

**Stage (nell'`index`):** numero accanto a ogni file; 0 senza conflitto, 1 antenato, 2 branch corrente (*ours*), 3 branch che si unisce (*theirs*) → [[lezione-git-branch-merge|Lezione git]].

**Strategia di merge:** algoritmo con cui Git calcola il risultato di un merge, scelto con `-s`; diversa dall'opzione di strategia (`-X`), che ne modifica il comportamento → [[git-strategie-merge|Strategie di merge]].

**Ours / theirs:** nel merge, il lato del branch corrente e quello del branch che si unisce; dipendono da dove punta `HEAD` → [[git-strategie-merge|Strategie di merge]].

**Hunk:** blocco di righe vicine cambiate; il conflitto riguarda gli hunk, non il file intero → [[git-strategie-merge|Strategie di merge]].

**Riscrivere la storia:** ricreare un commit e tutti i suoi discendenti con hash nuovi; i commit originali non vengono modificati, perché gli oggetti sono immutabili → [[git-riscrivere-storia|Riscrivere la storia]].

**Antenati / discendenti di un commit:** gli antenati si raggiungono risalendo i `parent`; i discendenti sono i commit che risalendo arrivano a lui. Non «quelli sotto» e «quelli sopra», che dipende da come `git log` li stampa → [[git-riscrivere-storia|Riscrivere la storia]].

**Reflog (*reference log*):** registro in `.git/logs` degli spostamenti di `HEAD` e dei branch; finché una voce non scade, tiene raggiungibili i commit che cita → [[git-riscrivere-storia|Riscrivere la storia]].

**`refs/original/`:** riferimenti di riserva creati da `git filter-branch` con gli hash di prima; non sono branch, perché stanno fuori da `refs/heads/` → [[git-riscrivere-storia|Riscrivere la storia]].

**Garbage collection (`git gc`):** eliminazione degli oggetti che nessun riferimento e nessuna voce del reflog raggiunge più → [[git-riscrivere-storia|Riscrivere la storia]].

**Cache:** copia temporanea di comodo, ricreabile dall'originale; gli oggetti in `.git/objects` non lo sono, sono gli originali → [[git-riscrivere-storia|Riscrivere la storia]].

**Credenziali di un processo:** UID, GID e gruppi supplementari che il kernel tiene per ogni processo; si fissano al login e i processi figli le ereditano, non sono variabili d'ambiente → [[permessi|Permessi]].

**Locale `C`:** insieme minimo di convenzioni su lingua, ordinamento e formati, definito dallo standard del linguaggio C; ordina per codice dei caratteri: cifre, maiuscole, minuscole → [[mappa-comandi|Comandi]].

**Righe adiacenti:** righe consecutive, senza altre in mezzo; nel merge due modifiche adiacenti finiscono nello stesso blocco in conflitto → [[git-strategie-merge|Strategie di merge]].

**Whitespace (spazio bianco):** spazi e tabulazioni, e il `\r` a fine riga; per Git sono contenuto come ogni altro carattere → [[git-strategie-merge|Strategie di merge]].

**Mappa (*mapping*):** in YAML, insieme di coppie chiave-valore; «dizionario» è il nome in Python. L'indentazione dice quale chiave sta dentro quale → [[git-strategie-merge|Strategie di merge]].

**Formatter (formattatore):** programma che riscrive un file secondo regole di stile, come `prettier` → [[git-strategie-merge|Strategie di merge]].

**Linter:** programma che segnala ciò che non rispetta le regole, senza riscriverlo, come `yamllint`; da *lint*, lanugine → [[git-strategie-merge|Strategie di merge]].

**LSP (*Language Server Protocol*):** protocollo con cui un editor parla con un *language server*; non è lo strumento che controlla il file → [[git-strategie-merge|Strategie di merge]].

**Hook `pre-commit`:** script in `.git/hooks` che Git lancia prima di ogni commit; non viene copiato da `git clone` e si salta con `--no-verify` → [[git-strategie-merge|Strategie di merge]].

**CI (*Continuous Integration*):** controlli eseguiti sul server a ogni push o pull request, che possono bloccare il merge → [[git-strategie-merge|Strategie di merge]].

**Remoto (*remote*) di Git:** un altro repository con cui il mio scambia commit, indicato nel `config` da un nome e un indirizzo; non è un riferimento → [[git-remoti|Remoti in Git]].

**Working tree:** la copia estratta dei file del progetto, quella su cui si lavora: la cartella tranne `.git`. Diversa dall'oggetto *tree*, l'elenco dei file salvato in un commit → [[git-remoti|Remoti in Git]].

**Rebase:** riscrive i miei commit sopra un'altra base, con hash nuovi, senza commit di merge. Diverso dal fast-forward, che sposta solo il riferimento → [[git-remoti|Remoti in Git]].

**Repository bare:** repository senza working tree («spoglio»), fatto solo per ricevere e dare commit → [[git-remoti|Remoti in Git]].

**Remote-tracking branch:** riferimento in `refs/remotes/`, come `ufficio/master`: la memoria di dov'era il branch del remoto all'ultimo contatto → [[git-remoti|Remoti in Git]].

**Upstream («a monte»):** branch remoto collegato a un branch locale; dice a `git pull` e `git push` da dove e verso dove → [[git-remoti|Remoti in Git]].

**Refspec:** in fetch e push, la parte che dice quale riferimento copiare e dove, nella forma `origine:destinazione` → [[git-remoti|Remoti in Git]].

**Fetch / pull:** fetch scarica dal remoto e aggiorna i remote-tracking branch; pull è fetch seguito da merge (o da rebase con `--rebase`) → [[git-remoti|Remoti in Git]].

**Tag:** nome fisso per un commit, in `refs/tags/`; a differenza di un branch non si sposta con i commit nuovi → [[git-remoti|Remoti in Git]].

**Mirroring:** copia di tutti i riferimenti di un repository su un altro, che diventa identico: cancella anche ciò che nel primo non c'è → [[git-remoti|Remoti in Git]].

**Page cache:** la parte di RAM in cui il kernel tiene le pagine di file e dispositivi. `write` finisce qui e torna subito; `sync` aspetta che i dati arrivino sul disco → [[mount-fstab|Mount e fstab]].

**Dispositivo a blocchi:** dispositivo letto e scritto a blocchi, passando dalla page cache (`/dev/sdb`). Il dispositivo *raw* del Mac (`/dev/rdiskN`) la salta → [[laboratorio-installazione-arch|Installazione di Arch]].

**NSS (*Name Service Switch*):** il meccanismo della libreria C che sceglie dove cercare utenti, gruppi e nomi host; fonti e ordine stanno in `/etc/nsswitch.conf` → [[nss-utenti|NSS e utenti]].

**SSSD (*System Security Services Daemon*):** servizio locale che chiede gli utenti a un server centrale (LDAP, Active Directory) e ne tiene una cache; è la fonte `sss` di NSS → [[nss-utenti|NSS e utenti]].

**`getent` (*get entries*):** cerca una voce passando da NSS, quindi in tutte le fonti: `getent passwd mario` → [[nss-utenti|NSS e utenti]].

**Vagrantfile:** il file, scritto in Ruby, che descrive la macchina voluta e che Vagrant legge → [[lezione-vagrant|Vagrant]].

**Provider (Vagrant):** il programma che crea davvero le macchine, comandato da Vagrant; qui VirtualBox → [[lezione-vagrant|Vagrant]].

**Provisioner (Vagrant):** «chi rifornisce»; ciò che configura la macchina dopo che il provider l'ha creata, per esempio uno script shell → [[lezione-vagrant|Vagrant]].

**Provisioning:** «rifornimento»; la preparazione automatica di una macchina appena creata (pacchetti, file di configurazione, utenti, servizi), fatta da uno script e non a mano → [[lezione-vagrant|Vagrant]].

**Imperativo / dichiarativo:** nel primo caso scrivo i passi da eseguire, nel secondo il risultato voluto, e i passi li decide il programma → [[vagrant-e-makefile|Vagrant e il mio Makefile]].

**Interpolazione (Ruby):** inserimento del valore di un'espressione in una stringa con `#{…}`, solo fra virgolette doppie; in Bash l'equivalente è l'espansione dei parametri → [[lezione-ruby-vagrantfile|Ruby]].

**Metodo:** operazione che appartiene a un oggetto, chiamata con il punto (`nome.upcase`). L'oggetto a sinistra del punto è il *ricevente* → [[lezione-ruby-vagrantfile|Ruby]].

**Argomento, parametro, valore di ritorno:** l'argomento è il valore che passo nella chiamata, il parametro il nome che lo riceve nella definizione, il valore di ritorno ciò che il metodo restituisce a chi lo ha chiamato → [[lezione-ruby-vagrantfile|Ruby]].

**Classe:** il tipo di un oggetto, che definisce i suoi metodi; `Macchina.new` ne crea un oggetto → [[lezione-ruby-vagrantfile|Ruby]].

**`attr_accessor` (*attribute accessor*):** crea due metodi per un attributo, uno che legge (`memoria`) e uno che scrive (`memoria=`) → [[lezione-ruby-vagrantfile|Ruby]].

**Hash (Ruby):** raccolta di coppie chiave e valore, come l'array associativo di Bash; `guest: 22` e `:guest => 22` sono la stessa coppia → [[lezione-ruby-vagrantfile|Ruby]].

**Simbolo (Ruby):** nome fisso usato come etichetta, con i due punti davanti (`:guest`) → [[lezione-ruby-vagrantfile|Ruby]].

**Blocco (Ruby):** funzione senza nome, fra `do` ed `end` o fra graffe, consegnata a un metodo insieme alla chiamata; altrove si chiama *callback*. Non è un ciclo né una macro → [[lezione-ruby-vagrantfile|Ruby]].

**`yield` (Ruby):** «cedere»; chiama il blocco ricevuto e gli passa i valori che seguono. Diverso dallo `yield` di Python, che costruisce generatori → [[lezione-ruby-vagrantfile|Ruby]].

**Istanza:** un oggetto creato da una classe con `.new` → [[lezione-ruby-vagrantfile|Ruby]].

**Modulo (Ruby):** contenitore con un nome che raccoglie metodi e classi; non se ne creano istanze. `Vagrant` è un modulo e `configure` un suo metodo → [[lezione-ruby-vagrantfile|Ruby]].

**Backtrace:** l'elenco delle chiamate aperte quando avviene un errore, dalla più recente alla più vecchia → [[lezione-ruby-vagrantfile|Ruby]].

**Scope (ambito):** la zona del programma in cui un nome è visibile. In Ruby `def` ne apre uno chiuso, un blocco no; in Bash le variabili sono globali, salvo `local` → [[lezione-ruby-vagrantfile|Ruby]].

**`nil`:** il valore di Ruby per «niente», per esempio un parametro del blocco a cui `yield` non passa nulla → [[lezione-ruby-vagrantfile|Ruby]].

**Chiamate concatenate (`a.b.c`):** ogni punto chiama un metodo sull'oggetto restituito dal precedente, da sinistra a destra → [[lezione-ruby-vagrantfile|Ruby]].

**Box (Vagrant):** un disco con il sistema già installato, più i metadati, da cui Vagrant crea le macchine; sta in `~/.vagrant.d/boxes` → [[lezione-vagrant|Vagrant]].

**`.vagrant/`:** lo stato di un progetto Vagrant su questo computer: l'`id` della VM e la chiave privata, non il disco. Non va su git → [[lezione-vagrant|Vagrant]].

**Caricare / montare:** si *carica* un programma o il kernel, copiandolo dal disco in RAM per eseguirlo; si *monta* un filesystem, collegandolo a una cartella → [[lezione-vagrant|Vagrant]].

**`MemTotal`:** la RAM che il kernel può distribuire, in `/proc/meminfo`; è il `total` di `free`. È meno di quella installata, perché esclude ciò che il kernel riserva per sé all'avvio → [[lezione-vagrant|Vagrant]].

**VDI / VMDK:** due formati di disco virtuale. VDI (*VirtualBox Disk Image*) è quello di VirtualBox, VMDK (*Virtual Machine Disk*) nasce con VMware ed è usato nelle macchine esportate in OVF, come le box → [[lezione-vagrant|Vagrant]].

**OVF (*Open Virtualization Format*):** formato standard per descrivere una VM esportata, in XML; il disco sta in un file a parte → [[lezione-vagrant|Vagrant]].

**Idempotente:** da *idem* («lo stesso») e *potens*; operazione che, eseguita più volte, lascia lo stesso risultato di una volta sola. Un'operazione saltata perché già fatta è un'altra cosa → [[lezione-vagrant|Vagrant]].
