---
tags:
  - lezione
  - networking
aliases:
  - Networking 09 — MTU
---
# Networking 09 — MTU

Nel fine settimana il server della filiale ha traslocato. La rete `srv` adesso arriva fino a lui attraverso un tunnel del fornitore: ogni tuo pacchetto viaggia chiuso dentro un altro, e per i tuoi resta un po' meno posto. Lunedì `ping` risponde, il sito si apre, con SSH si entra. Poi qualcuno copia un file dal server, e la copia si ferma a zero. In questa lezione misuri quanti byte passano, scopri chi dovrebbe avvisare quando sono troppi, e vedi che cosa succede quando l'avviso non arriva. Riferimenti: [[networking/00-percorso|Il percorso]], [[08-firewall|Networking 08]], [[03-il-router|Networking 03]], [[07-porte-tcp-udp|Networking 07]], [[mtu|MTU, MSS e Path MTU Discovery]], `man ping`, `man tracepath`, `man nft`. Le fonti, con le pagine, sono in fondo.

## La topologia

```mermaid
flowchart TD
    MAC["Mac<br/>192.168.56.1"] --- GES(["rete gestione<br/>192.168.56.0/24"])
    GES ---|"enp0s8 .10"| ARCH["net-arch<br/>client"]
    GES ---|"enp0s8 .30"| DEB["net-debian<br/>router"]
    GES ---|"enp0s8 .20"| ROCKY["net-rocky<br/>server"]
    ARCH ---|"enp0s9 .10"| LAN(["rete lan<br/>192.168.10.0/24"])
    DEB ---|"enp0s9 .1"| LAN
    DEB ---|"enp0s10 .1"| SRV(["rete srv<br/>192.168.20.0/24<br/>dentro il tunnel: più stretta"])
    ROCKY ---|"enp0s9 .20"| SRV
    DEB -->|"enp0s3"| NET(["NAT di VirtualBox,<br/>internet"])
```

| VM | In questa lezione | `enp0s8`, gestione | `enp0s9` | `enp0s10` |
|---|---|---|---|---|
| `net-arch` | il client: misura, copia, riceve gli avvisi | `192.168.56.10` | `lan`, `192.168.10.10/24` | — |
| `net-debian` | il router: sta sul bordo del tunnel | `192.168.56.30` | `lan`, `192.168.10.1/24` | `srv`, `192.168.20.1/24` |
| `net-rocky` | il server: del tunnel nessuno gli ha detto niente | `192.168.56.20` | `srv`, `192.168.20.20/24` | — |

**Stato di partenza.** Lo «Stato finale» della [[08-firewall|lezione 08]]: le regole del router in `/etc/nftables.conf`, `firewalld` sulla Rocky con due zone, `~/prove.sh` su Arch e Rocky. `net-arch2` resta spenta. Alla fine torni qui: le dimensioni e le regole che cambi in questa lezione non restano.

**Cosa serve da internet.** Niente: i comandi ci sono già.

**La rete di gestione non cambia.** Il tunnel sta fra il router e `srv`. Da `gestione` entri nelle tre VM come sempre, qualunque cosa si blocchi.

## Prima di cominciare

> [!example]- Sul Mac, con le VM spente
> ```sh
> make rete-stato
> NOME=inizio-09 make rete-istantanea
> make rete-avvia
> ```
>
> `rete-stato` deve dare tutte le VM `poweroff`. Se `inizio-09` c'è già da un giro precedente, `rete-istantanea` la rifiuta: salta la riga e torna a quella, a VM spente, con `NOME=inizio-09 make rete-ripristina`.

Apri quattro terminali: il Mac; la Arch, con `ssh remoto@192.168.56.10` e poi `su -`; la Rocky, con `ssh remoto@192.168.56.20`; la Debian, con `ssh remoto@192.168.56.30`. **Sulla Arch in questa lezione lavori sempre da root**, copie comprese: prima di quasi ogni prova va vuotata una memoria del kernel, solo root può farlo, e su quella macchina `sudo` non c'è.

**Una chiave per la lezione.** Le copie le ripeti tante volte, e alcune le lanci da uno script che non può scrivere una password.

> [!example]- Sulla Arch: la chiave, e un nome corto per la Rocky
> ```sh
> ssh-keygen -q -t ed25519 -N '' -C lezione09 -f ~/.ssh/lezione09
> ssh-copy-id -i ~/.ssh/lezione09.pub remoto@192.168.20.20
> cat >> ~/.ssh/config << 'FINE'
> # lezione 09
> Host rocky
>   HostName 192.168.20.20
>   User remoto
>   IdentityFile ~/.ssh/lezione09
>   BatchMode yes
> # fine lezione 09
> FINE
> ```
>
> `ssh-copy-id` mette la chiave pubblica fra quelle che la Rocky accetta: ti chiede `yes`, se root non è mai entrato lì, e la password di `remoto`. Da qui `ssh rocky` vale `ssh -i ~/.ssh/lezione09 remoto@192.168.20.20`, e lo stesso nome lo capisce `scp`. `BatchMode yes` (*batch*, lavoro senza nessuno davanti) gli vieta di chiedere password: se la chiave non va bene ottieni subito un errore, non una domanda.

> [!example]- Sulla Arch: due file da cinque milioni di byte, e le due copie
> ```sh
> head -c 5000000 /dev/urandom > grande
> ssh rocky 'head -c 5000000 /dev/urandom > grande'
> scp grande rocky:copia; echo "codice $?"
> scp rocky:grande copia; echo "codice $?"
> ```

> [!example]- Sulla Rocky: lo stesso file anche nel sito
> ```sh
> sudo cp ~/grande /srv/sito/grande
> ```

**Un permesso per la Arch.** Al passo 5 lascerai a metà parecchi accessi SSH. Un `sshd` recente, dopo qualche accesso mai finito, chiude la porta per un po' all'indirizzo da cui arrivano: sono i *per-source penalties*, «castighi per mittente». Le tue prove direbbero «errore» per un motivo che non è l'MTU. Per la durata della lezione la Arch è esentata.

> [!example]- Sulla Rocky: niente castighi per `192.168.10.10`
> ```sh
> echo 'PerSourcePenaltyExemptList 192.168.10.10' | sudo tee /etc/ssh/sshd_config.d/10-lezione09.conf
> sudo sshd -t && sudo systemctl reload sshd; echo "codice $?"
> ```
>
> Se `sshd -t` risponde `Bad configuration option`, il tuo `sshd` è più vecchio della 9.8 e di castighi non ne dà: cancella il file e vai avanti.

> [!check]- Verifica
> Le due copie finiscono, `codice 0`. È lo stato di venerdì: **prima del trasloco i file grandi passavano**, in tutte e due le direzioni.
>
> Dalla Arch ogni `ssh` e ogni `scp` può cominciare con tre righe, `WARNING: connection is not using a post-quantum key exchange algorithm`. Le scrive OpenSSH dalla versione 10.1 quando il server non conosce lo scambio di chiavi più nuovo. Qui non c'entra: saltale.

**Il trasloco.** I cavi di VirtualBox non hanno una misura: portano pacchetti di qualunque grandezza. Il tunnel quindi lo imiti sul router, con un servizio che fa due cose. Dice alla scheda verso `srv` quanto è grande il pacchetto più grande che può mandare: è ciò che il fornitore avrebbe configurato su quel router. E scarta in silenzio, in entrata da `srv`, tutto ciò che supera la misura: è ciò che farebbe il tunnel, prima ancora che il pacchetto arrivi al router.

> [!example]- Sulla Debian: la strettoia
> ```sh
> sudo tee /etc/systemd/system/strettoia.service << 'FINE'
> [Unit]
> Description=Imita il tunnel del fornitore fra il router e srv
> After=networking.service
>
> [Service]
> Type=oneshot
> RemainAfterExit=yes
> ExecStart=/usr/sbin/ip link set enp0s10 mtu 0x578
> ExecStart=/usr/sbin/tc qdisc add dev enp0s10 clsact
> ExecStart=/usr/sbin/tc filter add dev enp0s10 ingress matchall action police mtu 0x586 conform-exceed drop
> ExecStop=/usr/sbin/tc qdisc del dev enp0s10 clsact
> ExecStop=/usr/sbin/ip link set enp0s10 mtu 1500
>
> [Install]
> WantedBy=multi-user.target
> FINE
> sudo systemctl daemon-reload
> sudo systemctl enable --now strettoia
> systemctl is-active strettoia
> ```
>
> I due numeri sono in esadecimale apposta: **la misura la trovi tu**, da fuori, come faresti con un tunnel vero. Questo servizio è la scena, non una cosa da imparare. Non è nemmeno un rimedio possibile: il tunnel è del fornitore e non si tocca. `enable` lo fa ripartire anche dopo un riavvio.

