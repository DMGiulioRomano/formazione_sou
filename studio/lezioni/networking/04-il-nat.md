---
tags:
  - lezione
  - networking
aliases:
  - Networking 04 — Il NAT fatto da te
---
# Networking 04 — Il NAT fatto da te

La filiale ha due reti private e un solo indirizzo verso fuori, quello del router. Dentro la filiale tutti si raggiungono, ma nessun PC e nessun server arriva su internet: i pacchetti escono e le risposte non tornano. Il router deve uscire a nome di tutti e ricordarsi a chi restituire ogni risposta. È ciò che VirtualBox fa per le VM con la scheda NAT, e ciò che fanno Docker e il router di casa. Riferimenti: [[networking/00-percorso|Il percorso]], [[03-il-router|Networking 03]], [[nat-port-forwarding|NAT e inoltro di porta]], `man nft`, `man conntrack`, `man curl`. Le fonti, con le pagine, sono in fondo.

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
   ✕ enp0s3: NAT, cavo staccato        │ enp0s3 10.0.2.15                  ✕ enp0s3: NAT, cavo staccato
                                       │
                               NAT di VirtualBox
                                   10.0.2.2
                                       │
                          il Mac, poi internet: 1.1.1.1
```

| VM | In questa lezione | `enp0s3`, NAT | `enp0s8`, gestione | `enp0s9` | `enp0s10` |
|---|---|---|---|---|---|
| `net-arch` | client | cavo staccato | `192.168.56.10` | `lan`, `192.168.10.10/24`, gateway `192.168.10.1` | — |
| `net-debian` | router, e ora NAT | `10.0.2.15/24` dal DHCP di VirtualBox, gateway `10.0.2.2` | `192.168.56.30` | `lan`, `192.168.10.1/24` | `srv`, `192.168.20.1/24` |
| `net-rocky` | server | cavo staccato | `192.168.56.20` | `srv`, `192.168.20.20/24`, gateway `192.168.20.1` | — |

**Stato di partenza.** La fine della [[03-il-router|lezione 03]]: gli indirizzi del router, l'inoltro acceso anche dopo un riavvio, il gateway sulla Arch e sulla Rocky, la Rocky su `srv`. Fra le tre macchine passa tutto. Solo la Debian ha il cavo NAT attaccato: è l'unica uscita verso internet.

## Prima di cominciare

> [!example]- Sul Mac, con le VM spente
> ```sh
> make rete-stato
> NOME=inizio-04 make rete-istantanea
> make rete-avvia
> ```
>
> Il primo `rete-stato` deve mostrare, sotto `net-rocky`, `scheda 3  intnet  srv`: l'istantanea conserva anche le reti delle schede, quindi da qui in avanti tornare all'inizio non richiede più `modifyvm`. Se `inizio-04` c'è già da un giro precedente, `rete-istantanea` la rifiuta: salta la riga e torna a quella, a VM spente, con `NOME=inizio-04 make rete-ripristina`.

Poi apri quattro terminali, come nella lezione 03:

- il Mac;
- la Arch, con `ssh remoto@192.168.56.10`, e `su -` per i comandi da root;
- la Debian, con `ssh remoto@192.168.56.30`, dove i comandi da root passano da `sudo`;
- la Rocky, con `ssh remoto@192.168.56.20`, con `sudo` anche qui.

Sulla Debian l'utente normale non ha `/usr/sbin` nel `PATH`: per questo `nft` e `conntrack` passano da `sudo` anche quando leggono soltanto.

> [!example]- Sul Mac: il punto di partenza
> ```sh
> for h in 10 20 30; do ssh remoto@192.168.56.$h 'uname -n; ip route show default'; done
> ```
>
> La Arch deve avere `default via 192.168.10.1`, la Rocky `default via 192.168.20.1`, la Debian `default via 10.0.2.2 dev enp0s3`. Se manca una delle tre, la lezione 03 non è finita: torna alla sua ultima sezione.

## La mappa

| # | Passo | Stato |
|---|---|---|
| 1 | Il pacchetto che esce e non torna | — |
| 2 | La traduzione | — |
| 3 | La memoria del router | — |
| 4 | La stessa porta due volte | — |
| 5 | Le regole restano | — |
| G | Il guasto: il server non si aggiorna | — |

---

## 1. Il pacchetto che esce e non torna

**Situazione.** La Debian arriva su internet dal suo cavo NAT. La Arch ha il router come gateway, e il router inoltra: in teoria basta. Provi dalla Debian e dalla Arch verso `1.1.1.1`, e guardi il pacchetto della Arch passare dal router.

> [!info] Il contesto
> **Lo scenario.** È il primo giorno di ogni rete nuova: dentro funziona tutto, e «internet non va». Il router inoltra, ma inoltrare non basta.
> - **Indirizzo privato** (*private address*, RFC 1918, del 1996): `10.0.0.0/8`, `172.16.0.0/12` e `192.168.0.0/16` sono riservati alle reti interne. Chiunque li può usare in casa propria, quindi su internet nessun router li instrada: non saprebbe di quale casa sono.
> - **Indirizzo pubblico**: un indirizzo unico al mondo, assegnato a chi lo usa. Il Mac esce su internet con quello del tuo fornitore, non con il suo.
> - **`1.1.1.1`**: il risolutore DNS pubblico di Cloudflare, dal 2018. Qui è solo un indirizzo facile da ricordare che risponde al ping e sulla porta 80. Il DNS arriva nella lezione 06.
>
> **Perché conta.** Un pacchetto con un'origine privata esce senza problemi. È la risposta che non sa dove tornare.

**Previsione.** Dalla Debian `ping 1.1.1.1` risponde? E dalla Arch? Su `enp0s3` della Debian, con quale indirizzo d'origine esce la richiesta della Arch? Se non torna niente, dove si ferma la risposta?

> [!example]- Sulla Debian
> ```sh
> ip route get 1.1.1.1
> ping -c 2 1.1.1.1; echo "codice $?"
> sudo tcpdump -n -i any icmp or arp
> ```
>
> Lascia acceso `tcpdump`.

> [!example]- Sulla Arch
> ```sh
> ping -c 3 1.1.1.1; echo "codice $?"
> ```

> [!check]- Verifica
> Sulla Debian `ip route get` risponde `1.1.1.1 via 10.0.2.2 dev enp0s3 src 10.0.2.15`, e il ping risponde, codice 0: la Debian esce con il suo `10.0.2.15`, e da lì in poi ci pensa il NAT di VirtualBox.
>
> La Arch non riceve niente: codice 1, nessun messaggio. In `tcpdump` ogni richiesta compare due volte, `enp0s9 In` ed `enp0s3 Out`, e tutte e due le righe dicono `192.168.10.10 > 1.1.1.1`: il router inoltra il pacchetto così com'è, con l'origine privata della `lan`. Il NAT di VirtualBox riceve un pacchetto da un indirizzo che non è quello della sua VM, e la risposta non arriva. Nel collaudo con QEMU, il cui NAT deriva dallo stesso programma di quello di VirtualBox (*slirp*), su `enp0s3` entrava anche `ARP, Request who-has 192.168.10.10 tell 10.0.2.2`: il NAT provava a rispondere direttamente sul cavo, come se `192.168.10.10` fosse lì, e nessuno rispondeva. Su VirtualBox guarda se compare.
>
> Se invece la Arch riceve risposta, fermati e dimmelo: la lezione parte dal caso contrario. Le altre righe ARP, fra `10.0.2.15` e `10.0.2.2` o fra la Arch e il router, sono il normale rinfresco della tabella dei vicini.

---

## 2. La traduzione

**Situazione.** Il router deve far uscire i pacchetti della filiale con il proprio indirizzo, `10.0.2.15`, e restituire le risposte a chi le aspetta. Scrivi la regola a mano, direttamente nel kernel: al passo 5 la renderai permanente.

> [!info] Il contesto
> **Lo scenario.** È la stessa regola di ogni router di casa, dell'hotspot del telefono e della rete di Docker: tante macchine private, un indirizzo solo verso fuori.
> - **NAT** (*Network Address Translation*, «traduzione degli indirizzi di rete», RFC 3022): il router cambia gli indirizzi nell'intestazione dei pacchetti che passano. Qui cambia l'origine: si chiama **SNAT** (*source NAT*).
> - **`masquerade`** («mascheramento»): uno SNAT che usa l'indirizzo che la scheda d'uscita ha in quel momento, invece di uno scritto nella regola. Il nome viene da *IP Masquerade* di Linux 2.0, a metà degli anni '90, quando si usciva da un modem con un indirizzo diverso a ogni chiamata.
> - **netfilter** e **nftables**: netfilter sono i punti del kernel da cui passa ogni pacchetto, gli *hook* («ganci»); nftables, dal 2014, è il linguaggio delle regole che ci si appendono, e `nft` il suo comando. Una **tabella** raccoglie le **catene**; una catena è agganciata a un hook; una **regola** è una condizione e un'azione. Il resto arriva con il firewall, nella lezione 08.
> - **`postrouting`**: l'hook dopo la decisione d'instradamento, l'ultimo prima che il pacchetto esca. La scheda d'uscita è decisa, e chi doveva guardare l'origine vera (rotte, filtri) l'ha già fatto: per questo l'origine si cambia lì.
>
> **Perché conta.** Il NAT è il motivo per cui le reti private funzionano su internet. È anche il motivo per cui da fuori non si entra.

**Previsione.** Dopo la regola: la Arch riceve risposta da `1.1.1.1`? Su `enp0s3`, con quale origine esce la richiesta, e a quale indirizzo arriva la risposta? Su `enp0s9`, a chi la consegna il router? Poi, prima di lanciarla: nella seconda riga `nft` le graffe stanno fra virgolette singole. Chi le leggerebbe, senza, e cosa succederebbe?

> [!example]- Sulla Debian, fermato `tcpdump`
> ```sh
> sudo nft list ruleset
> sudo nft add table ip nat
> sudo nft add chain ip nat postrouting '{ type nat hook postrouting priority srcnat; }'
> sudo nft add rule ip nat postrouting oifname "enp0s3" masquerade
> sudo nft list ruleset
> sudo tcpdump -n -i any icmp
> ```
>
> Riga per riga: una tabella `nat` della famiglia `ip` (solo IPv4); una catena `postrouting` agganciata all'hook omonimo, di tipo `nat`, con la priorità `srcnat` che nftables riserva allo SNAT; una regola: «se esce da `enp0s3`, maschera». `oifname` sta per *output interface name*, il nome della scheda d'uscita.

> [!example]- Sulla Arch
> ```sh
> ping -c 2 1.1.1.1; echo "codice $?"
> ```

> [!example]- Sulla Rocky
> ```sh
> ping -c 2 1.1.1.1; echo "codice $?"
> ```

> [!check]- Verifica
> Il primo `nft list ruleset` non stampa niente: sulla Debian nessuno ha ancora caricato regole. Il secondo mostra la tabella, con `policy accept` aggiunto da `nft`: è il comportamento della catena quando nessuna regola decide, e qui lascia passare tutto.
>
> Senza le virgolette singole, le graffe e il `;` li leggerebbe bash: il `;` chiuderebbe il comando a metà, e la `}` rimasta da sola è un errore. Bash risponde ``syntax error near unexpected token `}'`` e non lancia niente. Le virgolette doppie intorno a `enp0s3`, invece, bash le toglie: `nft` riceve `enp0s3` e lo accetta lo stesso, e quando stampa la regola le rimette.
>
> I ping rispondono, codice 0, dalla Arch e dalla Rocky. In `tcpdump`, per ogni ping della Arch, quattro righe:
>
> - `enp0s9 In  IP 192.168.10.10 > 1.1.1.1: ICMP echo request`;
> - `enp0s3 Out IP 10.0.2.15 > 1.1.1.1: ICMP echo request`;
> - `enp0s3 In  IP 1.1.1.1 > 10.0.2.15: ICMP echo reply`;
> - `enp0s9 Out IP 1.1.1.1 > 192.168.10.10: ICMP echo reply`.
>
> Fuori dal router c'è solo `10.0.2.15`. Per la Rocky le righe sono le stesse, con `enp0s10` e `192.168.20.20`. `tcpdump` vede il pacchetto in uscita dopo `postrouting`, già tradotto, e quello in entrata prima che il router lo traduca all'indietro.

