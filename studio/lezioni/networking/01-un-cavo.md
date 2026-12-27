---
tags:
  - lezione
  - networking
aliases:
  - Networking 01 — Due macchine, un cavo
---
# Networking 01 — Due macchine, un cavo

Due server nuovi, montati nello stesso armadio, non si vedono. Prima di sospettare indirizzi, rotte o firewall si guarda il livello più basso: la scheda, il cavo, lo switch, e il modo in cui una macchina trova l'altra sul cavo. Riferimenti: [[networking/00-percorso|Il percorso]], [[ip-addr|Leggere ip addr]], [[laboratorio-vm-headless-ssh|VM senza interfaccia]], `man ip-link`, `man ip-neighbour`, `man 7 arp`, `man tcpdump`. Le fonti, con le pagine, sono in fondo.

## La topologia

```text
                 Mac 192.168.56.1
                              │
 ─────┬───────────────────────┴────────────────────────┬───────  gestione 192.168.56.0/24
      │ enp0s8 .10                          enp0s8 .20 │
 ┌────┴───────┐                                  ┌─────┴──────┐
 │  net-arch  │ enp0s9                    enp0s9 │ net-rocky  │
 │   client   ├─────────────[ lan ]──────────────┤   server   │
 └────┬───────┘ .10                          .20 └─────┬──────┘
      │              192.168.10.0/24, dal passo 4      │
      ✕ enp0s3: NAT, cavo staccato                     ✕ enp0s3: NAT, cavo staccato
```

| VM | In questa lezione | `enp0s8`, gestione | `enp0s9`, `lan` |
|---|---|---|---|
| `net-arch` | accesa | `192.168.56.10` | `192.168.10.10/24`, dal passo 4 |
| `net-rocky` | accesa | `192.168.56.20` | `192.168.10.20/24`, dal passo 4 |
| `net-debian` | spenta | — | — |

**Stato di partenza.** L'istantanea `pronto` della [[networking/00-percorso#Preparare le macchine|preparazione]]: indirizzi fissi sulla rete di gestione, cavo NAT staccato al client e al server, nessun indirizzo su `lan`. Le schede 3 delle due VM sono sulla rete interna `lan`.

## Prima di cominciare

> [!example]- Sul Mac, con le VM spente
> ```sh
> make rete-stato
> QUALI="net-arch net-rocky" NOME=inizio-01 make rete-istantanea
> QUALI="net-arch net-rocky" make rete-avvia
> ```
>
> A VM spente l'istantanea salva solo dischi e configurazione, non la RAM. È il punto a cui tornare se qualcosa resta storto. Se `rete-stato` mostra VM accese, prima `make rete-spegni`, e ricontrolla: lo spegnimento richiede qualche secondo. Se `inizio-01` c'è già da un giro precedente, `rete-istantanea` la rifiuta: salta la riga e torna a quella, a VM spente, con `QUALI="net-arch net-rocky" NOME=inizio-01 make rete-ripristina`.

Poi apri tre terminali: il Mac; la Arch con `ssh remoto@192.168.56.10`, e `su -` per i comandi da root; la Rocky con `ssh remoto@192.168.56.20`, dove i comandi da root passano da `sudo`.

## La mappa

| # | Passo | Stato |
|---|---|---|
| 1 | Entrare dalla rete di gestione | — |
| 2 | Le schede | — |
| 3 | Il cavo e lo switch | — |
| 4 | Gli indirizzi | — |
| 5 | Il primo ping e i vicini | — |
| 6 | Dentro il cavo | — |
| 7 | Chi vede chi | — |
| G | Il guasto: dopo il cablaggio | — |

---

## 1. Entrare dalla rete di gestione

**Situazione.** I due server sono nell'armadio, tu sei alla scrivania, cioè al Mac. Li raggiungi dalla rete di gestione, separata da quella su cui lavoreranno. Prima di toccare qualcosa vuoi essere sicuro di parlare con la macchina giusta.

