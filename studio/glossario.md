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

**awk:** linguaggio di *pattern scanning and processing*, dalle iniziali di Aho, Weinberger e Kernighan (Bell Labs, 1977); legge l'input un record alla volta ed esegue il programma su ciascuno → [[lezione-awk|Lezione — awk]].

**Record:** in awk, l'unità letta a ogni giro del ciclo; di default una riga (`RS = "\n"`); tutto il record è `$0` → [[lezione-awk|Lezione — awk]].

**Campo (field):** in awk, un pezzo del record, `$1` … `$NF`, separato secondo `FS`. Non va confuso con un argomento → [[lezione-awk|Lezione — awk]].

**Argomento:** parola passata a un comando sulla riga di comando (per `awk`: il programma e i file); in awk stanno in `ARGV`, contati da `ARGC`. Non è un campo → [[parametri-posizionali|Parametri posizionali]].

**FS / OFS / RS / ORS:** separatore di campo e di record, in entrata (*Field/Record Separator*) e in uscita (*Output …*) → [[lezione-awk|Lezione — awk]].

**NF (Number of Fields):** quanti campi ha il record corrente; `$NF` è l'ultimo campo → [[lezione-awk|Lezione — awk]].

---

↑ [[00-home|Home]]