---

## 3. La memoria del router

**Situazione.** La risposta arriva al router indirizzata a `10.0.2.15`, cioè a lui. Eppure il router la passa alla Arch, e quella della Rocky alla Rocky. Da qualche parte si è annotato chi ha chiesto cosa: la leggi.

> [!info] Il contesto
> **Lo scenario.** Quando una connessione attraverso un NAT si comporta male, la prima cosa da guardare è la sua voce in questa tabella. Gli stessi dati servono al firewall con stato della lezione 08.
> - **conntrack** (*connection tracking*, «tracciamento delle connessioni»): la parte di netfilter che registra ogni flusso che passa. Il NAT si appoggia a lei: traduce il primo pacchetto, e gli altri li riconosce dalla voce. Il comando `conntrack`, del pacchetto omonimo, la legge.
> - **Tupla** (*tuple*): ciò che identifica un flusso: protocollo, indirizzi e porte; per ICMP, tipo, codice e `id`. Ogni voce ne ha due: quella del pacchetto com'è partito e quella che dovrà avere la risposta.
> - **`[UNREPLIED]`** e **`[ASSURED]`**: il flusso non ha ancora visto risposte; il flusso ha visto traffico in tutti e due i versi e non va buttato per primo se la tabella si riempie.
>
> **Perché conta.** La tabella è l'«annotazione» di cui parla la nota sul NAT di VirtualBox: senza la sua voce, una risposta non sa dove andare.

