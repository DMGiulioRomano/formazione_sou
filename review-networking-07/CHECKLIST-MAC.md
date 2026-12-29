# Checklist per il Mac (Intel, 8 GB, VirtualBox 7.2)

Dalla voce più rischiosa. Non rivela il guasto.

1. **`LEZIONE=07 make rete-guasto`** dal Terminale: una sola richiesta di password, nessuna riga di errore prima di `Lezione 07: guasto pronto.`. Poi il sintomo è quello scritto: dalla Arch codice 7 e `Connection refused`, sulla Rocky la pagina.
2. **Le prove dal Mac al passo 5**: `curl` verso `192.168.56.20:8080` dà «no» con le prime due righe della tabella e la pagina con la terza. Il codice del «no» è 7 e arriva subito.
3. **Il primo minuto dopo `make rete-avvia`** (passo 5 e «Verifica» del guasto): quanto passa fra la prima risposta di SSH e la prima pagina del sito. Finché il sito sta partendo, dalla Arch si legge lo stesso `Connection refused` della bacheca.
4. **Il ritmo dei `SYN`** (passo 6): cinque in cinque secondi con il kernel della tua Arch. Se sono tre, a 1 e 3 secondi, il kernel è più vecchio di quello del testo.
5. **`.99` al passo 3**: `No route to host` dopo circa tre secondi, e sulla Debian gli ICMP di `192.168.10.1`.
6. **Le altre righe di `sudo ss -tlnp` sulla tua Rocky** (passo 1). Una riga con `*:porta`, per esempio `*:9090` di Cockpit, nella tabella degli indirizzi della PR non c'è.
7. **`firewall-cmd --list-all`** (passo 3): zona `public`, le schede `enp0s8` ed `enp0s9`, i servizi `cockpit dhcpv6-client http ssh`.
8. **`command -v man` sulla Arch** (passo 6): se la Arch è installata come nel laboratorio, con `pacstrap -K /mnt base linux`, il comando `man` non c'è.
9. **`make rete-spegni` e `make rete-avvia`** nel passo 5 e dopo il guasto: il sito torna da solo, la porta 8080 è ancora aperta nel firewall.
10. **`NOME=inizio-07 make rete-ripristina`** a VM spente, poi `make rete-avvia`: `curl http://sito.filiale.internal/` dalla Arch dà la pagina, e sulla Rocky non c'è `bacheca`.
