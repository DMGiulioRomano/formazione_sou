---
tags:
  - networking
  - nota
aliases:
  - DHCP
---
# DHCP: come una macchina riceve l'indirizzo

**DHCP** (*Dynamic Host Configuration Protocol*, RFC 2131, 1997; erede di BOOTP, 1985) assegna a una macchina appena accesa indirizzo, maschera, gateway e DNS, senza configurarli a mano.

## Lo scambio

Quattro messaggi UDP, dal client (porta 68) al server (porta 67). Il client non ha ancora un indirizzo, quindi i primi viaggiano in broadcast: *Discover* (c'è un server?), *Offer* (ti propongo `.7`), *Request* (prendo `.7`), *Ack* (confermato). In sigla DORA.

L'indirizzo è concesso in **lease** (affitto): vale per una durata, e il client lo rinnova prima che scada. Il server tiene l'elenco dei lease; il client conserva il suo su disco e al riavvio chiede di nuovo lo stesso indirizzo.

## Chi è il client per il server

Il server riconosce un client dal **client identifier** (opzione 61), se il client lo manda; altrimenti dal MAC (`chaddr`) del pacchetto.

- Lo genera il **programma client DHCP**, nello spazio utente, non il kernel: `dhcpcd`, `dhclient`, NetworkManager, systemd-networkd. Il kernel trasmette i pacchetti, il protocollo lo fa il programma.
- Forme comuni: `01` + MAC (deriva dalla scheda, NetworkManager su Rocky); `ff` + IAID + **DUID** (RFC 4361, `dhcpcd` su Debian). Il DUID (*DHCP Unique Identifier*) di tipo LLT contiene un orario e un MAC, e viene **generato al primo avvio e salvato su disco** (`/var/lib/dhcpcd/duid`).
- Conseguenza: reinstallare il sistema cancella il DUID. Stessa VM, stessa scheda, stesso MAC, ma per il server è un client nuovo, che riceve un indirizzo nuovo. Il vecchio indirizzo resta legato al vecchio identificativo. Lo stesso DUID copiato in un clone fa invece passare due macchine per una sola.

## Prenotazione contro indirizzo statico

- **Prenotazione DHCP** (*reservation*): il server dà sempre lo stesso indirizzo a un client, riconosciuto da qualcosa che non cambia. In VirtualBox è legata al **MAC** della scheda (`VBoxManage dhcpserver modify --network=… --mac-address=… --fixed-address=…`), quindi sopravvive alla reinstallazione.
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
**Fonte:** esercizio track 1 step 5; [[2026-12|ripasso del 2026-12-21]]  
**Vedi anche:** [[nat-port-forwarding|NAT e inoltro di porta]] · [[clonazione-vm-cloud-init|Clonazione VM e cloud-init]]