**Previsione.** Dopo un ping della Arch e una pagina chiesta dalla Rocky, quante voci per `1.1.1.1`? In ciascuna, nella seconda tupla, quale indirizzo di destinazione ti aspetti?

> [!example]- Sulla Debian
> ```sh
> sudo apt install -y conntrack
> ```
>
> La Debian è l'unica che arriva ai pacchetti di Debian: l'hai visto al passo 1.

> [!example]- Sulla Arch
> ```sh
> ping -c 1 1.1.1.1
> ```

> [!example]- Sulla Rocky
> ```sh
> curl -sS -o /dev/null -w '%{http_code}\n' http://1.1.1.1
> ```
>
> `-o /dev/null` butta la pagina; `-w` stampa solo il codice della risposta HTTP. `-sS`: niente barra di avanzamento, ma gli errori sì.

> [!example]- Sulla Debian, subito dopo
> ```sh
> sudo conntrack -L
> sudo conntrack -L -d 1.1.1.1
> ```
>
> `-L` elenca le voci; `-d` tiene solo quelle con quella destinazione nella prima tupla. Senza filtro vedi anche le tue sessioni SSH dal Mac: conntrack registra ogni flusso, non solo quelli tradotti.

> [!check]- Verifica
> `curl` stampa `301`: `1.1.1.1` rinvia alla versione `https` della pagina, ma intanto ha risposto. Con `-d 1.1.1.1` ci sono due voci, più ce n'è un'altra se il ping della Rocky del passo 2 non è ancora scaduto:
>
> ```text
> icmp     1 26 src=192.168.10.10 dst=1.1.1.1 type=8 code=0 id=… src=1.1.1.1 dst=10.0.2.15 type=0 code=0 id=… mark=0 use=1
> tcp      6 117 TIME_WAIT src=192.168.20.20 dst=1.1.1.1 sport=… dport=80 src=1.1.1.1 dst=10.0.2.15 sport=80 dport=… [ASSURED] mark=0 use=1
> ```
>
> Il primo numero dopo il protocollo è il suo numero IP (1 per ICMP, 6 per TCP); il secondo sono i secondi che restano alla voce: 30 per ICMP, 120 per una connessione TCP chiusa, in `TIME_WAIT`. La prima tupla è il pacchetto come è partito; la seconda è la risposta attesa, e ha come destinazione `10.0.2.15`. Quando arriva una risposta che corrisponde alla seconda tupla, il router la riscrive come l'inverso della prima: torna a `192.168.10.10`, o a `192.168.20.20`. Le richieste di altre macchine non c'entrano: ognuna ha la sua voce.

