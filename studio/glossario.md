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

**Lease:** in DHCP, la concessione di un indirizzo per una durata limitata, che il client rinnova → [[dhcp|DHCP]].

**Client identifier (DUID):** in DHCP, l'identificativo con cui il server riconosce un client; lo genera il programma client DHCP, spesso salvato su disco (DUID), e cambia se si reinstalla il sistema. Non è il MAC → [[dhcp|DHCP]].

**Prenotazione DHCP (reservation):** il server dà sempre lo stesso indirizzo a un client riconosciuto (in VirtualBox, dal MAC). Non è un indirizzo statico, che sta nella configurazione della macchina → [[dhcp|DHCP]].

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
