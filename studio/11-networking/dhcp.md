---
tags:
  - networking
  - nota
aliases:
  - DHCP
---
# DHCP: come una macchina riceve l'indirizzo

**DHCP** (*Dynamic Host Configuration Protocol*, «protocollo di configurazione dinamica delle macchine», RFC 2131, 1997; erede di BOOTP, 1985) assegna a una macchina appena accesa indirizzo, maschera, gateway e DNS, senza configurarli a mano.

## Lo scambio

Quattro messaggi UDP fra il client (porta 68) e il server (porta 67). In sigla DORA:

| Messaggio | Da → a | Dice | Come viaggia |
|---|---|---|---|
| *Discover* | client → tutti | c'è un server? | broadcast: il client non ha un indirizzo e non sa chi sia il server |
| *Offer* | server → client | ti propongo `.100` | al MAC del client, se il client accetta risposte unicast; altrimenti broadcast |
| *Request* | client → tutti | prendo `.100` da quel server | broadcast, anche se ora il server è noto: gli altri server che hanno fatto un'offerta sanno così di riprendersela |
| *Ack* | server → client | confermato, per tot secondi | come l'Offer |

Il client dice se può ricevere un unicast prima di avere un indirizzo: è il flag *broadcast* nell'intestazione del suo messaggio (RFC 2131, 4.1). Con il flag a 0 il server scrive la trama per il MAC del client (`chaddr`), senza chiedere niente con ARP: nessuno potrebbe rispondergli.

Altri due messaggi si incontrano spesso: *Nak*, il server rifiuta l'indirizzo chiesto e il client ricomincia dal Discover; *Release*, il client restituisce l'indirizzo.

## Il lease

L'indirizzo è concesso in **lease** (affitto): vale per una durata, e il client lo rinnova prima che scada. Il server tiene l'elenco dei lease.

- **T1**, a metà della durata: *renewing*. Il client manda un Request **unicast** al server che gli ha dato il lease. Un Ack fa ripartire il conto.
- **T2**, ai sette ottavi: *rebinding*. Il server non ha risposto: il client manda il Request in **broadcast**, a chiunque possa rinnovarlo.
- **Scadenza:** il client toglie l'indirizzo dalla scheda e ricomincia dal Discover.

T1 e T2 si spostano un po' a caso, perché i client non tornino tutti insieme: lo fa il client (`systemd-networkd`, al massimo un secondo) e lo può fare il server (`dnsmasq`, a ogni rinnovo, fino a un ottavo di T1). Due conseguenze pratiche: un server DHCP spento non si nota subito, e una modifica alla sua configurazione arriva ai client solo al rinnovo.

Senza server e senza lease, ogni sistema fa a modo suo. macOS e Windows si danno da soli un indirizzo `169.254.x.x` (*link-local*, RFC 3927): vederlo su una scheda vuol dire «ho chiesto e nessuno ha risposto». systemd-networkd, se non gli si chiede altro, lascia la scheda senza indirizzo IPv4.

## Chi è il client per il server

Il server riconosce un client dal **client identifier** (opzione 61), se il client lo manda; altrimenti dal MAC (`chaddr`) del pacchetto.

- Lo genera il **programma client DHCP**, nello spazio utente, non il kernel: `dhcpcd`, `dhclient`, NetworkManager, systemd-networkd. Il kernel trasmette i pacchetti, il protocollo lo fa il programma.
- Due forme comuni: `01` + MAC, che dipende solo dalla scheda; `ff` + **IAID** + **DUID** (RFC 4361). Il DUID (*DHCP Unique Identifier*) identifica la macchina, l'IAID (*Identity Association Identifier*) la scheda dentro la macchina.

| Programma | Client identifier | Da dove viene | Un clone con un MAC nuovo |
|---|---|---|---|
| `systemd-networkd` (Arch) | `ff` + IAID + DUID | il DUID si ricava dal `machine-id`; l'IAID dal nome della scheda | **lo stesso** dell'originale, finché il `machine-id` è lo stesso |
| `dhcpcd` (Debian 13, con `ifupdown`) | `ff` + IAID + DUID | il DUID è creato al primo avvio (orario + MAC) e salvato in `/var/lib/dhcpcd/duid`; l'IAID sono gli ultimi quattro byte del MAC | diverso, ma solo per l'IAID: il DUID è copiato |
| NetworkManager (Rocky 9) | `01` + MAC | la scheda | diverso |

Visto con `tcpdump -v` (`Client-ID (61)`) sulle versioni della lezione [[05-dhcp|Networking 05]]. Ogni programma permette di cambiare la forma nella sua configurazione, quindi prima di fidarsi della tabella si guarda un pacchetto.

Reinstallare il sistema cambia il DUID: stessa VM, stesso MAC, ma per il server è un client nuovo, che riceve un indirizzo nuovo. Il vecchio indirizzo resta legato al vecchio identificativo. Clonare fa l'opposto: se l'identificativo intero è scritto sul disco, due macchine passano per una sola, e ricevono lo stesso indirizzo. Per systemd-networkd la cura è un `machine-id` nuovo: [[clonazione-vm-cloud-init|Clonazione VM e cloud-init]].

## Prenotazione contro indirizzo statico

- **Prenotazione DHCP** (*reservation*): il server dà sempre lo stesso indirizzo a un client, riconosciuto da qualcosa che non cambia. In VirtualBox è legata al **MAC** della scheda (`VBoxManage dhcpserver modify --network=… --mac-address=… --fixed-address=…`), quindi sopravvive alla reinstallazione. In `dnsmasq` è `dhcp-host=<MAC>,<indirizzo>`; al posto del MAC accetta un client identifier (`id:…`) o il nome che il client dichiara. L'indirizzo prenotato può stare fuori dall'intervallo di `dhcp-range`, purché nella stessa rete.
- **Indirizzo statico:** scritto nella configurazione di rete della macchina; il DHCP non c'entra.

## Il caso del banco (2026-12-14)

`~/Library/VirtualBox/labnet-Dhcpd.leases`, scheda `08:00:27:c0:0a:c0` della Debian:

| id | indirizzo | chi |
|---|---|---|
| `ff27c00ac0` `0001 0001 32abf5e0 080027b6a14f` | `.4`, rilasciato | vecchio sistema: DUID del 2026-12-09, con il MAC della VM da cui era clonato |
| `01080027c00ac0` | `.6`, scaduto | l'installer, `01` + MAC |
| `ff27c00ac0` `0001 0001 32b2ceed 080027c00ac0` | `.7` | sistema reinstallato: DUID nuovo, del 2026-12-14 16:59 |

Stesso MAC, tre identificativi, tre client per il server. Con la prenotazione per MAC su `.4` il problema è sparito.

---

**Area:** [[mappa-networking|Networking]]  
**Fonte:** esercizio track 1 step 5; [[2026-12|ripasso del 2026-12-21]]; [[05-dhcp|Networking 05]]; RFC 2131, 2132 e 4361; `networkd.conf(5)`, `dnsmasq(8)`  
**Vedi anche:** [[nat-port-forwarding|NAT e inoltro di porta]] · [[clonazione-vm-cloud-init|Clonazione VM e cloud-init]]