---

## 4. La stessa porta due volte

**Situazione.** La Arch e la Rocky escono con lo stesso indirizzo. Se scegliessero anche la stessa porta d'origine verso lo stesso server, le due risposte sarebbero identiche per chi le riceve: `1.1.1.1:80` verso `10.0.2.15:` quella porta. Lo forzi: tutte e due si collegano dalla porta 40000.

> [!info] Il contesto
> **Lo scenario.** In un ufficio con centinaia di PC dietro un solo indirizzo le collisioni di porta capitano di continuo, e nessuno se ne accorge. È il caso in cui il NAT cambia anche la porta.
> - **Porta effimera** (*ephemeral port*): la porta d'origine che il client prende per ogni connessione e lascia quando finisce. Su Linux la sceglie il kernel nell'intervallo `net.ipv4.ip_local_port_range`; la IANA suggerisce 49152-65535 (RFC 6335).
> - **NAPT** (*Network Address Port Translation*, RFC 3022), detto anche **PAT**: il NAT che traduce indirizzo e porta. Il `masquerade` lo fa da solo, quando serve.
> - **`TIME_WAIT`**: lo stato di una connessione TCP chiusa che resta in memoria per un po', perché eventuali pacchetti in ritardo non finiscano in una connessione nuova. In conntrack dura 120 secondi.
>
> **Perché conta.** Il server su internet vede solo indirizzo e porta del router. Se due connessioni avessero la stessa coppia, il router non saprebbe a chi dare la risposta.