> [!check]- Verifica
> `active`. Sulla Arch e sulla Rocky lancia `bash ~remoto/prove.sh`: gli esiti sono quelli del passo 10 della lezione 08, uno per uno. **Per quelle prove non è successo niente**, e chi ha fatto il trasloco ha guardato solo quelle.

**Se rifai un passo.** Il kernel della Arch ricorda per dieci minuti le misure che scopre, e la seconda volta una prova può dare un esito diverso dalla prima. Per ripartire da zero c'è `ip route flush cache`, da root: trovi la riga dentro ogni riquadro in cui serve. Sul router e sulla Rocky, finché il passo non te lo dice, non cambi niente.

## La mappa

| # | Passo | Stato |
|---|---|---|
| 1 | Quanti byte passano | — |
| 2 | Chi lo dice | — |
| 3 | La misura che TCP annuncia | — |
| 4 | La copia che si blocca | — |
| 5 | L'avviso che non arriva | — |
| 6 | I rimedi, uno alla volta | — |
| 7 | Scegliere, e difendere la scelta | — |
| G | Il guasto: la pagina si apre, il file no | — |

---

## 1. Quanti byte passano

**Situazione.** Il fornitore ha scritto «il collegamento è attivo, `ping` risponde». Un `ping` normale porta 56 byte. Prima di parlare di tunnel vuoi un numero: il pacchetto più grande che arriva fino alla Rocky e torna.

> [!info] Il contesto
> **Lo scenario.** Succede con ogni VPN, con le reti dei container, con una linea cambiata di notte: il collegamento funziona, e si prova con messaggi piccoli. Il collaudo che manca è quello con un messaggio grande, e costa un comando.
> - **MTU** (*Maximum Transmission Unit*, «la più grande unità che si trasmette»): quanti byte può avere un pacchetto IP per uscire da una scheda in un pezzo solo. È una proprietà della **scheda**, e si legge in `ip link`. Su Ethernet è 1500 (RFC 894).
> - **Path MTU**, «MTU del percorso»: la più piccola fra quelle che il pacchetto incontra. Non la scrive nessuno da nessuna parte: si misura.
> - **Bisezione:** cercare un numero dimezzando ogni volta l'intervallo. Fra 1000 e 2000 bastano dieci prove.
>
> **Perché conta.** «La rete è lenta» è un'opinione. «Passano 1372 byte e non 1373» è una misura, e con quella il fornitore risponde.

Scrivi una funzione che dice solo sì o no. L'errore di `ping` c'è, e qui lo nascondi apposta: lo leggi al passo 2.

> [!example]- Sulla Arch
> ```sh
> passa() {
>   ip route flush cache
>   if ping -q -M do -c 1 -W 2 -s "$1" "$2" > /dev/null 2>&1; then echo "$1 passa"; else echo "$1 non passa"; fi
> }
> ```
>
> `-s` (*size*) è quanti byte di dati mettere nel messaggio. `-M do` vuol dire «scopri la misura del percorso»: il pacchetto parte con il divieto di farlo a pezzi, e se non ci sta qualcuno lo deve scartare. Il primo argomento è la dimensione, il secondo la destinazione.

**Previsione.** La scheda della Arch ha MTU 1500: controlla con `ip link show enp0s9`. Verso il router, che sta sulla stessa rete, `passa 1500 192.168.10.1` che cosa dirà? Qual è il numero più grande che passa? E verso la Rocky?

> [!example]- Sulla Arch: verso il router
> ```sh
> passa 1400 192.168.10.1
> passa 1500 192.168.10.1
> ```

Uno passa e uno no: il limite sta in mezzo. Prova 1450, poi il punto a metà dalla parte giusta, e avanti così finché trovi due numeri **consecutivi**, uno che passa e uno che non passa. Poi rifai tutto verso la Rocky, partendo da 1000 e 1500.

> [!example]- Sulla Arch: verso la Rocky
> ```sh
> passa 1000 192.168.20.20
> passa 1500 192.168.20.20
> ```

> [!check]- Verifica
> | Verso | Passa | Non passa |
> |---|---|---|
> | router, `192.168.10.1` | 1472 | 1473 |
> | Rocky, `192.168.20.20` | 1372 | 1373 |
>
> Se ripeti, i numeri non cambiano. Nella `lan` il limite non è 1500 come dice la scheda: ne mancano 28. Verso la Rocky ne mancano altri 100.

**Dove sono finiti i 28 byte.** `-s` conta i dati, l'MTU conta il pacchetto intero. In mezzo ci sono le **intestazioni** (*header*): le etichette che ogni protocollo mette davanti a ciò che trasporta. Questa figura tiene insieme tutte le misure della lezione.

```mermaid
flowchart LR
    subgraph TR["trama Ethernet: 1514 byte"]
        direction LR
        E["intestazione<br/>Ethernet<br/><b>14</b>"]
        subgraph PA["pacchetto IP = MTU: 1500 byte sulla scheda, 1400 nel tunnel"]
            direction LR
            I["intestazione IP<br/><b>20</b><br/>qui sta il bit DF"]
            subgraph TC["se porta TCP"]
                direction LR
                T["intestazione TCP<br/><b>20</b>"] --- DT["dati = MSS<br/><b>1460</b><br/>nel tunnel <b>1360</b>"]
            end
            subgraph IC["se porta un ping"]
                direction LR
                P["intestazione ICMP<br/><b>8</b>"] --- DP["dati = ping -s<br/><b>1472</b><br/>nel tunnel <b>1372</b>"]
            end
        end
    end
    E --- I
    I --- T
    I --- P
```

- **MTU** comprende l'intestazione IP e tutto ciò che viene dopo. Non comprende i 14 byte di Ethernet.
- Con `ping`: 1472 + 8 di ICMP + 20 di IP = 1500. Verso la Rocky: 1372 + 8 + 20 = **1400**. È la misura del tunnel.
- **MSS** e **DF** sono due nomi che incontri fra poco, e si confondono con l'MTU: il primo conta solo i dati di TCP, il secondo è un bit, non una misura.

> [!warning] Il ping misura l'andata **e** il ritorno
> La Rocky risponde con gli stessi byte che ha ricevuto. Se 1372 passa, passa nei due sensi. Se 1373 non torna, non sai ancora in quale dei due sensi si è perso.

---

## 2. Chi lo dice

**Situazione.** Hai il numero. Adesso togli il velo: quando il pacchetto non ci sta, qualcuno lo sa e te lo scrive. Vuoi vedere chi, e con quale messaggio.

