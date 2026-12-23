---
tags:
  - lezione
  - laboratorio
  - rete
aliases:
  - Basi di rete per il port scanner
---
# Basi di rete per il port scanner

Lezione breve, da fare prima del passo 3 del [[laboratorio-port-scanner|laboratorio port scanner]]: le parole che servono per leggere `ss -tln`. Nata dal ripasso del 2026-12-10 (crocette sulla rete 0/3). Il percorso completo sulle reti è nella PR dedicata; qui solo ciò che serve al laboratorio.

**Come si lavora.** Modalità lezione: una domanda, la correzione, la spiegazione, il comando. I comandi si lanciano su `deb_clone` (`ssh -p 2226 remoto@127.0.0.1`) e `rock_clone` (porta 2225). Riferimenti: [[ip-addr|Leggere ip addr]], [[ss-porte|Leggere ss]].

## La mappa

| # | Passo | Stato |
|---|---|---|
| 1 | Indirizzo IP e scheda, il loopback | ✅ |
| 2 | La porta | ✅ |
| 3 | Socket e ascolto | ✅ |
| 4 | TCP e ICMP | ✅ |
| 5 | Leggere `ss -tln` riga per riga | ✅ |

---

## 1. Indirizzo IP e scheda, il loopback

> **D1.** L'indirizzo IP appartiene alla macchina o a qualcos'altro? Una macchina può averne più di uno?
> **R.** Appartiene all'interfaccia di rete: una macchina con Wi-Fi e cavo ha due indirizzi, uno per scheda. ◐
> Prima risposta: un indirizzo «della macchina» dato dal router, e il loopback come qualcosa che fa la scheda. Sbloccato con l'esempio del portatile collegato insieme al Wi-Fi e al cavo.

**Spiegazione.** *IP* è *Internet Protocol*, il protocollo fra reti (*inter-net*). L'indirizzo IP indica il punto in cui la macchina si attacca a una rete, cioè un'**interfaccia**: una scheda vera (Ethernet, Wi-Fi) o una virtuale. Il kernel tiene l'elenco delle interfacce e per ciascuna i suoi indirizzi. Quando arriva un pacchetto, lo accetta se l'indirizzo di destinazione è uno dei suoi. Il router con DHCP assegna l'indirizzo all'interfaccia che lo chiede, non alla macchina. Per `ss -tln` conta perché un servizio può ascoltare su un'interfaccia sola o su tutte.

**Comando** (su `deb_clone`): `ip addr`. Lanciato per sbaglio sulla Rocky originale (`10.0.2.15`, NAT semplice): il nome host `lab-rocky` è lo stesso del clone, lo distingue l'indirizzo.

Nell'output due interfacce: `lo` con `127.0.0.1/8` e `enp0s3` (`en` Ethernet, `p0` bus PCI 0, `s3` slot 3) con `10.0.2.15/24` assegnato dal DHCP (`dynamic`, `valid_lft`).

> **D2.** `lo` non è collegata a niente: dove arriva un pacchetto mandato a `127.0.0.1`?
> **R.** Alla macchina stessa. ✅

**Spiegazione.** `inet` è la famiglia di indirizzi IPv4 (`AF_INET`, *address family internet*), `inet6` quella IPv6: un'interfaccia può averle entrambe. *Loopback* è l'anello che torna indietro, dal connettore di prova delle telecomunicazioni che rimanda il segnale a chi lo manda. `lo` è un'interfaccia virtuale: il kernel non passa il pacchetto a nessun hardware, lo rigira all'ingresso della propria pila di rete. Il `/8` dice che i primi 8 bit sono la rete: tutto `127.x.x.x` è loopback; `::1` è il suo equivalente IPv6. `scope host` = valido solo dentro la macchina. In `ss -tln`, un servizio su `127.0.0.1` risponde solo a chi sta sulla stessa macchina: uno scanner da fuori non lo vede.

---

## 2. La porta

> **D3.** Stesso indirizzo, `sshd` e un server web: come fa il kernel a sapere a quale programma consegnare un pacchetto?
> **R.** Dal numero di porta, scritto nell'intestazione del livello di trasporto. ✅
> Precisazione: la porta non è qualcosa a cui il pacchetto è «connesso», è un numero che il pacchetto porta con sé.

**Spiegazione.** La porta è un numero a 16 bit (0-65535) nell'intestazione TCP o UDP, di destinazione e di origine. Il kernel toglie le intestazioni un livello alla volta (rete: l'IP è mio?; trasporto: quale porta?) e consegna i dati al programma che si è preso quella porta. Sotto la 1024 sono le porte privilegiate (serve root) e note: 22 SSH, 23 Telnet, 80 HTTP; i nomi sono in `/etc/services`. In `ss`, `0.0.0.0:22` è indirizzo e porta separati dai due punti.

**Comando** (su `deb_clone`): `grep -wE '^(ssh|telnet|http)' /etc/services`

