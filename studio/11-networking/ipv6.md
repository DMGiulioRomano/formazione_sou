---
tags:
  - networking
  - nota
aliases:
  - IPv6
---
# IPv6: da dove viene un indirizzo che nessuno ha scritto

IPv6 gira accanto a IPv4, sulle stesse schede, ed è acceso di serie. Sono due reti sullo stesso cavo: indirizzi, rotte, servizi in ascolto e regole del firewall si controllano **due volte**.

## Che tipo è

| Comincia per | Tipo | Fin dove vale | Chi lo crea |
|---|---|---|---|
| `fe80` | link-local | quel cavo, nessun router lo inoltra | la macchina, da sola, sempre |
| `fd` | ULA, interno | le tue reti | l'annuncio del router, o tu |
| `2` o `3` | globale | internet | l'annuncio del router, o tu |
| `ff` | multicast | dipende dalla seconda cifra: `ff02` è quel cavo | è un gruppo, non una macchina |
| `::1` | loopback | la macchina stessa | il kernel |
| `2001:db8` | documentazione | nessuna rete: solo la carta | — |

**Abbreviare:** in ogni gruppo via gli zeri davanti; la fila più lunga di gruppi a zero diventa `::`, una volta sola; lettere minuscole.

## Chi l'ha scritto

L'indirizzo è prefisso (64 bit) più identificativo di interfaccia (64 bit).

| La prima metà | viene da |
|---|---|
| `fe80::` | nessuno: è fissa |
| `fd…`, `2…` | un annuncio del router (`dynamic`, con una scadenza), o una configurazione (`forever`) |

| La seconda metà | viene da |
|---|---|
| ha `ff:fe` in mezzo | dal MAC, EUI-64: cambia con la scheda |
| sembra a caso, ed è sempre quella | da un segreto della macchina, RFC 7217: cambia con la rete o reinstallando |
| sembra a caso, ed è `temporary` | è un indirizzo temporaneo: cambia ogni giorno |
| è corta, come `::20` | da una persona |

## In IPv4 e in IPv6

| | In IPv4 | In IPv6 |
|---|---|---|
| Lunghezza | 32 bit | 128 bit |
| Trovare il MAC del vicino | ARP, in broadcast | NDP, dentro ICMPv6, in multicast |
| Tabella dei vicini | `ip neigh` | `ip -6 neigh` |
| Indirizzo automatico | DHCP: lo sceglie il server | SLAAC: lo sceglie il client, con il prefisso annunciato |
| Gateway | lo dice il DHCP | lo dice l'annuncio, ed è un `fe80` |
| Chi tiene l'elenco | il file dei lease | nessuno |
| Reti interne | `192.168.…`, `10.…`, con NAT verso internet | `fd…`, tirata a sorte; senza NAT |
| Nome → indirizzo | record A | record AAAA |
| «Tutti gli indirizzi» | `0.0.0.0` | `::`, che di solito prende anche IPv4 |
| Nell'URL | `http://192.168.20.20/` | `http://[fd24:7ae3:b111:20::20]/` |

## La scheda va detta

`fe80::/64` c'è su ogni scheda. Da solo, un link-local non dice da quale uscire:

```sh
ping fe80::a00:27ff:fe00:1e03%enp0s9
```

Il nome dopo `%` è la scheda **di chi parte**, e non viaggia nel pacchetto. Senza, il pacchetto non esce da nessuna scheda: `ping` avvisa e lo conta perso, `ssh` dice `Invalid argument`.

## Che cosa il firewall deve lasciar passare

In IPv4 ARP non passa dalle regole IP. In IPv6 i vicini si cercano con ICMPv6, che **passa da `input`**: una catena che scarta tutto spegne IPv6 sul cavo.

| Messaggio | Tipo | Dove | Se lo blocchi |
|---|---|---|---|
| Neighbor Solicitation, Advertisement | 135, 136 | `input` | nessuno trova più la macchina |
| Router Solicitation | 133 | `input` del router | i client aspettano il prossimo annuncio |
| Router Advertisement | 134 | `input` dei client | niente indirizzo, niente uscita |
| Packet Too Big | 2 | ovunque | i pacchetti grandi si perdono |
| Destination Unreachable, Time Exceeded, Parameter Problem | 1, 3, 4 | ovunque | gli errori diventano attese |
| Echo Request, Reply | 128, 129 | ovunque | la RFC 4890 chiede di lasciarli |

Gli errori (1-4) passano con `ct state related`. Gli altri vogliono una regola.

## Chi inoltra non ascolta

Con `net.ipv6.conf.all.forwarding = 1` il kernel smette di credere agli annunci degli altri e butta le rotte che ne aveva preso. Se un router deve ricevere il gateway da un annuncio, su quella scheda serve `accept_ra = 2`. Un client invece crede a chiunque si annunci sul suo cavo.

## Controllare un servizio

1. `ss -tln`: `0.0.0.0:80` ascolta **solo** in IPv4; `*:80` in tutti e due; `[::]:80` solo in IPv6.
2. Il nome ha un record AAAA? `dig AAAA nome`. Se c'è e il servizio non ascolta in IPv6, qualcuno perderà tempo.
3. Da fuori, separati: `curl -4`, `curl -6`.
4. Il firewall: una tabella `ip` vede solo IPv4; serve `inet`, oppure una gemella `ip6`. Una regola con `ip daddr` non vale per IPv6.

---

**Area:** [[mappa-networking|Networking]]  
**Fonte:** [[10-ipv6|Networking 10]]; RFC 4291, 4861, 4862, 4890, 5952  
**Vedi anche:** [[firewall|Il firewall]] · [[dhcp|DHCP]] · [[porte-tcp-udp|Porte, TCP e UDP]] · [[ip-addr|Leggere ip addr]]