> [!info] Il contesto
> **Lo scenario.** Nella lezione 03 hai visto il router mandare indietro un errore ICMP quando scadeva il TTL. È lo stesso ufficio reclami, con un altro modulo. Su internet lo usano tutti, a ogni connessione, senza che nessuno se ne accorga.
> - **Frammentare:** dividere un pacchetto in pacchetti più piccoli, ognuno con la sua intestazione IP, che il destinatario ricompone. In IPv4 lo può fare anche un router lungo la strada.
> - **Bit DF** (*Don't Fragment*, «non frammentare»): un bit nell'intestazione IP. Se è acceso, chi non riesce a far passare il pacchetto lo deve scartare (RFC 791).
> - **Frag needed** (*fragmentation needed and DF set*): l'ICMP di tipo 3, «destinazione irraggiungibile», con codice 4: «andava fatto a pezzi, e me l'hai vietato». Dal 1990 porta anche la misura giusta.
> - ***Path MTU Discovery***, **PMTUD**, «scoperta dell'MTU del percorso»: mandare tutto con DF acceso e rimpicciolire quando arriva quel messaggio (RFC 1191).
>
> **Perché conta.** È un metodo che funziona grazie a un messaggio d'errore. Chi lo ferma perché «gli ICMP non servono» non vede nessun danno subito.

**Previsione.** Mandi tre `ping` da 1472 byte di dati verso la Rocky, vietando i pezzi. Chi risponde al primo, la Rocky o il router? E al secondo, che parte un secondo dopo?

> [!example]- Sulla Debian: guarda gli ICMP dalla parte della `lan`
> ```sh
> sudo timeout 30 tcpdump -n -v -i enp0s9 icmp
> ```
>
> Ogni cattura di questa lezione si ferma da sola dopo trenta secondi: lanciala e passa subito all'altro terminale. Se alla fine dice `0 packets captured`, hai fatto tardi: ripeti tutti e due i riquadri.

> [!example]- Sulla Arch, intanto
> ```sh
> ip route flush cache
> ping -M do -c 3 -W 2 -s 1472 192.168.20.20
> ip route get 192.168.20.20
> ```

> [!check]- Verifica
> Sulla Arch:
>
> ```text
> PING 192.168.20.20 (192.168.20.20) 1472(1500) bytes of data.
> From 192.168.10.1 icmp_seq=1 Frag needed and DF set (mtu = 1400)
> ping: sendmsg: Message too long
> ping: sendmsg: Message too long
> …
> 192.168.20.20 via 192.168.10.1 dev enp0s9 src 192.168.10.10 uid 0
>     cache expires 596sec mtu 1400
> ```
>
> Al primo risponde **il router**, `192.168.10.1`: «servivano dei pezzi e DF era acceso; la misura è 1400». È il numero che hai trovato a mano. Il secondo e il terzo non sono nemmeno partiti: `tcpdump` sul router non li vede. Li ferma il kernel della Arch, che ha preso nota. La nota è nelle ultime due righe: la misura, `mtu 1400`, e i secondi per cui vale ancora.
>
> Sulla Debian i pacchetti sono due. Nel primo leggi `flags [DF]` e `length 1500`. Nel secondo `192.168.20.20 unreachable - need to frag (mtu 1400)`: dentro ci sono anche i primi byte del pacchetto scartato, così chi lo riceve sa di quale conversazione si parla.

**Ripeti subito**, senza la riga con `flush`: il messaggio del router non c'è più, e leggi `Message too long` già dal primo. **Non si è rotto niente: la Arch lo sapeva già.** È la prima ragione per cui due prove uguali danno esiti diversi; la seconda la trovi al passo 4. Di serie la nota dura 600 secondi (`net.ipv4.route.mtu_expires`), poi il kernel riprova in grande.

**La stessa decisione, disegnata.** Dalle RFC 791 e 1812, controllata con le prove di questo passo:

```mermaid
flowchart TD
    A(["un pacchetto deve uscire<br/>da una scheda del router"]) --> B{"È più grande<br/>dell'MTU della scheda?"}
    B -->|"no"| C["lo manda"]
    B -->|"sì"| D{"Il bit DF<br/>è acceso?"}
    D -->|"no"| F["lo fa a pezzi<br/>e li manda"]
    D -->|"sì"| G["lo scarta e scrive al mittente:<br/>ICMP 3/4, con la misura giusta"]
    G --> H["il kernel del mittente<br/>se la segna per 10 minuti"]
```

**E se i pezzi li permetti?** `-M dont` spegne DF.

> [!example]- Sulla Debian: adesso dalla parte di `srv`
> ```sh
> sudo timeout 30 tcpdump -n -v -i enp0s10 icmp
> ```

> [!example]- Sulla Arch, intanto
> ```sh
> ip route flush cache
> ping -M dont -c 1 -W 2 -s 1472 192.168.20.20
> ```

> [!check]- Verifica
> Il router ha diviso la richiesta: due pacchetti con lo stesso `id`, il primo `offset 0, flags [+], … length 1396`, il secondo `offset 1376, flags [none], … length 124`. Il `+` vuol dire «ne seguono altri». Il primo non è di 1400 perché l'`offset`, la posizione di ogni pezzo, si conta a gruppi di otto byte: 1376 è il multiplo di otto più grande che ci sta.
>
> Eppure `ping` dice `100% packet loss`. La richiesta è arrivata, e la Rocky ha risposto: `tcpdump` mostra anche la sua risposta, **intera, da 1500**. Ma sulla Arch non arriva. Chi la scarta, e perché nessuno protesta, è il passo 4.

Frammentare funziona, e si evita: se si perde un pezzo va rimandato tutto, e molti firewall i pezzi li scartano. Per questo Linux accende DF su ogni pacchetto TCP.

**Il secondo metodo.** `tracepath` segue il percorso come `traceroute`, e mentre lo segue misura: parte con pacchetti grandi, con DF acceso, e si rimpicciolisce a ogni *frag needed*.

**Previsione.** A quale dei due salti comparirà il numero nuovo? E sarà uguale al tuo?

> [!example]- Sulla Arch
> ```sh
> ip route flush cache
> tracepath -n 192.168.20.20
> ```

> [!check]- Verifica
> ```text
>  1?: [LOCALHOST]                      pmtu 1500
>  1:  192.168.10.1                                          3.154ms
>  1:  192.168.10.1                                          0.842ms
>  2:  192.168.10.1                                          1.515ms pmtu 1400
>  2:  192.168.10.1                                          1.312ms !H
>      Resume: pmtu 1400
> ```
>
> `pmtu` (*path MTU*) parte da 1500, la misura della scheda, e al secondo salto scende a **1400**: 1372 + 28. **Due metodi diversi, lo stesso numero.** Da qui in poi puoi fidarti.
>
> `!H` non c'entra con le dimensioni. `tracepath` manda pacchetti UDP verso porte alte, e il firewall della lezione 08 li rifiuta con un ICMP, come faceva con `traceroute`. La misura però è arrivata lo stesso: il router controlla prima se il pacchetto ci sta, e solo dopo lo fa leggere alla catena `forward`.

---

## 3. La misura che TCP annuncia

**Situazione.** `ping` lo usi tu. Le copie e le pagine viaggiano con TCP, che non aspetta di sbattere contro un limite: all'apertura ognuno dei due dice all'altro quanto può essere grande ciò che riceve. Vuoi leggere quel numero e capire da dove viene.

> [!info] Il contesto
> **Lo scenario.** Un tecnico del fornitore chiede: «che MSS negoziate?». Nella domanda ci sono due cose da sapere: dove si legge, e che non si negozia. Ognuno annuncia il suo, e i due numeri possono essere diversi.
> - **Segmento:** il pezzo di dati che TCP mette in un pacchetto, con la sua intestazione.
> - **MSS** (*Maximum Segment Size*, «dimensione massima del segmento»): quanti byte di **dati** chi lo annuncia è disposto a ricevere in un segmento. Viaggia solo nel `SYN` e nel `SYN-ACK`, fra le opzioni.
> - La regola è della RFC 9293: l'MTU della propria scheda, meno 20 di IP, meno 20 di TCP. 1500 − 40 = 1460.
>
> **Perché conta.** L'MSS è l'unica misura che i due capi si scambiano sempre, anche quando gli ICMP non passano. È anche la più facile da leggere: due righe di `tcpdump`.

**Previsione.** La Arch e la Rocky hanno schede da 1500, in mezzo c'è un tratto da 1400. Che numero leggerai nel `SYN`? E nel `SYN-ACK`? Qualcuno dei due può sapere del tunnel?

> [!example]- Sulla Debian: solo i pacchetti di apertura
> ```sh
> sudo timeout 30 tcpdump -n -i enp0s9 'tcp port 80 and tcp[tcpflags] & tcp-syn != 0'
> ```

> [!example]- Sulla Arch, intanto
> ```sh
> ip route flush cache
> curl -sS -m 5 http://192.168.20.20/
> ```

> [!check]- Verifica
> Due righe. `Flags [S]`, dalla Arch: `options [mss 1460,…`. `Flags [S.]`, dalla Rocky: `options [mss 1460,…`. **Nessuno dei due sa del tunnel**: ognuno ha guardato la propria scheda. La pagina si apre lo stesso, `Sito della filiale`, perché sta in un pacchetto piccolo.

**Allora perché le copie verso la Rocky funzionano?** Manda il file grande e guarda che misura usa davvero la connessione.

> [!example]- Sulla Arch: l'invio, e la connessione mentre è aperta
> ```sh
> ip route flush cache
> ssh rocky 'cat > copia; sleep 5' < grande &
> sleep 4; ss -tin dst 192.168.20.20; wait
> ```
>
> `&` lascia `ssh` a lavorare dietro le quinte, e `sleep 5` sulla Rocky tiene aperta la connessione il tempo di guardarla. `ss -i` (*info*) mostra ciò che il kernel sa di ogni connessione.

> [!check]- Verifica
> Nella riga lunga cerca tre parole: `mss:1348`, `pmtu:1400`, `advmss:1448`. Gli altri numeri cambiano ogni volta. La connessione si è aperta contando su 1460, ha mandato un pacchetto da 1500, ha ricevuto il *frag needed* dal router e si è corretta da sola. `retrans` conta i segmenti rimandati: pochi.
>
> 1348 e non 1360: 1400 − 20 − 20 − **12**. Quei dodici sono l'opzione *timestamps* (l'ora scritta in ogni segmento, per misurare i tempi), che Linux usa di serie. L'MSS **annunciato** non la conta mai, chi spedisce la deve togliere (RFC 6691). Lo stesso vale per `advmss:1448`, l'annuncio della Arch visto da dentro: 1460 meno 12.

**Chi spedisce impara, chi riceve no.** Il *frag needed* torna a chi ha mandato il pacchetto troppo grande. In questa copia i pacchetti grandi li mandava la Arch, e fra lei e il tratto stretto c'è un router che la avvisa. Tieni ferma questa frase, perché nel prossimo passo i pacchetti grandi vanno dall'altra parte.