Domanda a margine: cosa c'è in `/etc/services`? Un dizionario nome ↔ porta/protocollo (`getservbyname`); il kernel non lo legge e non apre nulla. `ss` senza `-n` lo usa per scrivere `ssh` al posto di `22`.

Nell'output: `ssh 22/tcp`, `telnet 23/tcp`, `http 80/tcp` (alias `www`) e anche `http-alt 8080/tcp`, entrato perché per `grep -w` il trattino separa le parole. Il `/tcp` dice che la porta vale per un protocollo: la 22 TCP e la 22 UDP sono due porte diverse.

---

## 3. Socket e ascolto

> **D4.** Prima che arrivi il primo pacchetto, cosa deve succedere perché il kernel sappia a chi consegnare la porta 22?
> **R.** Il programma chiede al kernel di mettersi in ascolto su quella porta; da lì il kernel gli consegna il traffico e stabilisce le connessioni. ◐
> Prima risposta: il kernel «deve sapere a che porta corrisponde ogni numero», confuso con `/etc/services`. Sbloccato con: il numero il kernel ce l'ha, non sa quale processo lo vuole; chi deve fare la prima mossa?

**Spiegazione.** *Socket* è la presa (elettrica): il punto dove un programma si attacca alla rete. Viene dai *Berkeley sockets* di BSD 4.2 (1983). È un oggetto nel kernel che il programma vede come un descrittore di file. Le chiamate: `socket()` lo crea, `bind()` lo lega a indirizzo e porta (`0.0.0.0:22` = la 22 su tutte le interfacce), `listen()` lo mette in ascolto, `accept()` prende una connessione alla volta. Il kernel fa da sé l'apertura della connessione TCP e la mette in coda finché il programma non la accetta. `ss` = *socket statistics*: con `-l` (*listening*) mostra solo i socket in ascolto.

**Comando** (su `deb_clone`): `sudo ls -l /proc/$(pgrep -o sshd)/fd`

Nell'output: 0 su `/dev/null` (un demone non ha tastiera); 1 e 2 sullo stesso `socket:[5606]`, lo stdout e lo stderr che systemd collega al journal; 6 e 7 su `socket:[5630]` e `socket:[5632]`, i socket di rete. Il numero fra parentesi è l'inode del socket, il suo identificativo nel kernel.

