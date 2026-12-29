---
tags:
  - networking
  - nota
aliases:
  - DNS
---
# DNS: come un nome diventa un indirizzo

**DNS** (*Domain Name System*, «sistema dei nomi di dominio», RFC 1034 e 1035, 1987) è una base di dati divisa fra molti server, che lega i nomi agli indirizzi e ad altre informazioni. Ha preso il posto di `HOSTS.TXT`, un file unico che tutte le macchine della rete si copiavano.

La domanda da farsi davanti a un nome che non va è sempre la stessa: **chi ha risposto?**

## La catena

1. **L'applicazione** chiama la libreria C (`getaddrinfo`), non il DNS.
2. **NSS** legge la riga `hosts` di `/etc/nsswitch.conf` e interroga le fonti in ordine: `files` è `/etc/hosts`, `resolve` è `systemd-resolved`, `dns` è il DNS → [[nss-utenti|Da dove vengono gli utenti]].
3. **Il risolutore stub** (*stub*, «moncone») della macchina: non cerca da sé, passa la domanda al server scritto in `/etc/resolv.conf`. Può essere la libreria C, che non ha cache, o un servizio come `systemd-resolved`, che ce l'ha.
4. **Il server configurato**: risponde con dati suoi (server **autorevole**) o passa la domanda a un altro (**inoltro**), e tiene una copia della risposta.
5. **Il risolutore ricorsivo**, per i nomi di internet: parte dalla radice e scende, da destra a sinistra nel nome, fino al server che ha i dati.

## Prima l'indirizzo, poi il nome

| Domanda | Comando | Passa da |
|---|---|---|
| La rete funziona? | `curl http://192.168.20.20/`, `ping <indirizzo>` | nessun nome |
| Cosa ottiene l'applicazione? | `getent hosts <nome>` | NSS: file, risolutore, cache |
| Cosa dice quel server? | `dig @<server> <nome>` | solo quel server |

`dig` e l'applicazione possono dare risposte diverse sulla stessa macchina, e nessuno dei due mente: `dig` non legge `nsswitch.conf`, quindi salta `/etc/hosts` e le altre fonti. Se `getent` trova un nome e `dig` no, l'ha detto un file; se `dig` lo trova e `getent` no, l'applicazione sta chiedendo a qualcun altro.

`getent hosts` con un **indirizzo** cerca il nome (il PTR): un codice 2 dice che manca il record al contrario, non che la macchina non risponde. `getent ahosts` accetta l'indirizzo com'è e lo ristampa.

## Leggere `dig`

| Cosa | Dove | Vuol dire |
|---|---|---|
| Stato | `status:` | vedi sotto |
| Chi ha risposto | `SERVER:`, in fondo | l'indirizzo a cui `dig` ha chiesto. `127.0.0.53` è il risolutore della macchina: chi ha i dati sta più indietro |
| Dati suoi o riferiti | `aa` fra i `flags` | *authoritative answer*: il server è autorevole per quel nome. Senza `aa` la risposta viene di solito da un altro, o da una cache; `dnsmasq` però lo toglie anche ai suoi «non c'è» |
| Per quanto vale | secondo campo della risposta | il TTL, in secondi. Se scende da una domanda all'altra, stai leggendo una cache |

| Stato | Vuol dire | Dove si guarda |
|---|---|---|
| `NOERROR`, con una risposta | trovato | — |
| `NOERROR`, `ANSWER: 0` | il nome esiste, ma non con quel tipo di record | il tipo chiesto |
| `NXDOMAIN` (*non-existent domain*) | il nome non esiste, secondo chi ha risposto | il nome, e **a chi** è stato chiesto |
| `SERVFAIL` (*server failure*) | il server non è riuscito a saperlo | il server, e quelli a cui chiede lui |
| `REFUSED` | il server non vuole rispondere a te | la sua configurazione |
| `no servers could be reached` | nessuna risposta: non è uno stato del DNS | la rete, il firewall, il servizio |

L'applicazione appiattisce quasi tutto in una frase sola, `Could not resolve host` o `Name or service not known`: per distinguere serve `dig`.

## I record di tutti i giorni

- **A** e **AAAA**: l'indirizzo IPv4 e IPv6 di un nome.
- **PTR** (*pointer*): da un indirizzo al nome. È un record a parte, sotto `in-addr.arpa`: niente garantisce che dica l'inverso esatto dell'A.
- **CNAME** (*canonical name*): il nome è un altro nome per quello indicato. Si usa per dare a un servizio un nome diverso da quello della macchina.

## Il TTL

Per quanti secondi chi riceve la risposta può riusarla. Lo decide chi ha i dati. Non c'entra con il TTL di un pacchetto IP, che conta i router: [[03-il-router|Networking 03]].

- Cambiare un record vale subito sul server, e per gli altri quando scade la copia che hanno.
- Per spostare un servizio senza disservizio: accendi il nuovo accanto al vecchio; abbassa il TTL; **aspetta il TTL vecchio**; cambia il record; aspetta il TTL nuovo; spegni il vecchio; rialza il TTL.
- Anche un «non esiste» resta in cache (*negative caching*, RFC 2308), per il tempo scritto nel record SOA del dominio.
- Svuotare una cache: `resolvectl flush-caches` con `systemd-resolved`; riavviare `dnsmasq` su chi lo usa. Quelle degli altri non si svuotano, si aspettano.

## Chi scrive `/etc/resolv.conf`

`ls -l /etc/resolv.conf` e le sue prime righe dicono chi. Si cambia la configurazione di chi lo scrive, non il file.

| Sistema | Chi lo scrive | Dove si cambia il DNS |
|---|---|---|
| Arch con `systemd-resolved` | nessuno: è un collegamento a un file di `systemd-resolved`, con dentro sempre `127.0.0.53` | nel DHCP, o `DNS=` nel file `.network` della scheda; si legge con `resolvectl status` |
| Debian con `ifupdown` e `dhcpcd` | `dhcpcd`, a ogni lease | `/etc/dhcpcd.conf`, `static domain_name_servers=` sotto `interface` |
| Rocky | NetworkManager, a ogni attivazione, se almeno un profilo attivo ha un DNS: altrimenti a un'attivazione o a un riavvio lascia il file com'era | nel profilo, `nmcli connection modify <profilo> ipv4.dns <indirizzo>` |

Dipende da come è installata la macchina, non solo dalla distribuzione: prima si guarda, poi si cambia.

## Un dominio per la rete interna

`.internal` è riservato alle reti private dall'ICANN (2024), `home.arpa` alle reti di casa (RFC 8375). `.local` è di mDNS (RFC 6762): molti sistemi non lo chiedono al server DNS. Un sottodominio di un dominio che l'azienda possiede va sempre bene. Un suffisso inventato può essere assegnato a qualcuno domani.

---

**Area:** [[mappa-networking|Networking]]  
**Fonte:** [[06-dns|Networking 06]]; RFC 1034, 1035, 2308, 6762, 8375, 9499; `resolv.conf(5)`, `nsswitch.conf(5)`, `dnsmasq(8)`, `systemd-resolved.service(8)`  
**Vedi anche:** [[dhcp|DHCP]] · [[nss-utenti|Da dove vengono gli utenti]] · [[ss-porte|Leggere ss]]