> [!warning] `tcpdump` che mostra pacchetti più grandi dell'MTU
> Se durante l'invio lanci sulla Arch `tcpdump -n -i enp0s9 'tcp port 22 and greater 1501'`, vedi segmenti da `length 4496`, `length 32804` e oltre. Non sono sul cavo. Per fare meno lavoro il kernel prepara un segmento gigante e lo fa tagliare alla scheda, a misura di MSS, un attimo prima di spedire: si chiama ***segmentation offload***, «scaricare la divisione» sulla scheda. Chi riceve fa il contrario e li ricuce. `tcpdump` legge **prima** del taglio, o **dopo** la cucitura. I `SYN` e i `ping` non passano da lì: quelli li vedi come sono. Per misurare una dimensione usa loro.

---

## 4. La copia che si blocca

**Situazione.** Arriva la segnalazione: «in SSH entro, ma se copio un file **dal** server si ferma a zero». Hai appena visto passare cinque milioni di byte nell'altro verso.

> [!info] Il contesto
> **Lo scenario.** È la forma classica di questo guasto, e fa perdere giornate perché ogni prova ragionevole passa: il ping, la porta aperta, l'accesso, un comando corto. Si ferma tutto ciò che riempie un pacchetto: una copia, un elenco lungo, un salvataggio, lo scambio dei certificati di un sito HTTPS.
> - ***Black hole***, «buco nero»: un punto che scarta i pacchetti troppo grandi e non lo dice a nessuno. La RFC 2923, che lo descrive, avverte che è difficile da trovare proprio perché `ping` e le sessioni interattive funzionano.
> - **Ritrasmissione:** TCP rimanda ciò che non viene confermato, aspettando ogni volta di più. Se il segmento è troppo grande, lo rimanda uguale.
>
> **Perché conta.** Una copia ferma a zero non è una copia lenta. Chi dice «aspettiamo» aspetta quindici minuti, e poi legge un errore che parla d'altro.

**Previsione.** La Rocky crede di avere 1500. Manda il primo pezzo del file. Dove si ferma, e chi glielo dice?

> [!example]- Sulla Arch: la copia dalla Rocky
> ```sh
> ip route flush cache
> ssh rocky 'hostname; ls -l grande'
> ip route flush cache
> timeout 15 scp rocky:grande copia; echo "codice $?"
> ```
>
> `timeout 15` ferma il comando dopo quindici secondi, e in quel caso esce con **124**. Quel codice lo sceglie `timeout`: vuol dire «l'ho fermato io, non aveva finito», e non dice perché. `scp` non ha dato nessun errore.

> [!check]- Verifica
> Il primo `ssh` stampa `net-rocky` e la riga del file: si entra, e un comando corto risponde. La copia resta a `0%`, `0.0KB/s`, poi `- stalled -`, e finisce con `codice 124`.

**Ripeti subito la copia, senza vuotare la memoria.**

> [!example]- Sulla Arch: la stessa copia, la seconda volta
> ```sh
> timeout 15 scp rocky:grande copia; echo "codice $?"
> ip route get 192.168.20.20
> ```

> [!check]- Verifica
> `codice 0`: **adesso passa**. Non si è aggiustato niente. Durante il primo tentativo la Arch ha mandato un pacchetto grande anche lei, mentre SSH scambiava le chiavi, e il router le ha detto 1400: l'ultimo comando mostra la nota, `mtu 1400`. Da quel momento il suo `SYN` annuncia `mss 1360`, e la Rocky, che ubbidisce a quel numero, manda segmenti che ci stanno.
>
> Dopo dieci minuti la nota scade e la copia si blocca di nuovo. **È il guasto che «va e viene»**, e che a chi lo cerca sembra risolto da ciò che ha appena toccato.

La RFC 2923 questo lo chiama un problema: l'annuncio dovrebbe dipendere dalla scheda, non da ciò che si è scoperto per la strada. Linux fa così lo stesso, ed è meglio saperlo.

**Con il sito, invece, la seconda volta è uguale alla prima.** La richiesta di una pagina è corta: la Arch non manda mai niente di grande, e non impara.

> [!example]- Sulla Arch: il file grande dal sito, due volte
> ```sh
> ip route flush cache
> curl -sS -m 5 http://192.168.20.20/
> curl -sS -m 5 -o copia http://192.168.20.20/grande; echo "codice $?"
> curl -sS -m 5 -o copia http://192.168.20.20/grande; echo "codice $?"
> ```

> [!check]- Verifica
> La pagina si apre. Il file si ferma tutte e due le volte: `Operation timed out after 5002 milliseconds with 0 out of 5000000 bytes received`, `codice 28`. Nota che cosa ha ricevuto `curl`: le intestazioni della risposta sì, perché sa che il file è di 5000000 byte. Del file, niente.

**Quanto dev'essere grande un file «grande»?** Lo puoi calcolare: il tunnel porta 1400, e in un segmento della Rocky ci sono 20 byte di IP, 20 di TCP, 12 di *timestamps*. Scrivi il numero prima di andare avanti, poi crea due file: uno che ci sta giusto, e uno con un byte in più.

> [!example]- Sulla Rocky: metti il tuo numero al posto di 1348
> ```sh
> n=1348
> head -c "$n" /dev/zero | sudo tee /srv/sito/giusto > /dev/null
> head -c "$((n + 1))" /dev/zero | sudo tee /srv/sito/uno-di-troppo > /dev/null
> ls -l /srv/sito
> ```

Poi guarda dalla Rocky che fine fa il secondo.

> [!example]- Sulla Rocky: che cosa manda
> ```sh
> sudo timeout 30 tcpdump -n -i enp0s9 'tcp port 80 and src host 192.168.20.20 and greater 1300'
> ```

> [!example]- Sulla Arch, intanto
> ```sh
> curl -sS -m 5 -o /dev/null -w '%{size_download} byte\n' http://192.168.20.20/giusto; echo "codice $?"
> curl -sS -m 5 -o /dev/null -w '%{size_download} byte\n' http://192.168.20.20/uno-di-troppo; echo "codice $?"
> ```

> [!check]- Verifica
> `1348 byte`, `codice 0`. `0 byte`, `codice 28`. **Un byte fa la differenza**, ed è la terza volta che trovi 1400: 1348 + 12 + 20 + 20.
>
> Sulla Rocky il segmento da 1348 parte una volta. Quello da 1349 parte, riparte quasi subito, poi dopo due decimi di secondo, quattro, otto, sedici: ogni volta aspetta il doppio, e ogni volta è uguale, `length 1349`. È una conversazione in cui uno solo dei due sa che c'è un problema, e non sa quale.
>
> Puoi trovare anche qualche riga `length 1448`, verso un'altra porta della Arch. Sono le copie del file grande di poco fa: `curl` se n'è andato da un pezzo, e la Rocky sta ancora rimandando il primo segmento.

**Perché nessuno protesta.** Nel verso Arch → Rocky, prima del tratto stretto c'è il router: conosce la misura, scarta e scrive. Nel verso Rocky → Arch, prima del tratto stretto non c'è nessuno. La Rocky manda 1500 byte su una rete che crede da 1500, e a scartarli è il tunnel stesso, che trasporta e basta: non ha un indirizzo nella tua rete e non manda ICMP. Il conto lo tiene la strettoia che hai messo tu:

> [!example]- Sulla Debian: quanti ne ha scartati il tunnel
> ```sh
> sudo tc -s filter show dev enp0s10 ingress | grep dropped
> ```
>
> Con un tunnel vero questo numero non lo vedresti: starebbe sugli apparati del fornitore.

**Gli strumenti dalla parte della Rocky.** Prova i due metodi dei passi 1 e 2, da dove i pacchetti si perdono.

> [!example]- Sulla Rocky
> ```sh
> tracepath -n -m 3 192.168.10.10
> ping -M do -c 1 -W 2 -s 1372 192.168.10.10 | tail -2
> ping -M do -c 1 -W 2 -s 1373 192.168.10.10 | tail -2
> ```

> [!check]- Verifica
> `tracepath` scrive `no reply` a ogni salto, e alla fine `pmtu 1500`: **un numero sbagliato, detto senza nessun errore**. Aspetta un messaggio che nessuno manda, e senza quello si tiene il valore di partenza. `ping` a mano invece trova il limite anche qui: 1372 torna, 1373 no, e non dice perché. Quando gli avvisi non arrivano, la bisezione è l'unico metodo che resta.

**Il kernel non se ne accorge da solo?** Potrebbe. TCP sa fare una scoperta senza ICMP: se i segmenti grandi si perdono e quelli piccoli no, prova a rimpicciolire (RFC 4821, *Packetization Layer Path MTU Discovery*). In Linux si chiama `tcp_mtu_probing`.

> [!example]- Sulla Arch, sulla Debian e sulla Rocky
> ```sh
> /usr/sbin/sysctl net.ipv4.tcp_mtu_probing net.ipv4.ip_no_pmtu_disc net.ipv4.route.mtu_expires net.ipv4.tcp_retries2
> ```

