# Checklist per il Mac (Intel, 8 GB, VirtualBox 7.2)

Dalla voce più rischiosa. Non rivela il guasto.

1. **Il DNS che VirtualBox consegna** («Prima di cominciare», passi 2 e 5). Sulla Debian, `cat /etc/resolv.conf`: annota la riga `nameserver` con l'indirizzo IPv4. Se ce n'è una seconda con un indirizzo IPv6, la prima riga del file nomina anche `enp0s3.ra`. Dopo il passo 5 il primo `nameserver` deve essere `127.0.0.1`, e `getent hosts sito.filiale.internal` deve rispondere.
2. **Lo stesso file sulla Rocky** (passo 2). `dig` risponde `NXDOMAIN`, o `no servers could be reached` con codice 9: la lezione li prevede tutti e due. Se il primo `nameserver` è IPv6, `dig` passa da solo al secondo.
3. **La tua rete lascia uscire il DNS verso `1.1.1.1`?** («Prima di cominciare»). Se no, valgono i paragrafi per le reti che lo bloccano, e in `nomi.conf` va l'altro indirizzo.
4. **`LEZIONE=06 make rete-guasto`** dal Terminale: una sola richiesta di password, nessuna riga di errore prima di `Lezione 06: guasto pronto.`. Poi il sintomo è quello scritto, sulla Rocky e sulla Arch.
5. **`dnsmasq` dopo il riavvio** (passo 7): `systemctl is-active dnsmasq` sulla Debian dice `active`. Ascolta su due schede, che all'accensione devono esserci già tutte e due.
6. **Le righe `hosts` di `nsswitch.conf`** (passi 2 e 4) sulle tue tre macchine, installate a mano: `files dns…` sulla Rocky e sulla Debian, `mymachines resolve…` sulla Arch, come nella tabella di `nss-utenti.md`.
7. **Chi scrive `/etc/resolv.conf`** (passo 5): la prima riga dice `dhcpcd` sulla Debian e `NetworkManager` sulla Rocky, ed esiste `/etc/dhcpcd.conf`.
8. **Il trasloco** (passo 7): di fretta, il ciclo resta a `000` per due minuti al massimo; con metodo, nessun `000`.
9. **Un nome di internet** (passo 8): il `1.1.1.1` vero, qui era finto. Lo stato è `NOERROR`, senza `aa`, e la seconda volta il TTL è più basso.
10. **`NOME=inizio-06 make rete-ripristina`** a VM spente: riaccese, `getent hosts sito.filiale.internal` sulla Arch dà codice 2.