**Previsione.** La Arch e la Rocky si collegano a `1.1.1.1` dalla porta 40000, una dopo l'altra, entro due minuti. Cosa stampa `curl` su ognuna? In conntrack, cosa ci sarà nella seconda tupla di ciascuna voce?

> [!example]- Sulla Arch
> ```sh
> sysctl net.ipv4.ip_local_port_range
> curl -sS -o /dev/null -w '%{http_code} porta %{local_port}\n' --local-port 40000 http://1.1.1.1
> ```

> [!example]- Sulla Rocky, entro due minuti
> ```sh
> curl -sS -o /dev/null -w '%{http_code} porta %{local_port}\n' --local-port 40000 http://1.1.1.1
> ```

> [!example]- Sulla Debian, subito dopo
> ```sh
> uname -r
> sudo conntrack -L -p tcp --dport 80
> ```
>
> `--dport` filtra sulla porta di destinazione della prima tupla. `uname -r` dice la versione del kernel: è lui a scegliere la porta nuova, e il modo può cambiare da una versione all'altra.

> [!check]- Verifica
> L'intervallo della Arch è `32768	60999`: 40000 ci sta dentro, ma qui l'hai scelta tu. Tutti e due i `curl` stampano `301 porta 40000`: ogni macchina ha usato davvero la 40000. In conntrack le due voci hanno `sport=40000` nella prima tupla. Nella seconda, quella della prima macchina ha `dport=40000`; quella della seconda un altro numero: il router, trovando la coppia `10.0.2.15:40000` già occupata, ha cambiato anche la porta. Nel collaudo era 8867. `1.1.1.1` ha visto due connessioni da `10.0.2.15`, da due porte diverse, e nient'altro.
>
> Se tra i due `curl` passano più di due minuti la prima voce è scaduta, e la seconda macchina tiene la 40000: rifai i due comandi più vicini. Se `curl` esce con il codice 45 (`bind failed … Address already in use` sulla Rocky, `Failed binding local connection end` sulla Arch, che ha un `curl` più recente), è la macchina stessa che tiene ancora la sua vecchia connessione dalla 40000: aspetta un minuto e rilancia.

---

## 5. Le regole restano

**Situazione.** La regola vive nella memoria del kernel: al primo riavvio del router sparisce, e la filiale resta senza internet. Su Debian le regole permanenti stanno in `/etc/nftables.conf`, che il servizio `nftables` carica all'avvio. Ci salvi la tabella, accendi il servizio e riavvii il router.

> [!info] Il contesto
> **Lo scenario.** Una regola provata a mano e mai salvata è il guasto più comune dopo un riavvio. Il contrario è altrettanto comune: un file salvato male, che a ogni ricarica raddoppia le regole.
> - **`/etc/nftables.conf`**: il file delle regole di Debian. Comincia con `#!/usr/sbin/nft -f`, quindi è anche un programma per `nft`. Di serie contiene una tabella `inet filter` con tre catene vuote, che lasciano passare tutto.
> - **`flush ruleset`**: la prima istruzione del file. Toglie tutte le regole prima di caricare le altre, così rileggere il file dà sempre lo stesso risultato.
> - **`nftables.service`**: il servizio che a ogni avvio esegue `nft -f /etc/nftables.conf`. Su Debian è installato ma spento.
>
> **Perché conta.** Un router deve tornare uguale dopo ogni riavvio, anche quando nessuno ricorda come era stato configurato.

**Previsione.** Dopo il riavvio della Debian, la Arch e la Rocky escono ancora? E una domanda sulla shell: `sudo nft list ruleset > /etc/nftables.conf` sembrerebbe più semplice. Perché è sbagliato, per due motivi?

