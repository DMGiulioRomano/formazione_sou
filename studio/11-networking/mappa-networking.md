---
tags:
  - networking
  - mappa
aliases:
  - Networking
---
# Networking

Le reti, dal cavo al servizio: come si parlano le macchine, e come si trova il punto in cui smettono di farlo. Si impara sul banco di VM del [[networking/00-percorso|percorso]].

## Le note

Arrivano con le lezioni del percorso: un concetto per nota, collegata dalla lezione in cui nasce.

- [[dhcp|DHCP]] — i quattro messaggi, lease e rinnovo, chi è il client per il server, prenotazioni
- [[dns|DNS]] — la catena dal nome all'indirizzo, leggere `dig`, il TTL di un record, chi scrive `/etc/resolv.conf`
- [[porte-tcp-udp|Porte, TCP e UDP]] — i quattro esiti di una connessione e chi ha risposto, l'indirizzo di ascolto, il silenzio di UDP, l'ordine dei controlli
- [[firewall|Il firewall]] — da quale catena passa un pacchetto, l'ordine di lettura delle regole, lo stato delle connessioni, `drop` o `reject`, cambiare le regole da lontano
- [[ipv6|IPv6]] — che tipo di indirizzo è e chi l'ha scritto, la tabella «in IPv4 / in IPv6», la scheda nei link-local, i messaggi ICMPv6 che il firewall deve lasciar passare

## Le note di rete in altre aree

- [[ip-addr|Leggere ip addr]] — interfacce, stato e indirizzi
- [[ss-porte|Leggere ss]] — porte in ascolto e indirizzi
- [[ssh|Come funziona SSH]] — client, server, nome utente e chiavi
- [[nat-port-forwarding|NAT e inoltro di porta]] — perché il Mac non raggiunge la VM e come farlo entrare
- [[clonazione-vm-cloud-init|Clonazione VM e cloud-init]] — cosa cambiare dopo un clone (`machine-id`, chiavi SSH, nome), come per le VM del banco
- [[namespaces-cgroups|Namespaces e cgroups]] — il namespace di rete, su cui poggiano i container
- [[nss-utenti|Da dove vengono gli utenti]] — `nsswitch.conf`, che decide anche dove si cercano i nomi delle macchine

## Lezioni e laboratori

- [[networking/00-percorso|Networking — Il percorso]] — un client, un router e un server, dal cavo al firewall
- [[01-un-cavo|Networking 01 — Due macchine, un cavo]] — schede, portante, switch, ARP e `tcpdump -e`
- [[02-indirizzi-maschere|Networking 02 — Indirizzi e maschere]] — prefisso e maschera, sul cavo o no (`ip route get`), un server che non risponde a tutti
- [[03-il-router|Networking 03 — Il router]] — gateway, inoltro e TTL, `traceroute`, pacchetti che partono e non tornano
- [[04-il-nat|Networking 04 — Il NAT fatto da te]] — `masquerade` con nftables, la tabella delle connessioni, le porte effimere, le regole che restano dopo un riavvio
- [[05-dhcp|Networking 05 — DHCP]] — `dnsmasq` sul router, lo scambio visto con `tcpdump`, rinnovo e scadenza, due cloni con lo stesso indirizzo, `machine-id`, prenotazioni
- [[06-dns|Networking 06 — DNS]] — «chi ha risposto a questo nome?»: `/etc/hosts`, `dig` e `getent`, un server per la filiale, la cache, spostare un sito senza disservizio
- [[07-porte-tcp-udp|Networking 07 — Porte, TCP e UDP]] — riuscita, rifiutata, irraggiungibile, scaduta: leggere il messaggio e la cattura, `ss`, cambiare l'indirizzo di ascolto di un servizio, UDP
- [[08-firewall|Networking 08 — Il firewall]] — l'inventario del traffico, un firewall con stato in nftables scritto una regola alla volta, il ritorno automatico, trovare la regola che scarta, `firewalld` sul server
- [[10-ipv6|Networking 10 — IPv6]] — l'indirizzo che nessuno ha scritto, i vicini senza ARP, un router che si annuncia con `dnsmasq`, lo stesso sito e lo stesso firewall provati due volte
- [[laboratorio-vm-headless-ssh|VM senza interfaccia e accesso via SSH]] — NAT, inoltro di porta, `sshd`
- [[laboratorio-port-scanner|Port scanner con nc]] — due VM in rete e uno script che trova le porte aperte
- [[27-rotte-ping|Scripting 27 — Rotte e ping]] — da che parte escono i pacchetti, e in quale punto si fermano
- [[21-rete|Scripting 21 — Rete]] — script che aspettano un servizio e controllano siti e certificati

---

↑ [[00-home|Home]]