> [!check]- Verifica
> Su tutte e tre: `0`, `0`, `600`, `15`. `tcp_mtu_probing = 0`: la scoperta senza ICMP è **spenta**, su tutte e tre le distribuzioni. `ip_no_pmtu_disc = 0`: quella con ICMP è accesa. `tcp_retries2 = 15`: TCP rimanda fino a quindici volte prima di arrendersi, cioè per un quarto d'ora circa. Se sulla tua macchina il primo valore è 1, qualcuno l'ha cambiato, e le copie di questo passo ripartono dopo qualche secondo invece di fermarsi.

---

## 5. L'avviso che non arriva

**Situazione.** Un collega legge di un attacco che usa ICMP e aggiunge al router una regola: «solo ping, il resto via». Dieci minuti dopo nessuno entra più con SSH nel server, nemmeno chi entrava un'ora fa. La porta 22 però è aperta: `ncat` si collega.

> [!info] Il contesto
> **Lo scenario.** «Blocchiamo ICMP per sicurezza» è in molte liste di buone pratiche copiate da altre liste. Il ping continua ad andare, chi l'ha scritto lo prova e chiude la richiesta.
> - Nel passo 4 l'avviso non partiva, perché nessuno poteva scriverlo. Qui parte, e qualcuno lo butta. Per chi aspetta è la stessa cosa: un altro buco nero.
> - La RFC 2979, sui firewall, usa le maiuscole: chi lascia uscire pacchetti con DF **non deve** fermare i *frag needed* che tornano. Il ping invece si può fermare: è scortese, ma non rompe niente.
> - L'apertura di SSH comincia con l'elenco degli algoritmi che ognuno conosce. Con i client recenti l'elenco non sta in un pacchetto solo.
>
> **Perché conta.** Il danno non somiglia alla causa. Nessuno, davanti a un `ssh` che si blocca, pensa a una regola che parla di ping.

**Le prove, in fila.** Da qui le fai sempre tutte, e sempre a memoria vuota. Mettile in uno script.

> [!example]- Sulla Arch
> ```sh
> cat > quattro.sh << 'FINE'
> # Quattro prove verso la Rocky, ognuna a memoria del kernel vuota
> prova() {
>   d=$1; shift
>   ip route flush cache
>   timeout 15 "$@" > /dev/null 2>&1; c=$?
>   case $c in 0) e=riuscita ;; 124) e=bloccata ;; *) e="errore, codice $c" ;; esac
>   printf '%-24s %s\n' "$d" "$e"
> }
> prova 'SSH, entrare'           ssh rocky true
> prova 'copia verso la Rocky'   scp grande rocky:copia
> prova 'copia dalla Rocky'      scp rocky:grande copia
> ip route flush cache
> case "$(ping -M do -c 1 -W 3 -s 1472 192.168.20.20 2>&1)" in
>   *' 0% packet loss'*) e=passa ;;
>   *mtu*)               e='non passa, e arriva un avviso' ;;
>   *)                   e='non passa, in silenzio' ;;
> esac
> printf '%-24s %s\n' 'ping da 1500 byte' "$e"
> ip route flush cache
> FINE
> bash quattro.sh
> ```

> [!check]- Verifica, prima della regola del collega
> ```text
> SSH, entrare             riuscita
> copia verso la Rocky     riuscita
> copia dalla Rocky        bloccata
> ping da 1500 byte        non passa, e arriva un avviso
> ```
>
> È il riassunto dei passi 2, 3 e 4. Lo script ci mette una ventina di secondi: quindici sono della copia bloccata.

**Previsione.** La regola del collega lascia passare `echo-request` ed `echo-reply`, e scarta ogni altro ICMP che il router scrive. Il *frag needed* chi lo scrive? Da quale catena esce? Quali delle quattro righe cambieranno?

> [!example]- Sulla Debian: la regola del collega
> ```sh
> sudo nft -f - << 'FINE'
> table inet collega {
> 	chain output {
> 		type filter hook output priority filter;
> 		icmp type != { echo-request, echo-reply } counter drop
> 	}
> }
> FINE
> ```
>
> Sta in una tabella sua e non è scritta in nessun file: per toglierla basta cancellare la tabella, e un riavvio la porta via.

> [!example]- Sulla Arch
> ```sh
> bash quattro.sh
> ping -c 2 192.168.20.20 | tail -2
> ncat -z -v -w 3 192.168.20.20 22
> ```

> [!check]- Verifica
> ```text
> SSH, entrare             bloccata
> copia verso la Rocky     bloccata
> copia dalla Rocky        bloccata
> ping da 1500 byte        non passa, in silenzio
> ```
>
> `ping` normale: `0% packet loss`. `ncat`: `Connected`. **Il ping va, la porta è aperta, e SSH non entra.** Le due prove che si fanno per prime non vedono niente, perché usano pacchetti piccoli.

**Dove si ferma SSH.** Con `-v` (*verbose*) racconta ogni passaggio.

> [!example]- Sulla Arch
> ```sh
> ip route flush cache
> timeout 10 ssh -v rocky true 2>&1 | tail -3
> timeout 20 tracepath -n -m 3 192.168.20.20
> ```

> [!example]- Sulla Debian: la regola lavora
> ```sh
> sudo nft list table inet collega
> ```

> [!check]- Verifica
> L'ultima riga di `ssh -v` è `debug1: expecting SSH2_MSG_KEX_ECDH_REPLY`: «aspetto la risposta allo scambio delle chiavi» (*key exchange*). È una riga da ricordare: quando `ssh` si ferma lì, la prima ipotesi è l'MTU. La Arch ha mandato la sua lista di algoritmi in un pacchetto da 1500, il router l'ha scartato, e la spiegazione l'ha buttata la regola del collega.
>
> In produzione nessuno ti ha esentato dai castighi. Dopo due minuti di tentativi appesi lo stesso comando può dire `Not allowed at this time` e `Connection reset by peer`: è una conseguenza, e chi arriva in quel momento la scambia per la causa.
>
> `tracepath` è diventato cieco anche da questa parte: `no reply` a ogni salto, e `pmtu 1500`. Anche il messaggio del TTL scaduto, di cui vive, è un ICMP. Il contatore della regola sale.

**Un danno che non c'entra con le dimensioni.** Prova `bash ~remoto/prove.sh`: le due righe che nella lezione 08 dicevano `irraggiungibile` adesso dicono `scaduta`. Anche il `reject` del tuo firewall è un ICMP. Chi bussava a una porta chiusa leggeva subito un no, e adesso aspetta.

La regola resta in funzione: serve al prossimo passo.

---

## 6. I rimedi, uno alla volta

**Situazione.** Adesso è tutto rotto, per due motivi: la regola del collega ferma gli avvisi, e la Rocky non conosce la misura. I rimedi possibili sono tre. Li provi uno per volta, ognuno da solo, e segni che cosa ripara e che cosa lascia rotto.

> [!info] Il contesto
> **Lo scenario.** Su questo argomento in rete si trova una riga da incollare sul router, e di solito funziona. Chi la incolla senza sapere che cosa fa la ritrova fra un anno, quando si blocca qualcosa che non è TCP.
> - **Lasciar passare l'avviso:** si ripara il meccanismo, e ognuno scopre la misura da sé. Serve che qualcuno possa scriverlo.
> - **Correggere l'MTU:** si dice la verità alla macchina che non la sapeva. Serve poter entrare in quella macchina, e in tutte le sue vicine di rete.
> - ***MSS clamping*** (*clamp*, «morsetto»): il router riscrive l'MSS nei `SYN` che lo attraversano. I due capi si credono, e mandano segmenti piccoli. La RFC 4459 lo chiama *hack*, «espediente», e funziona solo con TCP.
>
> **Perché conta.** Provati insieme, non sai quale ha funzionato. Provati da soli, sai che cosa stai comprando.

**Previsione.** Per ognuno dei tre rimedi, da solo, scrivi quali delle quattro righe di `quattro.sh` diventano buone. Poi confronta: lo scarto è ciò che impari.

**A. Togli la regola del collega.** La Rocky resta a 1500.

> [!example]- Sulla Debian
> ```sh
> sudo nft delete table inet collega
> ```

> [!example]- Sulla Arch
> ```sh
> bash quattro.sh
> ```

**B. L'MTU giusta sulla Rocky**, e la regola del collega di nuovo al suo posto.

> [!example]- Sulla Debian: di nuovo la regola del collega
> ```sh
> sudo nft -f - << 'FINE'
> table inet collega {
> 	chain output {
> 		type filter hook output priority filter;
> 		icmp type != { echo-request, echo-reply } counter drop
> 	}
> }
> FINE
> ```

> [!example]- Sulla Rocky: per adesso solo nel kernel
> ```sh
> sudo ip link set enp0s9 mtu 1400
> ip link show enp0s9
> ```
>
> Se leggi `NO-CARRIER`, la scheda sta ripartendo con la misura nuova: dura un paio di secondi.