> [!example]- Sulla Debian
> ```sh
> systemctl is-enabled nftables
> cat /etc/nftables.conf
> sudo nft list table ip nat | sudo tee -a /etc/nftables.conf
> sudo nft -c -f /etc/nftables.conf; echo "codice $?"
> sudo systemctl enable --now nftables
> sudo nft list ruleset
> sudo systemctl reboot
> ```
>
> `nft list table` stampa la tabella nella stessa sintassi del file, e `tee -a` la aggiunge in fondo. `-c` (*check*) controlla il file senza caricarlo. `enable --now` accende il servizio all'avvio e lo avvia subito.
>
> `tee -a` aggiunge ogni volta: se rifai il passo, prima `grep -c masquerade /etc/nftables.conf`. Se non stampa `0` la tabella nel file c'è già: salta quella riga, o la avrai due volte.

> [!example]- Dopo il riavvio
> Sulla Debian, rientrato con SSH:
>
> ```sh
> sudo nft list table ip nat
> ```
>
> Sulla Arch:
>
> ```sh
> ping -c 2 1.1.1.1; echo "codice $?"
> ```
>
> Sulla Rocky:
>
> ```sh
> curl -sS -o /dev/null -w '%{http_code}\n' http://1.1.1.1
> ```

> [!check]- Verifica
> `is-enabled` risponde `disabled`. Il file contiene `flush ruleset` e la tabella `inet filter`; dopo `tee` finisce con la tua tabella `ip nat`. `nft -c` non stampa niente, codice 0. `enable --now` stampa `Created symlink …`, e il servizio parte subito: svuota tutto e carica il file. Quello che mostra il `nft list ruleset` successivo, quindi, viene già dal file: la tabella `inet filter` e la tua `ip nat`.
>
> Dopo il riavvio la tabella `ip nat` c'è, il ping della Arch risponde e `curl` sulla Rocky stampa `301`.
>
> I due motivi. Il primo: il `>` lo esegue la tua shell, come `remoto`, prima di `sudo`, e `remoto` non può scrivere in `/etc`: `Permission denied`. È lo stesso motivo per cui nel percorso si usa `sudo tee`. Il secondo: anche da root, il file perderebbe `flush ruleset`. Ogni ricarica aggiungerebbe allora un'altra copia delle regole a quelle che ci sono già: dopo due `nft -f`, la regola `masquerade` comparirebbe due volte.

---

## Il guasto: il server non si aggiorna

**Situazione.** Venerdì un collega ha rimesso in ordine le regole del router, seguendo la documentazione della filiale. Lunedì i PC navigano. Il server, invece, non riesce a scaricare gli aggiornamenti: «internet non va». Dentro la filiale il server risponde a tutti, e il router esce.

> [!info] Il contesto
> **Lo scenario.** «Funziona per alcuni» torna spesso: ciò che distingue chi funziona da chi no è la prima pista.
> - **Deriva della configurazione** (*configuration drift*): la distanza fra ciò che è scritto nei documenti e ciò che gira davvero. Cresce a ogni modifica non riportata, in tutti e due i versi.
> - **Mirror** (inglese, «specchio»): un server che tiene una copia dei pacchetti di una distribuzione. Per aggiornarsi un server deve arrivare a un mirror, quasi sempre su internet.
>
> **Perché conta.** Una regola scritta da un documento vecchio è giusta per la rete di quando è stato scritto.

> [!example]- Sul Mac: prepara il guasto
> ```sh
> LEZIONE=04 make rete-guasto
> ```
>
> Come nelle lezioni 02 e 03, il kit entra in una VM dalla rete di gestione, e `sudo` ti chiede la password di `remoto`. Non aprire `lab/networking/guasti/04.sh`: è la soluzione.

**Il sintomo.** Uno dopo l'altro: il server non scarica, i PC sì, e la filiale si parla.

> [!example]- Sulla Rocky
> ```sh
> curl -sS -m 5 -o /dev/null -w '%{http_code}\n' http://1.1.1.1; echo "codice $?"
> ping -c 2 192.168.10.10; echo "codice $?"
> ```
>
> `-m 5`: al massimo cinque secondi.

> [!example]- Sulla Arch
> ```sh
> curl -sS -m 5 -o /dev/null -w '%{http_code}\n' http://1.1.1.1; echo "codice $?"
> ```