> [!info] Il contesto
> **Lo scenario.** Nei centri dati ogni server ha una scheda in più, su una rete riservata agli amministratori. Se la rete di lavoro si rompe, da lì si entra lo stesso.
> - **Rete di gestione** (in inglese *management network*): la rete da cui si amministrano le macchine. Qui è `gestione`, la rete host-only che comprende il Mac.
> - **Fuori banda** (*out-of-band*): la gestione viaggia su un canale diverso da quello del traffico normale, la «banda». Il contrario è *in banda*.
>
> **Perché conta.** Un comando lanciato sul server sbagliato è uno degli incidenti più comuni. La risposta di `hostname` è il primo controllo.

**Previsione.** Dal Mac lanci il primo ciclo qui sotto. Prima di lanciarlo: cosa stampa, riga per riga, e chi ha calcolato ogni parte della riga?

> [!example]- Sul Mac
> ```sh
> for h in 10 20; do ssh remoto@192.168.56.$h "echo $h: $(hostname)"; done
> ```
>
> Poi la versione che chiede nome e schede alle VM:
>
> ```sh
> for h in 10 20; do ssh remoto@192.168.56.$h 'hostname; ip -br link'; done
> ```
>
> Se `ssh` chiede di accettare la chiave della macchina, è la prima volta che entri da questo indirizzo: rispondi `yes`.

> [!check]- Verifica
> Il secondo ciclo stampa `net-arch` e poi `net-rocky`, ognuno con le sue schede. Se vedi il nome della VM di partenza, nella preparazione il nome non è stato cambiato.

---

## 2. Le schede

**Situazione.** Sei sulle due macchine. Prima di cercare un guasto fai l'inventario: quante schede di rete ha ogni server, quale va dove, quale ha il cavo.