> [!example]- Sulla Arch: le prove
> ```sh
> bash quattro.sh
> ```

> [!example]- Sulla Rocky: il limite visto da qui, poi com'era
> ```sh
> ping -M do -c 1 -W 2 -s 1373 192.168.10.10
> sudo ip link set enp0s9 mtu 1500
> ```

**C. Il morsetto sull'MSS**, con la regola del collega in funzione e la Rocky a 1500.

> [!example]- Sulla Debian: il morsetto
> ```sh
> sudo nft -f - << 'FINE'
> table inet mss {
> 	chain forward {
> 		type filter hook forward priority mangle;
> 		tcp flags syn tcp option maxseg size set rt mtu
> 	}
> }
> FINE
> sudo timeout 30 tcpdump -n -i any 'tcp port 80 and tcp[tcpflags] & tcp-syn != 0'
> ```
>
> Si legge: ai pacchetti TCP con il `SYN` acceso, l'opzione *maxseg* diventa la misura della strada (`rt`, *route*), meno le intestazioni. `mangle` («storpiare», nel senso di modificare) è il nome della priorità per le catene che cambiano i pacchetti: viene prima di `filter`. L'avviso di `tcpdump` sul *promiscuous mode* c'è sempre con `-i any`, e non conta.

> [!example]- Sulla Arch: un'apertura, poi le prove
> ```sh
> curl -sS -m 5 http://192.168.20.20/
> bash quattro.sh
> ```

> [!check]- Verifica
> | Da solo | SSH, entrare | Copia verso la Rocky | Copia dalla Rocky | `ping` da 1500 byte |
> |---|---|---|---|---|
> | niente (passo 5) | bloccata | bloccata | bloccata | in silenzio |
> | **A.** l'avviso passa | riuscita | riuscita | **bloccata** | arriva un avviso |
> | **B.** MTU giusta sulla Rocky | riuscita | riuscita | riuscita | **in silenzio** |
> | **C.** morsetto sull'MSS | riuscita | riuscita | riuscita | **in silenzio** |
>
> - **A** ripara ciò che passa davanti a un router che sa la misura. Non ripara la copia dalla Rocky: lì l'avviso non viene fermato, non viene proprio scritto.
> - **B** ripara tutto TCP, anche a ICMP fermi, in tutti e due i versi: la Rocky annuncia `mss 1360`, la Arch ubbidisce, e la Rocky stessa non prepara più segmenti grandi. Sulla Rocky `ping` risponde subito `message too long, mtu=1400`, senza mandare niente: sa il limite da sé. La Arch invece, per ciò che non è TCP, resta all'oscuro.
> - **C** fa lo stesso per TCP senza toccare nessuno dei due capi. `tcpdump` mostra ogni `SYN` due volte, quando entra nel router e quando esce: entra con `mss 1460`, esce con `mss 1360`. Vale anche per il `SYN-ACK`, che pure esce verso la `lan`, dove il limite è 1500: `rt mtu` guarda la strada nei due sensi e prende la più stretta. Ma il `ping` da 1500, e con lui tutto l'UDP, si perde in silenzio.

**Un morsetto solo abbassa.** Se un capo annuncia già meno, il router non tocca il numero. E vale per le connessioni **nuove**: quelle aperte hanno già letto il loro `SYN`.

**E la scoperta senza ICMP?** È il quarto rimedio, quello di chi ha in mano solo il server.

> [!example]- Sulla Debian: via il morsetto e la regola del collega
> ```sh
> sudo nft delete table inet mss
> sudo nft delete table inet collega
> sudo nft list tables
> ```

> [!example]- Sulla Rocky
> ```sh
> sudo sysctl -w net.ipv4.tcp_mtu_probing=1
> ```

> [!example]- Sulla Arch
> ```sh
> ip route flush cache
> for i in 1 2 3; do curl -sS -m 15 -o copia -w '%{size_download} byte in %{time_total} s\n' http://192.168.20.20/grande; done
> ```

> [!example]- Sulla Rocky: com'era
> ```sh
> sudo sysctl -w net.ipv4.tcp_mtu_probing=0
> ```

> [!check]- Verifica
> I file arrivano, e ognuno ci mette fra i tre e i sette secondi; con la misura giusta lo stesso file impiega meno di mezzo secondo. La Rocky manda grande, aspetta, rimanda, e solo dopo qualche giro a vuoto prova più piccolo. **Ricomincia da capo a ogni connessione.** È una rete di sicurezza per un server che parla con mezzo mondo, non una riparazione: nasconde il guasto e lo trasforma in lentezza.

Sulla Debian devono restare solo `inet filter` e `ip nat`, e `quattro.sh` deve dare di nuovo gli esiti del passo 5 prima della regola del collega.

---

## 7. Scegliere, e difendere la scelta

**Situazione.** Hai tre rimedi provati e una riunione fra un'ora. Il fornitore il tunnel non lo cambia, i PC della `lan` sono duecento, il server è tuo. Devi dire che cosa fai, perché, e che cosa rinunci a riparare.

> [!info] Il contesto
> **Lo scenario.** La stessa misura sbagliata si presenta ogni volta che si infila una rete dentro un'altra: una VPN fra due sedi, una rete di container, un cluster. Il numero cambia, il ragionamento no.
> - ***Overhead***, «ciò che sta sopra»: i byte che il tunnel aggiunge a ogni pacchetto. L'MTU di dentro è quella di fuori, meno l'overhead.
> - **Persistente:** `ip link set` cambia il kernel di adesso. La misura che torna dopo un riavvio la scrive chi configura la rete all'avvio: NetworkManager sulla Rocky, `/etc/network/interfaces` sulla Debian, systemd-networkd sulla Arch.
>
> **Perché conta.** Un numero scritto senza dire da dove viene è il prossimo guasto: chi cambierà il tunnel non saprà che va cambiato anche lui.

**Quanti byte toglie un tunnel.** Partendo da 1500 e con IPv4 all'esterno:

| Tunnel | Che cosa aggiunge | Byte | MTU dentro | Fonte |
|---|---|---|---|---|
| PPPoE, le linee in fibra e DSL | 6 di PPPoE, 2 di PPP | 8 | 1492 | RFC 2516, 7 |
| IP in IP | un'altra intestazione IP | 20 | 1480 | RFC 2003, 3 |
| GRE | 20 di IP, 4 di GRE | 24 | 1476 | RFC 2784, 2 |
| VXLAN: le reti *overlay* di Docker, Flannel, Calico | 20 di IP, 8 di UDP, 8 di VXLAN, 14 di Ethernet interna | 50 | 1450 | RFC 7348, 5; il codice di Docker e Flannel |
| WireGuard, una VPN | 20 di IP, 8 di UDP, 32 di WireGuard | 60 | 1440 | tabella di Calico |
| WireGuard configurato da `wg-quick` | come sopra, ma conta 40 di IP, per IPv6 | 80 | 1420 | il codice di `wg-quick` |

I tunnel si sommano: una VPN WireGuard dentro una linea PPPoE lascia 1492 − 80 = 1412. Un caso che si incontra davvero: il *bridge* di Docker parte da 1500 qualunque sia la scheda della macchina che lo ospita. Se quella macchina è una VM in un cloud, con 1450, i container credono alla misura sbagliata esattamente come la Rocky.

**Previsione.** Prima di leggere sotto, scrivi la tua scelta per questi quattro casi: la filiale di oggi; duecento PC dietro una VPN, senza poterli toccare; un firewall tuo che ferma ogni ICMP; un servizio in UDP, per esempio i telefoni.

```mermaid
flowchart TD
    A(["i pacchetti grandi<br/>non passano"]) --> B{"Gli avvisi ICMP<br/>li ferma un firewall tuo?"}
    B -->|"sì"| C["falli passare:<br/>sempre, prima di tutto il resto"]
    B -->|"no"| D
    C --> D{"Le macchine sul tratto stretto<br/>sono tue?"}
    D -->|"sì"| E["MTU giusta su tutte,<br/>router compreso"]
    D -->|"no, o sono troppe"| F["morsetto sull'MSS<br/>nel router sul bordo"]
    F --> G{"Passa anche traffico<br/>che non è TCP?"}
    G -->|"sì"| H["il morsetto non basta:<br/>serve anche l'avviso,<br/>o l'MTU giusta"]
    G -->|"no"| I["basta"]
```

**Una scelta che si difende**, per la filiale:

