---
tags:
  - comandi
  - nota
aliases:
  - Leggere ss
---
# Leggere `ss`

**`ss`** sta per *socket statistics*: mostra i socket, cioè i punti di connessione aperti dai programmi. Fa parte di *iproute2* e sostituisce `netstat`.

```sh
ss -tln
```

- **`t`**: solo TCP.
- **`l`**: solo in ascolto (*listening*).
- **`n`**: indirizzi e porte in numeri (*numeric*).
- **`u`** al posto di `t`: UDP. Lo stato è `UNCONN` (*unconnected*), perché UDP non ha connessioni da aspettare.
- **`p`**: il programma e il suo PID (*process*); per quelli degli altri utenti serve `sudo`.
- **`'sport = :80'`** in fondo: solo i socket di quella porta locale.

Se lo schermo taglia l'output:

```sh
ss -tln | awk '{print $1, $4}'
```

## Colonne su una porta in ascolto

- **`State`**: `LISTEN`, in attesa di connessioni.
- **`Recv-Q`**: connessioni arrivate e non ancora accettate dal programma.
- **`Send-Q`**: massimo di connessioni che possono restare in coda.
- **`Local Address:Port`**: dove il programma ascolta.

## Leggere l'indirizzo

| Indirizzo | Da dove è raggiungibile |
|---|---|
| `0.0.0.0` | tutti gli indirizzi IPv4 della macchina |
| `[::]` | tutti gli indirizzi IPv6 della macchina |
| `*` | tutti, IPv4 e IPv6: un socket IPv6 che riceve anche le chiamate IPv4 (*dual-stack*) |
| un indirizzo della macchina, come `192.168.20.20` | solo chi chiama quell'indirizzo: dalla macchina stessa, `127.0.0.1` non risponde |
| `127.0.0.1`, `127.0.0.53` | solo dalla macchina stessa |

Da fuori, un servizio che ascolta solo in locale è uguale a uno spento: tutti e due danno «connessione rifiutata» → [[porte-tcp-udp|Porte, TCP e UDP]].

## Esempio: Arch con `sshd` e `systemd-resolved`

```text
LISTEN 127.0.0.53%lo:53
LISTEN 127.0.0.54:53
LISTEN 0.0.0.0:5355
LISTEN [::]:5355
LISTEN 0.0.0.0:22
LISTEN [::]:22
```

- **`:22`**: `sshd`.
- **`:53`**: DNS di `systemd-resolved`, solo locale. `%lo` indica l'interfaccia di loopback.
- **`:5355`**: LLMNR (*Link-Local Multicast Name Resolution*), risoluzione dei nomi nella rete locale, sempre di `systemd-resolved`.

## Ridurre la superficie d'attacco

La **superficie d'attacco** è ciò che si può raggiungere da fuori: ogni programma in ascolto è codice in più che può avere un bug. `ss -tln` la mostra, una riga per socket. Per ogni riga, nell'ordine:

1. **Serve?** Se no, si ferma e si disabilita: `systemctl disable --now nome`.
2. **Serve solo alla macchina stessa?** Si mette in ascolto su `127.0.0.1`, nella configurazione del programma (per MariaDB `bind-address`).
3. **Serve solo ad alcuni?** Si limita chi arriva alla porta con il firewall. In firewalld le regole stanno nelle zone, che si assegnano a interfacce o indirizzi di origine, non a un servizio.
4. **Serve a tutti?** Resta aperta e si tiene aggiornata.

---

↑ [[mappa-comandi|Comandi]] · [[00-home|Home]]