> [!info] Il contesto
> **Lo scenario.** In un armadio i cavi si scambiano facilmente. Il sistemista confronta ciò che vede il sistema con lo schema del cablaggio.
> - **Interfaccia di rete**: il nome con cui il kernel presenta una scheda. In `enp0s9`, `en` sta per Ethernet, `p0` per il bus PCI 0, `s9` per lo slot 9: è un nome *prevedibile*, ricavato da dove sta la scheda.
> - **MAC** (*Media Access Control*, «controllo dell'accesso al mezzo»): l'indirizzo della scheda sul cavo, sei byte. I primi tre, l'**OUI** (*Organizationally Unique Identifier*), indicano il produttore: `08:00:27` è il blocco che usa VirtualBox.
> - **Portante** (*carrier*): il segnale che la scheda sente quando all'altro capo del cavo c'è qualcosa di acceso. `LOWER_UP` vuol dire che c'è, `NO-CARRIER` che manca.
>
> **Perché conta.** Nomi e MAC collegano lo schema alla macchina. Il kit dà MAC parlanti: in `08:00:27:00:0a:03`, `0a` è la VM numero 10 e `03` la scheda 3.

**Previsione.** Su ciascuna VM: quante righe stamperà `ip -br link`, e in che stato sarà `enp0s3`, la scheda del NAT con il cavo staccato?

> [!example]- Sulla Arch
> ```sh
> ip -br link
> networkctl list
> ```

> [!example]- Sulla Rocky
> ```sh
> ip -br link
> nmcli device
> ```
>
> `networkctl` e `nmcli` mostrano le stesse schede viste dal servizio che le gestisce: `systemd-networkd` sulla Arch, NetworkManager sulla Rocky.

> [!check]- Verifica
> L'ultimo byte di ogni MAC è il numero della scheda: `01` per `enp0s3`, `03` per `enp0s9`. Il penultimo è `0a` sulla Arch e `14` sulla Rocky. Se le schede non si chiamano da `enp0s3` a `enp0s9`, annota i nomi veri e usali al posto di quelli della lezione. Sulla Rocky, `nmcli device` mostra `enp0s9` in `connecting (getting IP configuration)` con il profilo `Wired connection 1` («Connessione via cavo 1» se la Rocky è in italiano), oppure `disconnected` senza profilo: NetworkManager chiede un indirizzo in DHCP, e su `lan` nessuno glielo dà; dopo quattro tentativi di circa 45 secondi smette per cinque minuti, poi riprova. Il passo 4 cambia le cose.

---

## 3. Il cavo e lo switch

**Situazione.** In un armadio il primo sospetto è un cavo staccato. Lo provochi tu: dal Mac stacchi il cavo virtuale della scheda 3 della Rocky, e guardi cosa succede ai due capi.

> [!info] Il contesto
> **Lo scenario.** Due server «nello stesso armadio» di solito non hanno un cavo che li unisce: ognuno ha il suo cavo verso uno switch.
> - **Switch** (inglese, «commutatore»): l'apparato che riceve una trama da una porta e la inoltra verso la porta del destinatario. Impara dove sta chi leggendo i MAC di provenienza.
> - **Trama** (*frame*): il pacchetto come viaggia sul cavo, con in testa i MAC di destinazione e di provenienza.
> - **Rete interna** di VirtualBox (*intnet*): uno switch virtuale identificato solo da un nome. Le schede con lo stesso nome finiscono sullo stesso switch.
>
> **Perché conta.** Il cavo è il controllo più rapido, e si esclude per primo.

**Previsione.** Stacchi il cavo della scheda 3 della Rocky. Cosa cambierà nella riga di `enp0s9` sulla Rocky? E in quella della Arch?

> [!example]- Sulla Rocky: lascialo acceso
> ```sh
> ip monitor link dev enp0s9
> ```

> [!example]- Sul Mac: stacca
> ```sh
> VBoxManage controlvm net-rocky setlinkstate3 off
> ```

> [!example]- Sulla Arch, a cavo staccato
> ```sh
> ip -br link show enp0s9
> ```

> [!example]- Sul Mac: riattacca
> ```sh
> VBoxManage controlvm net-rocky setlinkstate3 on
> ```

> [!example]- Sulla Rocky: ferma `ip monitor`, poi
> ```sh
> ip -br link show enp0s9
> sudo journalctl -k -n 30 | grep enp0s9
> ```
>
> Le righe del giornale le scrive il *driver*, la parte del kernel che comanda la scheda.

> [!check]- Verifica
> A cavo riattaccato, sulla Rocky `enp0s9` è di nuovo `UP` con `LOWER_UP`. Nel giornale del kernel ci sono le righe del driver per lo stacco e per il riattacco: con la Intel PRO/1000 che VirtualBox propone per Linux, il cui driver si chiama `e1000`, sono `e1000: enp0s9 NIC Link is Down` e `e1000: enp0s9 NIC Link is Up 1000 Mbps Full Duplex`. Anche NetworkManager se ne accorge: a cavo staccato `nmcli device` mostra `enp0s9` come `unavailable`, e al riattacco riattiva il profilo e ricomincia a chiedere l'indirizzo.

---

## 4. Gli indirizzi

**Situazione.** I cavi sono a posto. Ora ogni server riceve il suo indirizzo sulla rete `lan`, in modo permanente: resterà anche per la lezione 02.

> [!info] Il contesto
> **Lo scenario.** Su un server l'indirizzo si scrive in un file di configurazione, non solo con un comando: deve sopravvivere al riavvio.
> - **Indirizzo IP** (*Internet Protocol*): l'indirizzo di una macchina nella rete, quattro byte. Il MAC vale solo sul cavo; l'IP serve anche per arrivare da altre reti.
> - **Prefisso** (`/24`): quanti bit dell'indirizzo indicano la rete. La lezione 02 lo smonta pezzo per pezzo.
> - **Tabella di instradamento** (*routing table*): le regole con cui il kernel sceglie da quale scheda fa uscire un pacchetto. `ip route` la mostra.
>
> **Perché conta.** Ogni distribuzione ha il suo servizio di rete, ma alla fine tutti chiedono le stesse cose al kernel. `ip` mostra ciò che il kernel ha davvero.

**Previsione.** Dopo aver dato l'indirizzo a `enp0s9`, in `ip route` compare una riga nuova. Cosa dice, e chi l'ha aggiunta?

> [!example]- Sulla Arch, come root
> ```sh
> printf '[Match]\nName=enp0s9\n\n[Network]\nAddress=192.168.10.10/24\n' \
>     > /etc/systemd/network/10-lan.network
> networkctl reload
> ip -br addr show enp0s9
> ip route
> ```
>
> Come per la rete di gestione: il nome inizia con `10`, così il file viene prima di `20-wired.network`, che vale per tutte le schede `en*`.

> [!example]- Sulla Rocky
> ```sh
> sudo nmcli connection add type ethernet ifname enp0s9 con-name lan \
>     ipv4.method manual ipv4.addresses 192.168.10.20/24 \
>     connection.autoconnect-priority 10
> sudo nmcli connection up lan
> ip -br addr show enp0s9
> ip route
> ```

> [!check]- Verifica
> `ip -br addr show enp0s9` mostra `192.168.10.10/24` sulla Arch e `192.168.10.20/24` sulla Rocky. In `ip route`, su tutte e due, non c'è una riga `default`. Sulla Rocky la riga di `192.168.10.0/24` finisce con `metric` e un numero, 101 se hai seguito il percorso: NetworkManager dà a ogni scheda Ethernet attiva un numero diverso, da 100 in su, e `ip addr show enp0s9` mostra l'indirizzo con `noprefixroute`: tienine conto nella risposta alla previsione.

---

## 5. Il primo ping e i vicini

**Situazione.** Gli indirizzi ci sono. La Arch non ha mai parlato con la Rocky: ne conosce l'IP, non il MAC. Eppure ogni trama sul cavo deve portare il MAC di destinazione.

> [!info] Il contesto
> **Lo scenario.** Ogni macchina tiene una rubrica dei vicini, con IP e MAC delle macchine sul suo stesso cavo. Se una voce manca o è sbagliata, il traffico si ferma anche quando tutto il resto è giusto.
> - **ARP** (*Address Resolution Protocol*, «protocollo di risoluzione degli indirizzi»): chiede a tutto il cavo «chi ha questo IP?» e ascolta la risposta. È descritto nella RFC 826, del 1982.
> - **Vicino** (*neighbour*): una macchina raggiungibile direttamente, senza router di mezzo. La rubrica è la *tabella dei vicini*, detta anche cache ARP.
> - **NUD** (*Neighbour Unreachability Detection*): il controllo con cui Linux decide se una voce è ancora buona. Gli stati come `REACHABLE` e `STALE` sono i suoi; il nome viene da IPv6 (RFC 4861).
>
> **Perché conta.** `ip neigh` è il primo posto in cui si vede se due macchine sullo stesso cavo si sono trovate.

**Previsione.** Prima del ping la tabella della Arch non ha la Rocky. Dopo un ping, cosa conterrà? E un minuto dopo, senza altro traffico fra le due?

> [!example]- Sulla Arch
> ```sh
> ip neigh show dev enp0s9
> ping -c 3 192.168.10.20
> ip neigh show dev enp0s9
> ```
>
> Aspetta un minuto senza mandare altro alla Rocky, poi:
>
> ```sh
> ip neigh show dev enp0s9
> ```

> [!example]- Sulla Rocky
> ```sh
> ip neigh show dev enp0s9
> ```
>
> Le righe che iniziano con `fe80::` sono vicini IPv6: arrivano con la lezione 10.

> [!check]- Verifica
> Il ping risponde. La voce della Rocky nella tabella della Arch ha il MAC `08:00:27:00:14:03`.

---

## 6. Dentro il cavo

**Situazione.** Vuoi vedere le trame che ARP e ping si scambiano, una per una, con i loro MAC.

> [!info] Il contesto
> **Lo scenario.** Quando due macchine dovrebbero parlarsi e non lo fanno, si ascolta il cavo: ciò che passa davvero toglie ogni dubbio.
> - **`tcpdump`**: cattura le trame che passano da una scheda e le stampa, una per riga. È nato nel 1988 al Lawrence Berkeley Laboratory; la sua libreria di cattura, `libpcap`, è la stessa che usa Wireshark.
> - **Broadcast** (inglese, «trasmissione a tutti»): una trama per tutte le schede del cavo. Il suo MAC di destinazione è `ff:ff:ff:ff:ff:ff`. `tcpdump` lo scrive così o con la parola `Broadcast`, secondo la versione: quello della Rocky usa la parola.
> - **EtherType**: il campo della trama che dice cosa trasporta, per esempio ARP o IPv4.
>
> **Perché conta.** Con `-e` `tcpdump` mostra i MAC, cioè il livello del cavo. Senza, vedresti solo gli indirizzi IP.

**Previsione.** Svuoti le tabelle dei vicini sulle due macchine, poi la Arch fa due ping alla Rocky. Sulla Rocky, quali trame vedrai, in che ordine, e quali avranno come destinazione `ff:ff:ff:ff:ff:ff`?

> [!example]- Sulla Rocky: lascialo acceso
> ```sh
> sudo ip neigh flush dev enp0s9
> sudo tcpdump -n -e -i enp0s9 arp or icmp
> ```

> [!example]- Sulla Arch, come root
> ```sh
> ip neigh flush dev enp0s9
> ping -c 2 192.168.10.20
> ```

> [!example]- Sulla Rocky, una decina di secondi dopo il ping
> Ferma `tcpdump`.

> [!check]- Verifica
> Confronta le righe con la tua previsione, una per una: MAC di provenienza e di destinazione, `ARP` o `IPv4`, e dopo quanti secondi arriva ciascuna (la prima colonna è l'ora). Quando fermi `tcpdump`, stampa tre righe di conteggio: trame catturate, ricevute dal filtro, scartate dal kernel. Se non le vedi, guarda cosa dice `jobs`.

---

## 7. Chi vede chi

**Situazione.** Il banco ha tre tipi di rete: NAT, interna e host-only. Prima di fidarti, controlli chi raggiunge chi, Mac compreso.

> [!info] Il contesto
> **Lo scenario.** Ogni rete del banco imita un pezzo di ufficio: la rete di lavoro, quella di gestione, l'uscita verso internet.
> - **NAT** (*Network Address Translation*, «traduzione degli indirizzi di rete»): per ogni VM VirtualBox fa un piccolo router privato, `10.0.2.2`, che la fa uscire con l'indirizzo del Mac.
> - **Rete interna**: solo le VM collegate allo stesso nome. Il Mac non ne fa parte.
> - **Host-only** («solo con l'host»): le VM e il Mac, che è l'*host*, la macchina che le ospita. Nessun'altra.
>
> **Perché conta.** Un ping fallisce in modi diversi, e il modo dice dove si è fermato.

**Previsione.** Per ognuno dei quattro ping qui sotto, prima di lanciarlo: risponde, si perde in silenzio o dà subito un errore? E perché?

> [!example]- Sul Mac
> ```sh
> ping -c 2 192.168.56.20
> ping -c 2 192.168.10.20
> route -n get 192.168.56.20
> route -n get 192.168.10.20
> ```

> [!example]- Sulla Arch
> ```sh
> ping -c 2 192.168.56.1
> ping -c 2 10.0.2.2
> ```

> [!check]- Verifica
> La riga `interface:` di `route -n get` dice da quale scheda del Mac uscirebbe ogni pacchetto: confrontala con gli esiti dei due ping del Mac.

---

## Il guasto: dopo il cablaggio

**Situazione.** Nel fine settimana un tecnico ha rifatto il cablaggio dell'armadio. Lunedì la Arch non raggiunge più la Rocky. Il tecnico giura di non aver toccato le configurazioni dei server, e in effetti nessuno è entrato nelle VM.

> [!info] Il contesto
> **Lo scenario.** Un intervento nell'armadio e un guasto il giorno dopo: il legame sembra ovvio, il punto preciso no. Il tecnico ha controllato che le spie delle porte fossero accese, e se n'è andato.
> - **Armadio** (*rack*): il mobile con server, switch e pannelli di prese, in file da 19 pollici.
> - **Pannello di permutazione** (*patch panel*): la fila di prese dove arrivano i cavi dalle stanze. Cavi corti, i *patch*, le collegano alle porte dello switch.
> - **Spia di collegamento** (*link LED*): la luce della porta che si accende quando c'è la portante.
>
> **Perché conta.** Il messaggio di errore e la tabella dei vicini dicono a quale livello si è fermata la rete. Da lì si sceglie dove guardare.

> [!example]- Sul Mac: prepara il guasto
> ```sh
> LEZIONE=01 make rete-guasto
> ```
>
> Non aprire `lab/networking/guasti/01.sh`: è la soluzione.

**Il sintomo.** Dalla Arch:

```sh
ping -c 15 192.168.10.20
```

Guarda tutte le righe fino alla fine: i primi secondi e gli ultimi non si somigliano.

**Compito.** Trova il punto in cui si interrompe la strada fra le due macchine, riparalo e dimostra che funziona. Nessun file dentro le VM va cambiato: le configurazioni dei server sono giuste. Valgono «Indizi» e «Comandi e soluzioni» della Modalità problema: niente soluzione, un indizio alla volta.

**Verifica.** Dalla Arch `ping -c 2 192.168.10.20` risponde. Dalla Rocky `ping -c 2 192.168.10.10` risponde. Sulla Rocky, qualche secondo dopo, `ip neigh show dev enp0s9` ha la Arch in `REACHABLE`.

> [!question]- Indizio 1
> Chi scrive il messaggio che vedi nel ping, la Rocky o la Arch? In quel momento, cosa dice `ip neigh` della Rocky?

> [!question]- Indizio 2
> Le richieste ARP della Arch partono? Arrivano alla Rocky? Ascolta con `tcpdump` ai due capi, nello stesso momento, mentre la Arch fa il ping.

> [!question]- Indizio 3
> Cavo collegato e indirizzi giusti su tutte e due, eppure le trame non arrivano. Cosa c'è fra i due cavi, e da dove si comanda? Ripensa al passo 3.

> [!question]- Indizio 4
> Nel banco quello switch è una rete interna di VirtualBox. Quale comando del kit mostra a quale rete è attaccata ogni scheda? Per cambiare la rete di una scheda a VM accesa, leggi la sezione 15.12.2.14 del manuale.

**Dopo.** Una domanda alla volta, a guasto risolto.

1. Chi ha scritto «Destination Host Unreachable»? Dopo quante richieste ARP senza risposta, e in che stato era la voce della Rocky in quel momento?
2. Di solito la Arch ricorda ancora il MAC della Rocky (voce `STALE`), e i primi ping dopo il guasto si perdono per qualche secondo senza messaggi. Cosa fa la Arch in quei secondi, e in quali stati passa la voce? Se il messaggio è comparso fin dal primo ping, prevedilo.
3. In un ufficio vero, a cosa corrisponde il guasto che hai trovato? E quale osservazione dentro le VM ti ha messo sulla strada giusta?
4. Dalla Arch lancia `ping -c 1 192.168.10.200`, poi, per avere la sola voce della Rocky, `ip neigh | grep 192.168.10.2`. Cosa stampa in più, e perché? Quale comando di `ip` fa lo stesso senza sorprese?

---

## Tornare allo stato di partenza

- Il guasto lo togli con il comando che hai trovato: la lezione finisce con il banco sano.
- Gli indirizzi di `lan` del passo 4 restano: la lezione 02 parte da qui.
- Poi spegni le VM.

> [!example]- Sul Mac
> ```sh
> make rete-spegni
> ```

Se qualcosa resta storto, torna all'inizio della lezione. L'istantanea riporta le VM com'erano, configurazione di VirtualBox compresa, ma toglie anche gli indirizzi del passo 4, da rifare.

> [!example]- Sul Mac, a VM spente
> ```sh
> QUALI="net-arch net-rocky" NOME=inizio-01 make rete-ripristina
> ```

## Da verificare al primo giro

Ho collaudato i comandi dei passi 2-7 e il guasto in network namespace: due macchine finte collegate a un bridge Linux, che fa da switch. Lì si comportano come descritto. La parte della Rocky (passi 2-6) l'ho rifatta in emulazione, con una Rocky 9.9 da immagine cloud: ciò che si è visto è nei passi 2, 3, 4 e 6. Sulle VM restano da vedere:

- Cosa mostra `networkctl list` sulla Arch per `enp0s9` prima del passo 4. Probabilmente `systemd-networkd` ci prova in DHCP, per via di `20-wired.network`.
- Che sulla Rocky vera i messaggi del driver, `nmcli` e `ip route` siano quelli visti in emulazione.
- Su macOS: il nome della scheda della rete `gestione` in `route -n get`, e cosa stampa `ping` per le risposte che non arrivano. Se il firewall di macOS è in modalità invisibile, il Mac non risponde al ping della Arch.
- Se la rete di casa usa anch'essa `192.168.10.0/24`, il ping del Mac a `192.168.10.20` finisce su una macchina di casa: dimmelo.
- Che il guasto dia gli stessi sintomi del collaudo.

## Fonti

- *VirtualBox 7.2 User Guide*: §9.3, «Introduction to Networking Modes», con la tabella 6 (pp. 145-146); §9.8, «Internal Networking» (p. 153); §15.12.2.13-14, `controlvm … setlinkstateN` e `nicN` (p. 313).
- Pagine di manuale: `ip-link(8)`, `ip-monitor(8)`, `ip-neighbour(8)` per i nomi degli stati (`nud`), `arp(7)` per i loro tempi, `tcpdump(1)`, `pcap-filter(7)`, `systemd.net-naming-scheme(7)` per i nomi `en`, `p`, `s`.
- ArchWiki, «Network configuration», §3, «Network interfaces»: nomi prevedibili, `ip link`, il flag `UP`. ArchWiki, «systemd-networkd», §3.3, «Wired adapter using a static IP».
- Documentazione Rocky Linux, «Network Configuration»: `nmcli`, `ip addr`.
- RFC 826, *An Ethernet Address Resolution Protocol* (1982). RFC 4861, §7.3, per gli stati di NUD.
- Peterson e Davie, *Computer Networks: A Systems Approach*, edizione libera online: cap. 2, Ethernet; cap. 3, «Switched Ethernet», per i *learning bridge* e le VLAN.
- Dordal, *An Introduction to Computer Networks*: cap. 2, Ethernet e switch; cap. 7, la sezione su ARP.
- Spunto per i passi 5 e 6: il laboratorio Wireshark «Ethernet and ARP» di Kurose e Ross.

## Diario

Domande numerate, risposte e correzioni dei passi. Per il guasto: sintomi, ipotesi, indizi usati e cosa me l'ha fatto capire.

## Sintesi

Da scrivere a lezione finita, con le tue parole.

---

→ [[02-indirizzi-maschere|Lezione 02 — Indirizzi e maschere]] · ↑ [[networking/00-percorso|Il percorso]] · [[mappa-networking|Networking]]