1. **MTU 1400 sulla Rocky.** È la verità, detta a chi non la sapeva. Ripara ogni protocollo in partenza dal server e costa una riga su una macchina che è tua. Tutte le macchine della stessa rete devono avere la stessa misura: se domani in `srv` arriva un secondo server, la riga serve anche a lui.
2. **Gli ICMP di errore passano.** Nel firewall della lezione 08 passano già: in `output`, che è aperta, e con `related` per quelli che attraversano il router. Chi chiede di chiuderli deve sapere che cosa si rompe.
3. **Il morsetto no, per ora.** Con 1 e 2 non serve, e sarebbe un numero in più da ricordare. Lo metti se un giorno dietro il router arrivano macchine che non puoi toccare. In quel caso scrivi `rt mtu`, non un numero: così segue la scheda.

**Che cosa resta scoperto.** Se il fornitore stringe ancora il tunnel, 1400 torna a essere troppo, e nessuno te lo dirà. Nel collaudo di ogni cambio va un `ping` grande, nei due versi.

**Scrivila su disco**, e controlla dopo un riavvio.

> [!example]- Sulla Rocky
> ```sh
> sudo nmcli connection modify srv 802-3-ethernet.mtu 1400
> sudo nmcli connection up srv
> nmcli -g 802-3-ethernet.mtu connection show srv
> ip link show enp0s9
> ```
>
> `802-3-ethernet` è il nome che NetworkManager dà alle impostazioni di Ethernet, dal numero dello standard, IEEE 802.3.

> [!example]- Sul Mac: riavvia le tre macchine
> ```sh
> make rete-spegni
> make rete-stato
> make rete-avvia
> ```
>
> Prima di `rete-avvia` aspetta che `rete-stato` le dia tutte `poweroff`.

> [!example]- Sulla Arch: le prove, due volte di fila
> ```sh
> bash quattro.sh
> bash quattro.sh
> bash ~remoto/prove.sh
> tracepath -n 192.168.20.20 | tail -1
> ```

> [!example]- Sulla Rocky: le due misure, da qui
> ```sh
> ip link show enp0s9
> ping -M do -c 1 -W 2 -s 1372 192.168.10.10 | tail -2
> ping -M do -c 1 -W 2 -s 1373 192.168.10.10
> ```

> [!check]- Verifica
> `quattro.sh` dà tre `riuscita`, e per il `ping` `non passa, e arriva un avviso`: un pacchetto da 1500 là dentro non ci starà mai, e **adesso lo dice qualcuno, da tutte e due le parti**. Il secondo giro è uguale al primo. `prove.sh` dà gli esiti della lezione 08, `tracepath` chiude con `pmtu 1400`. Sulla Rocky la misura è sopravvissuta al riavvio: `mtu 1400`.

---

## Il guasto: la pagina si apre, il file no

**Situazione.** È passato un mese. Lunedì mattina tre persone della `lan` scrivono la stessa cosa: il sito della filiale si apre, ma il file grande da scaricare si ferma a zero. Nel registro dei lavori del fine settimana ci sono due voci, tutte e due chiuse con la nota «verificato: il sito si apre». Una quarta persona dice che a lei ha funzionato, «forse perché ero appena entrato nel server».

> [!info] Il contesto
> **Lo scenario.** Un guasto già riparato che ritorna è il più insidioso: si cerca la causa di allora, e la si trova o no, ma intanto non si guarda che cosa è cambiato. Qui il sintomo lo conosci. La causa non è detto che sia quella del passo 4.
> - ***Regressione***: qualcosa che funzionava e che una modifica ha rotto di nuovo.
> - **Verificare con la prova sbagliata:** «il sito si apre» è vero, e non dice niente sui file grandi. La verifica deve passare dal punto che può rompersi.
>
> **Perché conta.** «L'abbiamo già sistemato un mese fa» chiude più ricerche di quante ne apra.

> [!example]- Sul Mac: prepara il guasto
> ```sh
> LEZIONE=09 make rete-guasto
> ```
>
> Servono accese le tre VM, con la lezione finita fino al passo 7. Il kit entra nelle tre VM dalla rete di gestione: ti chiede la password di `remoto` per ognuna, e poi quella per `sudo` sul router e sulla Rocky. Prima di dire «guasto pronto» rifà dalla Arch le prove della lezione. Se un passo è rimasto a metà si ferma, e ti dice quale. Se lo rilanci dopo averlo riparato, il router e la Rocky tornano prima a uno stato noto, e le regole tornano quelle dello «Stato finale» della lezione 08. Non aprire `lab/networking/guasti/09.sh`: è la soluzione.

**Il sintomo.**

> [!example]- Sulla Arch
> ```sh
> curl -sS -m 5 http://sito.filiale.internal/; echo "codice $?"
> curl -sS -m 10 -o copia http://sito.filiale.internal/grande; echo "codice $?"
> bash ~remoto/prove.sh
> ```

La pagina esce, `codice 0`. Il file si ferma: `Operation timed out`, `0 out of 5000000 bytes received`, `codice 28`. In `prove.sh` non è cambiata nemmeno una riga.

**Compito.** Trova che cosa ferma il file e riparalo. Il tunnel è del fornitore e resta com'è: `strettoia` non si tocca. I PC della `lan` sono duecento, e la riparazione deve valere per tutti senza toccarne nessuno, Arch compresa. Deve restare dopo un riavvio. Valgono «Indizi» e «Comandi e soluzioni» della Modalità problema: niente soluzione, un indizio alla volta.

**Verifica.** Prima e dopo un riavvio delle tre VM (`make rete-spegni`, poi `make rete-avvia`).

> [!example]- Sulla Debian: il conto del tunnel, prima
> ```sh
> systemctl is-active strettoia
> ip link show enp0s10 | grep -o 'mtu [0-9]*'
> sudo tc -s filter show dev enp0s10 ingress | grep -o 'dropped [0-9]*'
> ```

> [!example]- Sulla Arch: le prove
> ```sh
> ip link show enp0s9 | grep -o 'mtu [0-9]*'
> ip route flush cache
> for i in 1 2; do curl -sS -m 10 -o copia -w '%{size_download} byte\n' http://sito.filiale.internal/grande; echo "codice $?"; done
> bash quattro.sh
> bash ~remoto/prove.sh
> ```

> [!example]- Sulla Debian: il conto del tunnel, dopo
> ```sh
> sudo tc -s filter show dev enp0s10 ingress | grep -o 'dropped [0-9]*'
> sudo cmp /etc/nftables.nuovo /etc/nftables.conf; echo "codice $?"
> ```

`active` e `mtu 1400` sul router, `mtu 1500` sulla Arch: il tunnel e i PC sono come li hai trovati. Il file arriva tutte e due le volte, `5000000 byte`, `codice 0`. In `quattro.sh` le prime tre righe sono `riuscita`, e il `ping` da 1500 riceve un avviso. `prove.sh` è quello di prima. L'ultima riga dice `codice 0`: il file di lavoro delle regole è uguale a quello salvato.

**Il numero dopo `dropped`** dopo il riavvio è lo stesso nelle due letture: nessuno manda più nel tunnel qualcosa che non ci sta. Se il file arriva ma il numero sale, qualcuno sta ancora sbattendo contro il limite, e il file arriva solo perché riprova. Prima del riavvio invece può salire di qualche unità anche a riparazione giusta: sono le copie ferme di prima, che la Rocky continua a rimandare finché non si arrende.

> [!question]- Indizio 1
> La quarta persona ha detto una cosa utile. Che cosa impara una macchina della `lan` quando entra nel server con SSH, e per quanto tempo lo ricorda? Chi scarica soltanto lo può imparare?

> [!question]- Indizio 2
> Il file si ferma a zero, ma quale misura sta usando chi lo manda? Le misure in gioco sono due, e si leggono tutte e due senza aspettare la copia: una sulla scheda di chi spedisce, una nei primi due pacchetti della connessione. Guardale adesso, e confrontale con quelle che hai visto nei passi 3 e 6.

> [!question]- Indizio 3
> I primi due pacchetti guardali due volte: quando entrano nel router e quando ne escono. Il numero è lo stesso? Se cambia, chi lo cambia? Poi riprendi la figura del passo 1 e chiediti quali intestazioni quel numero conta e quali no.

> [!question]- Indizio 4
> Rifai la somma: dati, *timestamps*, TCP, IP. Quanto è lungo il pacchetto più grande che ne può uscire, e quanto ne porta il tunnel? Quando hai la riparazione, ricorda che cosa succede a `ip link set` e a una regola caricata a mano quando la macchina riparte.

**Dopo.** Una domanda alla volta, a guasto risolto.