Sulla Rocky `curl` stampa `curl: (28) Connection timed out after 5001 milliseconds` e `000`, codice 28; il ping verso la Arch risponde. Sulla Arch, `301` e codice 0.

**Compito.** Trova perché il server non esce su internet, riparalo in modo che la riparazione resti dopo un riavvio del router, e dimostra che funziona. La Arch e la Rocky sono giuste: non vanno cambiate. Valgono «Indizi» e «Comandi e soluzioni» della Modalità problema: niente soluzione, un indizio alla volta.

**Verifica.** Il `curl` del sintomo stampa `301` sulla Rocky e sulla Arch. Poi riavvia la Debian con `sudo systemctl reboot`, aspetta che SSH risponda, e rifai tutti e due: stampano ancora `301`.

> [!question]- Indizio 1
> Il pacchetto del server arriva al router? E come ne esce verso il NAT di VirtualBox? Ascolta sulla Debian, solo sulla scheda verso internet e solo il traffico con `1.1.1.1`, mentre la Arch e la Rocky rifanno il `curl`. Confronta le origini.

> [!question]- Indizio 2
> Il router tiene traccia anche delle connessioni del server. Confronta la voce della Rocky con quella della Arch nella tabella del passo 3: com'è la seconda tupla? Cosa dice `[UNREPLIED]`?

> [!question]- Indizio 3
> Chi decide se un pacchetto va tradotto? Rileggi le regole che il kernel del router sta usando adesso. Perché una regola agisca, tutte le condizioni della sua riga devono essere vere.

> [!question]- Indizio 4
> La regola torna a ogni avvio perché la carica un servizio: `systemctl cat nftables` dice da quale file. Cambiato il file, il servizio lo rilegge anche senza riavviare il router: guarda la riga `ExecReload`, e il passo 5 per ciò che fa `flush ruleset`.

**Dopo.** Una domanda alla volta, a guasto risolto.

1. Con la regola del collega, quali macchine uscivano su internet e quali no? Il router stesso usciva? Se domani in filiale arriva una terza rete, come se ne accorgerebbe la regola del collega, e come la tua?
2. Durante il guasto i pacchetti del server lasciavano il router con `192.168.20.20`. Cosa gli succedeva dopo? Confronta con il passo 1. Rifai il guasto (`LEZIONE=04 make rete-guasto`) e cerca, con `tcpdump` su `enp0s3`, se il NAT di VirtualBox chiede `who-has 192.168.20.20`. Poi ripara di nuovo.
3. Quanti NAT attraversa un pacchetto della Arch prima di arrivare a `1.1.1.1`? Chi tiene la tabella di ciascuno? Se il tuo fornitore usa indirizzi `100.64.0.0/10` (RFC 6598), quanti sono?
4. Dal Mac, `ping -c 2 192.168.10.10`. Risponde? Perché il NAT lascia uscire e non entrare? Cosa servirebbe per raggiungere dal Mac un servizio sulla Rocky? Rileggi [[nat-port-forwarding|NAT e inoltro di porta]]. Se la rete di casa o dell'ufficio del Mac usa proprio `192.168.10.0/24`, chi risponde?
5. In `man nft`, alla voce del NAT, confronta `masquerade` con `snat to 10.0.2.15`. Se il DHCP di VirtualBox desse a `enp0s3` un altro indirizzo, quale delle due regole continuerebbe a funzionare? E cosa succederebbe alle connessioni già aperte?

---

## Tornare allo stato di partenza

- Il guasto lo togli con la riparazione che hai trovato, e resta.
- Tutto il resto rimane: il NAT del router è il punto di partenza della lezione 05.
- Il router l'hai già riavviato nella Verifica: basta spegnere.

> [!example]- Sul Mac
> ```sh
> make rete-spegni
> ```

Se qualcosa resta storto, torna all'inizio della lezione. L'istantanea riporta le tre VM com'erano alla fine della lezione 03, con la Rocky già su `srv`.

> [!example]- Sul Mac, a VM spente
> ```sh
> NOME=inizio-04 make rete-ripristina
> ```

## Da verificare al primo giro

