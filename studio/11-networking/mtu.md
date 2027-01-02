---
tags:
  - networking
  - nota
aliases:
  - MTU, MSS e Path MTU Discovery
---
# MTU: quanto può essere grande un pacchetto

I pacchetti piccoli passano e quelli grandi no: `ping` risponde, la porta è aperta, e la copia di un file si ferma a zero.

## Quattro nomi che si confondono

| Nome | Che cos'è | Di chi è | Dove si legge |
|---|---|---|---|
| **MTU** | byte del pacchetto IP intero, intestazioni comprese | di una scheda | `ip link` |
| **Path MTU** | la più piccola MTU del percorso | di un percorso | si misura: `ping -M do -s`, `tracepath` |
| **MSS** | byte di soli dati in un segmento TCP | di una connessione, per verso | nel `SYN` e nel `SYN-ACK`, con `tcpdump` |
| **DF** | un bit, non una misura: «non farmi a pezzi» | di un pacchetto | `tcpdump -v`, `flags [DF]` |

## I conti, in IPv4

- `ping -s` = MTU − 28 (20 di IP, 8 di ICMP). 1500 → 1472, 1400 → 1372.
- MSS annunciata = MTU − 40 (20 di IP, 20 di TCP). 1500 → 1460, 1400 → 1360.
- Dati veri in un segmento, su Linux = MSS − 12 di *timestamps*. 1460 → 1448, 1360 → 1348.
- In IPv6 l'intestazione IP è di 40 byte: 20 in meno su ogni riga.

## Chi avvisa

Un router con un pacchetto più grande dell'MTU di uscita: se DF è spento lo fa a pezzi, se è acceso lo scarta e scrive al mittente un ICMP 3/4, *frag needed*, con la misura giusta. Il kernel del mittente se la ricorda per 10 minuti, per destinazione: `ip route get` la mostra, `ip route flush cache` la toglie. Scrive solo chi ha un indirizzo e sa la misura, cioè un router **prima** del tratto stretto.

Chi spedisce impara; chi riceve no. Perciò la stessa copia può passare in un verso e fermarsi nell'altro.

## Quando l'avviso non arriva

| Perché | Sintomo |
|---|---|
| prima del tratto stretto non c'è un router: lo scarto lo fa il tunnel | si blocca un verso solo |
| un firewall ferma gli ICMP | si bloccano i due versi, e SSH si ferma a `expecting SSH2_MSG_KEX_ECDH_REPLY` |

In tutti e due i casi `tracepath` non vede il limite e riporta la misura della scheda. Resta la bisezione con `ping -M do -s`.

**Una prova sola non basta.** Linux annuncia un'MSS più bassa verso le destinazioni di cui ricorda la misura: la seconda copia può passare solo perché la prima ha insegnato qualcosa. Prima di ogni prova, `ip route flush cache`.

## I rimedi

| Rimedio | Ripara | Non ripara |
|---|---|---|
| lasciar passare gli ICMP di errore | ciò che incontra un router che sa la misura | il verso in cui nessuno può scrivere l'avviso |
| MTU giusta sulle macchine del tratto stretto | tutto ciò che parte da loro, e il TCP che ricevono | gli altri protocolli in arrivo, se gli ICMP sono fermi |
| morsetto sull'MSS nel router | le connessioni TCP nuove, senza toccare i capi | UDP, ICMP, e ogni tunnel che non è TCP |
| `tcp_mtu_probing=1` su chi spedisce | TCP, dopo qualche secondo perso a ogni connessione | la causa |

Il morsetto si scrive `tcp flags syn tcp option maxseg size set rt mtu`: con `rt mtu` il numero segue la scheda. Abbassa e non alza mai.

## Quanto toglie un tunnel

Da 1500, con IPv4 fuori: PPPoE 8, IP in IP 20, GRE 24, VXLAN 50, WireGuard 60 (80 con `wg-quick`, che conta IPv6). I tunnel si sommano. La tabella con le fonti è nella [[09-mtu|lezione 09]].

---

**Area:** [[mappa-networking|Networking]]  
**Fonte:** [[09-mtu|Networking 09]]; RFC 791, 1191, 2923, 2979, 4459, 4821, 6691, 9293; `ping(8)`, `tracepath(8)`, `nft(8)`, `ip-sysctl` del kernel  
**Vedi anche:** [[firewall|Il firewall]] · [[porte-tcp-udp|Porte, TCP e UDP]] · [[ip-addr|Leggere ip addr]]