Domande a margine: sono link simbolici? Sì, *magic links* generati da procfs. Il socket è un file symlink? No: socket (struttura nella memoria del kernel), descrittore (numero nella tabella del processo) e link in `/proc` (finestra su quella tabella) sono tre cose diverse. Come lavora il kernel, ha file suoi? Vedi [[kernel#Dove vivono le cose del kernel|Kernel: dove vivono le cose del kernel]].

Esperimento: `nc -l 5300` in un terminale, `ls -l /proc/$(pgrep -n nc)/fd` nell'altro. `nc` ha 0, 1, 2 su `/dev/pts/0` (il terminale della sessione SSH, *pseudo-terminal slave*) e il socket sul 3, il descrittore libero più basso.

> **D5.** `nc` ascolta con un socket, `sshd` con due: perché?
> **R.** Uno per IPv4 e uno per IPv6: la famiglia si sceglie in `socket()`, e un socket ne ha una sola. ◐
> Prima risposta: «deve poter ricevere input», ma ogni socket in ascolto riceve dati. Sbloccato con le etichette `inet` e `inet6` di `lo` al passo 1.

**Comando** (su `deb_clone`, con `nc` ancora acceso): `ss -tlne`

Nell'output gli inode tornano: `ino:6097` è `nc`, `ino:5630` è `sshd` su `0.0.0.0:22`, `ino:5632` è `sshd` su `[::]:22` (`v6only:1`: solo IPv6). `cgroup:` dice chi possiede il socket (`ssh.service` o la sessione dell'utente 1000). Per un socket in ascolto `Send-Q` è la coda massima delle connessioni in attesa di `accept()` (128 per `sshd`, 1 per `nc`) e `Recv-Q` quante ce ne sono ora. Sorpresa: `nc` ascolta sulla 43147, non sulla 5300.

> **D6.** Chiesto `nc -l 5300`, il kernel gli ha dato la 43147: perché?
> **R.** Su Debian `nc` è di solito *netcat-traditional*, dove in ascolto la porta locale si dà con `-p` (`nc -l -p 5300`). Senza `-p`, `5300` viene preso come porta del cliente da accettare, e `nc` fa `bind()` con porta 0: il kernel sceglie una porta libera fra le *effimere* (`/proc/sys/net/ipv4/ip_local_port_range`). La versione *openbsd* invece accetta `nc -l 5300`. ❌ risposta chiesta («non so»).

**Comando** (su `deb_clone`): `readlink -f "$(command -v nc)"; cat /proc/sys/net/ipv4/ip_local_port_range`

Confermato: `/usr/bin/nc.traditional`, porte effimere `32768`-`60999`.

---

## 4. TCP e ICMP

> **D7.** Dalla Rocky, `nc 192.168.77.4 23`: sulla 23 della Debian nessuno ascolta. Cosa succede, chi risponde e cosa?
> **R.** Risponde il kernel della Debian: la porta è chiusa. ✅

**Spiegazione.** *TCP* = *Transmission Control Protocol* (Cerf e Kahn, 1974; RFC 793, 1981): protocollo a connessione, che garantisce ordine e consegna. La connessione si apre con la stretta di mano a tre: `SYN` (*synchronize*, «voglio parlare»), `SYN-ACK` (*acknowledge*, «ricevuto, anch'io»), `ACK`. Se sulla porta nessun socket è in ascolto, il kernel risponde con `RST` (*reset*) e il programma del cliente riceve «Connection refused» (`ECONNREFUSED`). Nessun programma della Debian ne sa nulla: fa tutto il kernel.

**Comando** (su `deb_clone`): `nc 127.0.0.1 23; echo "codice $?"`

Output: `(UNKNOWN) [127.0.0.1] 23 (telnet) : Connection refused`, codice 1. `(UNKNOWN)`: nessun nome trovato per l'indirizzo; `(telnet)`: il nome della porta preso da `/etc/services`; `Connection refused`: il `RST` del kernel; il codice 1 è ciò che uno script può controllare.

> **D8.** `ping 192.168.77.4` dalla Rocky riesce: cosa sai, e cosa non sai, della porta 23?
> **R.** Che la Debian è raggiungibile, ma non se la 23 è aperta. ✅

**Spiegazione.** *ICMP* = *Internet Control Message Protocol* (RFC 792, 1981): i messaggi di servizio del livello di rete, senza porte. `ping` (Mike Muuss, 1983, dal suono del sonar) manda un *echo request* e il kernel dell'altra macchina risponde *echo reply*, senza nessun programma. Dice che la macchina è accesa e la strada funziona; delle porte non dice nulla, perché per quelle serve TCP. E un firewall può bloccare ICMP: un ping fallito non prova che la macchina sia spenta.

---

## 5. Leggere `ss -tln` riga per riga

> **D9.** Sulla Debian `ss -tln` mostra `0.0.0.0:22`, `[::]:22` e `127.0.0.1:5432`. Dalla Rocky, quali porte troverà aperte lo scanner, e perché?
> **R.** La 22: la 5432 ascolta solo sul loopback. ✅

**Spiegazione.** La Rocky manda un `SYN` a `192.168.77.4`. Per la 22 il kernel trova il socket `0.0.0.0:22`, che vale anche per quell'indirizzo, e risponde `SYN-ACK` (quello `[::]:22` serve chi arriva in IPv6). Per la 5432 l'unico socket è legato a `127.0.0.1`, e il pacchetto arriva su `enp0s3`: nessun socket corrisponde, il kernel risponde `RST` e lo scanner la vede chiusa, come una porta dove non c'è niente. La 5432 è la porta di PostgreSQL: i database ascoltano spesso solo in locale proprio per questo.

Domanda a margine: differenza fra socket e descrittore, e il passo di `info bash` sulle redirezioni. Vedi [[file-descriptor#Descrittore e socket: il numero e la cosa|File descriptor: descrittore e socket]].

---

## Diario

### 2026-12-10 — passi 1-5

Le domande, le risposte e gli errori sono nei passi sopra. Errori: IP «della macchina» (D1), kernel che «deve sapere a che porta corrisponde ogni numero» (D4), due socket perché «deve ricevere input» (D5), versione di `nc` (D6, risposta chiesta). Domande a margine: socket e descrittore, come lavora il kernel, `info bash` sulle redirezioni.

## Sintesi

Lo scanner prova una porta e il kernel della macchina bersaglio risponde `SYN-ACK` o `RST`: dipende se c'è un socket in ascolto su quell'indirizzo e quella porta.

Le parole per arrivarci, dalle risposte della lezione:

- l'indirizzo IP sta sull'interfaccia: una macchina con Wi-Fi e cavo ne ha due (D1); quello di `lo` torna alla macchina stessa (D2);
- il kernel sa a quale programma consegnare dal numero di porta, nel livello di trasporto (D3);
- il programma chiede al kernel di mettersi in ascolto su una porta (D4), con un socket per IPv4 e uno per IPv6 (D5);
- se nessuno ascolta, risponde il kernel che la porta è chiusa (D7);
- `ping` dice che la macchina è raggiungibile, non se una porta è aperta (D8);
- da fuori si vedono `0.0.0.0` e `[::]`, non `127.0.0.1` (D9).

---

↑ [[00-home|Home]] · [[laboratorio-port-scanner|Laboratorio port scanner]]
