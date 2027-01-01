# Checklist per il Mac (Intel, 8 GB, VirtualBox 7.2)

Sul banco della review il Mac era un Linux e VirtualBox era simulato. Queste cose si vedono solo sul Mac vero.

- [ ] **La finestra di una VM accesa senza finestra** («Prima di cominciare»): doppio clic su `net-debian` in VirtualBox, entra come `remoto`. Provalo prima del passo 3, che ti chiude fuori apposta.
- [ ] **Passo 3:** il primo `ssh` scade con `Operation timed out`, codice 255. Il ritorno scatta dopo 60 secondi e `ssh` rientra senza toccare la console.
- [ ] **Passo 3, `regole prova` con le regole sbagliate:** dopo tre minuti `regole tieni` risponde `Nessuna prova in corso`.
- [ ] **Passi 4 e 10, porta 2230:** codice 255, qualunque sia la frase.
- [ ] **Passo 4, il DHCP:** `renewing` e `0` senza la regola, `bound` e una riga `DHCPACK` con la regola.
- [ ] **Passi 5 e 8, i contatori:** se in fondo a `forward`, o sulla regola per internet, c'è qualche pacchetto in più, guarda se è l'ora: `sudo tcpdump -n -i enp0s10 udp port 123` sulla Debian.
- [ ] **Passo 9, il sito dal Mac su `192.168.56.20`:** codice 7. `firewall-cmd --get-active-zones` dà due zone, e `nmcli -g connection.zone connection show gestione` stampa `gestione`.
- [ ] **Passo 10:** dopo `rete-spegni` e `rete-avvia` gli esiti di `prove.sh` sono quelli della tabella.
- [ ] **`LEZIONE=08 make rete-guasto`** (bash 3.2 di macOS): finisce con `guasto pronto`, e sulla Arch cambia una riga sola di `prove.sh`.
- [ ] **Il guasto rifatto** dopo averlo riparato: di nuovo `guasto pronto`, senza tornare all'istantanea.
- [ ] **`NOME=inizio-08 make rete-ripristina`**, a VM spente: riaccese le VM, `prove.sh` non c'è più e il router non filtra.