Ho collaudato la lezione in emulazione, partendo dallo stato di fine lezione 03. La Rocky era una Rocky 9.9 da immagine cloud, accesa in QEMU con le schede negli slot di VirtualBox e il cavo NAT staccato: `curl` 7.76.1, `nmap-ncat`, `firewalld` acceso. La Arch e la Debian erano network namespace sugli stessi switch, con kernel 6.18, nftables 1.0.9, conntrack-tools 1.4.8, `curl`, iputils 20240117 e `tcpdump` 4.99.4. Al posto del NAT di VirtualBox c'era un altro namespace, con `10.0.2.2` e `1.1.1.1` e un piccolo server web che risponde `301`, e senza rotte verso le reti private, come internet. Il servizio `nftables` l'ho imitato caricando il file con `nft -f`, che è ciò che fa il servizio.

Ho provato tutti i passi, lo script del guasto (anche rilanciato, a router spento e con il router non pronto), il sintomo, i comandi degli indizi, una riparazione che non resta al riavvio e quella giusta. Il comportamento del NAT di VirtualBox con un'origine privata l'ho visto con il NAT di QEMU, che deriva dallo stesso programma, *slirp*. Sulle VM restano da vedere:

- **VirtualBox:**
  - al passo 1, che dalla Arch non torni niente, e se compare `who-has 192.168.10.10 tell 10.0.2.2`;
  - che il ping verso `1.1.1.1` passi dal NAT di VirtualBox sul Mac, e che la rete del Mac non lo blocchi.
- **Internet:** che `http://1.1.1.1` risponda `301`.
- **Debian:**
  - che `nftables` sia spento di serie, e che `/etc/nftables.conf` sia come scritto al passo 5;
  - che `conntrack` si installi con `apt`;
  - che dopo il riavvio il servizio carichi la tabella;
  - al passo 4, quale porta sceglie il router, e se dipende dalla versione del kernel (`uname -r`).
- **Arch:** se rilanciare subito `curl --local-port 40000` dà `Address already in use`. Con il server di prova non succedeva, perché chiudeva lui la connessione; `1.1.1.1` può comportarsi in un altro modo.
- **Rocky 9.8:** il messaggio di `curl` quando scade il tempo.

## Fonti

- **Pagine di manuale:**
  - `nft(8)`: tabelle, catene, `hook`, `priority` e `srcnat`, `policy`; le istruzioni `masquerade` e `snat`; `list ruleset`, `list table`, `-c`, `-f`, `flush ruleset`;
  - `conntrack(8)`: `-L`, `-d`, `-p`, `--dport`, `-F`;
  - `curl(1)`: `--local-port`, `--write-out` con `http_code` e `local_port`, `--max-time`;
  - `tcpdump(1)`: `-i any`, le parole `In` e `Out`; `systemctl(1)`: `is-enabled`, `enable --now`, `cat`.
- **Il kernel:** `Documentation/networking/ip-sysctl.rst`, per `ip_local_port_range`; `Documentation/networking/nf_conntrack-sysctl.rst`, per i tempi delle voci (`nf_conntrack_icmp_timeout`, `nf_conntrack_tcp_timeout_time_wait`).
- **Distribuzione e progetto:** Debian Wiki, «nftables», per il servizio spento di serie e `/etc/nftables.conf`; il wiki di nftables, «Performing Network Address Translation (NAT)» e «Configuring chains».
- **RFC:**
  - RFC 1918, gli indirizzi privati; RFC 6598, `100.64.0.0/10`, per il «Dopo» 3;
  - RFC 2663, i termini del NAT; RFC 3022, il NAT tradizionale e il NAPT;
  - RFC 6335, gli intervalli delle porte; RFC 9293, `TIME-WAIT` in TCP.
- **Storia:** il *Linux IP Masquerade HOWTO*, per l'*IP Masquerade* di Linux 2.0; il sito del progetto netfilter, per netfilter e conntrack in Linux 2.4 e nftables in Linux 3.13.
- **Libri:** Dordal, *An Introduction to Computer Networks*, cap. 7, «IP version 4», la parte sul NAT; Peterson e Davie, *Computer Networks: A Systems Approach*, la parte sul NAT nel capitolo sull'internet globale.

## Diario

Domande numerate, risposte e correzioni dei passi. Per il guasto: sintomi, ipotesi, indizi usati e cosa me l'ha fatto capire.

## Sintesi

Da scrivere a lezione finita, con le tue parole.

---

← [[03-il-router|Lezione 03 — Il router]] · → Lezione 05 — DHCP (in preparazione) · ↑ [[networking/00-percorso|Il percorso]] · [[mappa-networking|Networking]]