1. Sei in reperibilità. Alle 03:10 il salvataggio notturno verso la sede fallisce: «connessione scaduta» dopo un quarto d'ora. Chi ti ha svegliato ha già controllato che il `ping` risponda e che la porta sia aperta. Quali due comandi lanci nei primi cinque minuti, e che cosa dovrebbe uscire per farti dire «è l'MTU»? E per farti dire che non lo è?
2. In quella stessa notte trovi che passano 1372 byte e non 1373. Il fornitore apre la sede alle 9. Che cosa metti subito per far finire il salvataggio, che cosa scrivi nel registro, e che cosa resta da fare domattina?
3. Un collega propone di mettere MTU 1400 su tutti i PC della `lan`. Funzionerebbe? Che cosa succederebbe alle connessioni fra un PC e l'altro, e al prossimo PC nuovo?
4. Un container su una VM in cloud apre una pagina HTTP ma si blocca su un sito HTTPS. La scheda della VM ha MTU 1450, quella del container 1500. Quale pacchetto si perde, e in quale verso? Perché il sito HTTP funzionava?
5. La filiale passa a IPv6, e il tunnel resta quello. L'intestazione IP diventa di 40 byte: quanto misura l'MSS che annuncia una scheda con MTU 1400? E in IPv6 un router non frammenta mai (RFC 8200): che cosa resta, oltre all'avviso, a chi spedisce troppo grande?

---

## Tornare allo stato di partenza

Il tunnel si smonta, la Rocky torna a 1500, e spariscono i file e la chiave. Le regole del router tornano quelle della lezione 08: se la riparazione del guasto ne ha lasciate altre in `/etc/nftables.conf`, toglile adesso dal file di lavoro, poi `sudo regole prova` e `sudo regole tieni`.

> [!example]- Sulla Debian
> ```sh
> sudo systemctl disable --now strettoia
> sudo rm /etc/systemd/system/strettoia.service
> sudo systemctl daemon-reload
> ip link show enp0s10
> sudo tc filter show dev enp0s10 ingress
> sudo nft list tables
> ```
>
> Devi leggere `mtu 1500`, nessun filtro, e le sole tabelle `inet filter` e `ip nat`.

> [!example]- Sulla Rocky
> ```sh
> sudo nmcli connection modify srv 802-3-ethernet.mtu 0
> sudo nmcli connection up srv
> ip link show enp0s9
> sudo rm /srv/sito/grande /srv/sito/giusto /srv/sito/uno-di-troppo
> rm -f ~/grande ~/copia
> sed -i '/ lezione09$/d' ~/.ssh/authorized_keys
> sudo rm -f /etc/ssh/sshd_config.d/10-lezione09.conf
> sudo systemctl reload sshd
> ```
>
> `mtu 0` per NetworkManager vuol dire «automatica»: quella di serie della scheda. Devi leggere `mtu 1500`.

> [!example]- Sulla Arch
> ```sh
> sed -i '/^# lezione 09$/,/^# fine lezione 09$/d' ~/.ssh/config
> rm -f ~/.ssh/lezione09 ~/.ssh/lezione09.pub grande copia quattro.sh
> ip route flush cache
> ```

> [!example]- Sulla Arch e sulla Rocky: le prove della lezione 08
> ```sh
> bash ~remoto/prove.sh
> ```
>
> Gli esiti sono quelli del passo 10 della lezione 08, tutti.

> [!example]- Sul Mac
> ```sh
> make rete-spegni
> make rete-stato
> ```
>
> Devono risultare tutte `poweroff`.

**Per rifare la lezione da capo** torna all'inizio con l'istantanea.

> [!example]- Sul Mac, a VM spente
> ```sh
> NOME=inizio-09 make rete-ripristina
> ```

## Da verificare al primo giro

Ho rifatto i passi dalla partenza al ritorno, con i comandi copiati dal testo e con un riavvio delle tre VM, su tre VM con i sistemi veri: Arch (kernel 7.3, OpenSSH 10.6, `curl` 8.24.0), Debian 13.8 (kernel 6.12, nftables 1.1.3, iproute2 6.15), Rocky 9.8 (kernel 5.14, OpenSSH 9.9, NetworkManager 1.54.3). Le accendeva QEMU al posto di VirtualBox, con schede `e1000`, le stesse di VirtualBox, e gli stessi MAC. Il Mac era un Linux con un `VBoxManage` simulato. Ogni misura l'ho fatta a memoria del kernel vuota e di nuovo subito dopo: gli esiti scritti sopra sono quelli di tutte e due le volte.

Con VirtualBox e macOS veri restano da vedere:

- **I cavi di VirtualBox e i pacchetti da 1500** («Prima di cominciare»): le reti interne devono portare 1500 byte interi, o il passo 1 misura un altro limite. `passa 1472 192.168.10.1` deve dire `1472 passa`.
- **La strettoia** («Prima di cominciare»): `sudo tc -s filter show dev enp0s10 ingress` sulla Debian deve mostrare `mtu 1414b action drop`, e al passo 4 un `dropped` maggiore di zero.
- **I pacchetti più grandi dell'MTU** (passo 3): dipendono da che cosa la scheda virtuale sa fare da sola. `ethtool -k enp0s9` sulla Arch, se c'è, deve dire `tcp-segmentation-offload: on`. Se è `off`, `tcpdump` mostra solo segmenti da 1348: la misura non cambia, manca solo lo spettacolo.
- **Il cambio di MTU a caldo** (passi 6 e 7): sul banco la scheda si fermava un paio di secondi, e SSH da `gestione` no. Se `quattro.sh`, lanciato subito dopo, dà una riga diversa dalla tabella, ripetilo.
- **I tempi** (passi 5 e 6): le VM del banco erano lente. Se sulle tue un accesso SSH sano impiega più di quindici secondi, `quattro.sh` lo direbbe `bloccata`: controlla con `time ssh rocky true`.
- **Il guasto:** `LEZIONE=09 make rete-guasto` deve finire con `guasto pronto`, e subito dopo il sintomo dev'essere quello scritto sopra.

## Fonti

- **RFC:**
  - RFC 791: il bit DF, l'`offset` dei pezzi a gruppi di otto byte; RFC 792: il tipo 3, codice 4; RFC 894: 1500 byte su Ethernet;
  - RFC 1191, *Path MTU Discovery*: la misura scritta nell'avviso (4), i dieci minuti di memoria (6.3); RFC 1812: il router che non riesce a inoltrare un pacchetto con DF deve rispondere con il codice 4 e la misura (5.2.7.1);
  - RFC 9293: l'opzione MSS e il suo calcolo (3.7.1); RFC 6691: chi spedisce toglie le opzioni dai dati, chi annuncia non le conta;
  - RFC 2923: il buco nero (2.1) e l'MSS ricavata dalla misura scoperta (2.3). **Qui la fonte e il banco non vanno d'accordo:** la RFC dice che l'annuncio dovrebbe dipendere dalla scheda, e Linux, come si vede al passo 4, lo abbassa;
  - RFC 2979: il firewall che non deve fermare i *frag needed* (3.1.1); RFC 4459: il morsetto sull'MSS, e perché non basta a chi non usa TCP (3.2); RFC 4821: la scoperta senza ICMP.
- **Quanto toglie un tunnel:**
  - RFC 2516 (7), RFC 2003 (3), RFC 2784 (2), RFC 7348 (5);
  - Docker: nel codice del driver *overlay*, `vxlanEncap = 50`; in quello della configurazione, `DefaultNetworkMtu = 1500`. Flannel: nel backend VXLAN, `encapOverhead = 50`;
  - WireGuard: la tabella «Determine MTU size» della documentazione di Calico, 60 byte con IPv4 e 80 con IPv6; `wg-quick`, che toglie sempre 80 alla misura della strada verso l'altro capo.
- **Pagine di manuale:**
  - `ping(8)`: `-M`, `-s`; `tracepath(8)`; `ip-link(8)`, `ip-route(8)`: `mtu`, `flush cache`; `ss(8)`: `-i`; `scp(1)`, `ssh_config(5)`: `BatchMode`; `sshd_config(5)`: `PerSourcePenalties`, `PerSourcePenaltyExemptList`, `LoginGraceTime`; `timeout(1)`: il codice 124; `curl(1)`: il codice 28;
  - `nft(8)`: `tcp option maxseg size set rt mtu`, con l'esempio (EXTENSION HEADER STATEMENT); `tc-police(8)`: `mtu`, `conform-exceed`;
  - `nm-settings-nmcli(5)`, dal pacchetto di Rocky 9: `802-3-ethernet.mtu`.
- **Kernel:** `Documentation/networking/ip-sysctl.rst`: `tcp_mtu_probing`, `ip_no_pmtu_disc`, `mtu_expires`, `tcp_retries2`; `segmentation-offloads.rst`: perché `tcpdump` vede segmenti più grandi dell'MTU.

## Diario

Domande numerate, risposte e correzioni dei passi. Per il guasto: sintomi, ipotesi, indizi usati e cosa me l'ha fatto capire.

## Sintesi

Da scrivere a lezione finita, con le tue parole.

---

← [[08-firewall|Lezione 08 — Il firewall]] · → Lezione 10 — IPv6 (in preparazione) · ↑ [[networking/00-percorso|Il percorso]] · [[mappa-networking|Networking]]
