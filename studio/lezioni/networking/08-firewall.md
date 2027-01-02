---
tags:
  - lezione
  - networking
aliases:
  - Networking 08 — Il firewall
---
# Networking 08 — Il firewall

Il router della filiale fa passare tutto. Un PC della `lan` può bussare a qualunque porta del server, il server può entrare nei PC, e chi arriva dal lato di internet trova la porta SSH del router aperta. Funziona, e nessuno se n'è mai accorto: un permesso di troppo non dà messaggi d'errore. In questa lezione decidi che cosa deve passare e chiudi il resto, su un router a cui arrivi solo attraverso la rete che stai per chiudere. Riferimenti: [[networking/00-percorso|Il percorso]], [[07-porte-tcp-udp|Networking 07]], [[04-il-nat|Networking 04]], [[firewall|Il firewall]], [[laboratorio-port-scanner|Port scanner con nc]], `man nft`, `man conntrack`, `man firewall-cmd`. Le fonti, con le pagine, sono in fondo.

## La topologia

```mermaid
flowchart TD
    MAC["Mac<br/>192.168.56.1"] --- GES(["rete gestione<br/>192.168.56.0/24"])
    GES ---|"enp0s8 .10"| ARCH["net-arch<br/>client"]
    GES ---|"enp0s8 .30"| DEB["net-debian<br/>router<br/>firewall: nftables"]
    GES ---|"enp0s8 .20"| ROCKY["net-rocky<br/>server, sito :80<br/>firewall: firewalld"]
    ARCH ---|"enp0s9 .10"| LAN(["rete lan<br/>192.168.10.0/24"])
    DEB ---|"enp0s9 .1"| LAN
    DEB ---|"enp0s10 .1"| SRV(["rete srv<br/>192.168.20.0/24"])
    ROCKY ---|"enp0s9 .20"| SRV
    DEB -->|"enp0s3"| NET(["NAT di VirtualBox,<br/>internet"])
```

| VM | In questa lezione | `enp0s8`, gestione | `enp0s9` | `enp0s10` |
|---|---|---|---|---|
| `net-arch` | il client: da qui provi che cosa passa e che cosa no | `192.168.56.10` | `lan`, `192.168.10.10/24` dal DHCP | — |
| `net-debian` | il router: il firewall lo scrivi qui, a mano, in nftables | `192.168.56.30` | `lan`, `192.168.10.1/24` | `srv`, `192.168.20.1/24` |
| `net-rocky` | il server: ha già il suo firewall, `firewalld` | `192.168.56.20` | `srv`, `192.168.20.20/24` | — |

**Stato di partenza.** La fine della [[07-porte-tcp-udp|lezione 07]]: `sito.service` serve la pagina sulla porta 80 della Rocky, il router fa da NAT, DHCP e DNS. In `/etc/nftables.conf` il router ha la tabella del NAT della lezione 04 e una tabella `filter` vuota, che non filtra niente. `net-arch2` resta spenta.

**Cosa serve da internet.** Niente di nuovo da scaricare: sulla Debian `conntrack` c'è dalla lezione 04 (se manca: `sudo apt install -y conntrack`). Una prova bussa a `1.1.1.1`, per controllare che si esca ancora.

**La rete di gestione resta fuori.** Da `gestione` entri con SSH nelle VM: se la chiudi, la lezione finisce lì. Per questo la prima regola che scrivi è la sua, e prima di quella costruisci una procedura che annulla le regole da sola.

## Prima di cominciare

> [!example]- Sul Mac, con le VM spente
> ```sh
> make rete-stato
> NOME=inizio-08 make rete-istantanea
> make rete-avvia
> ```
>
> `rete-stato` deve dare tutte le VM `poweroff`. Se `inizio-08` c'è già da un giro precedente, `rete-istantanea` la rifiuta: salta la riga e torna a quella, a VM spente, con `NOME=inizio-08 make rete-ripristina`.

Poi apri quattro terminali: il Mac; la Arch, con `ssh remoto@192.168.56.10`; la Rocky, con `ssh remoto@192.168.56.20`; la Debian, con `ssh remoto@192.168.56.30`. Sulla Debian ne aprirai uno nuovo ogni volta che provi una regola: dal passo 3 saprai perché.

**Le prove, sempre le stesse.** Un firewall si controlla da fuori, e si ricontrolla tutto dopo ogni modifica. Scrivi una volta sola un file con le prove, uguale sulle due macchine.

> [!example]- Sulla Arch e sulla Rocky
> ```sh
> cat > ~/prove.sh << 'FINE'
> # Una riga per flusso. Gli esiti sono i quattro della lezione 07.
> porta() {
>   case "$(ncat -z -v -w 3 "$2" "$3" 2>&1)" in
>     *Connected*)  e=riuscita ;;
>     *refused*)    e=rifiutata ;;
>     *'No route'*) e=irraggiungibile ;;
>     *TIMEOUT*)    e=scaduta ;;
>     *)            e='?' ;;
>   esac
>   printf '%-22s %s\n' "$1" "$e"
> }
> prova() {
>   d=$1; shift
>   if "$@" > /dev/null 2>&1; then e=riuscita; else e='nessuna risposta'; fi
>   printf '%-22s %s\n' "$d" "$e"
> }
> nome() { dig "$@" +short +tries=1 +time=3 sito.filiale.internal | grep -qx 192.168.20.20; }
> case "$(uname -n)" in
>   net-arch)
>     prova 'nome, UDP'        nome @192.168.10.1
>     prova 'nome, TCP'        nome +tcp @192.168.10.1
>     prova 'ping router'      ping -c 1 -W 3 192.168.10.1
>     prova 'ping Rocky'       ping -c 1 -W 3 192.168.20.20
>     prova 'ping internet'    ping -c 1 -W 3 1.1.1.1
>     porta 'internet, 80'     1.1.1.1 80
>     porta 'Rocky, 80 sito'   192.168.20.20 80
>     porta 'Rocky, 22 SSH'    192.168.20.20 22
>     porta 'Rocky, 8080'      192.168.20.20 8080
>     porta 'router, 22 SSH'   192.168.10.1 22 ;;
>   net-rocky)
>     prova 'nome, UDP'        nome @192.168.20.1
>     prova 'nome, TCP'        nome +tcp @192.168.20.1
>     prova 'ping router'      ping -c 1 -W 3 192.168.20.1
>     porta 'internet, 80'     1.1.1.1 80
>     porta 'Arch, 22 SSH'     192.168.10.10 22
>     porta 'router, 22 SSH'   192.168.20.1 22 ;;
> esac
> FINE
> bash ~/prove.sh
> ```
>
> `ncat -z` (*zero I/O*) apre la connessione e la chiude, senza mandare niente. `-w 3` è il tempo massimo: senza, ogni porta chiusa in silenzio ti costa dieci secondi.

> [!check]- Che cosa stampa, prima del firewall
> ```text
> (Arch)                                   (Rocky)
> nome, UDP              riuscita          nome, UDP              riuscita
> nome, TCP              riuscita          nome, TCP              riuscita
> ping router            riuscita          ping router            riuscita
> ping Rocky             riuscita          internet, 80           riuscita
> ping internet          riuscita          Arch, 22 SSH           riuscita
> internet, 80           riuscita          router, 22 SSH         riuscita
> Rocky, 80 sito         riuscita
> Rocky, 22 SSH          riuscita
> Rocky, 8080            irraggiungibile
> router, 22 SSH         riuscita
> ```
>
> È quasi tutto aperto. L'unica porta fermata è la 8080 della Rocky: la rifiuta il firewall della Rocky, come nel passo 3 della lezione 07. Se una riga è diversa, la lezione non parte dal punto giusto: aspetta un minuto che le VM finiscano di avviarsi e ripeti.

**Se rifai un passo.** Dal passo 4 in poi il lavoro sta in un file solo sul router, `/etc/nftables.nuovo`: i passi lo fanno crescere uno sull'altro. Se ti perdi, `sudo nft list ruleset` dice che regole sono in funzione adesso, `/etc/nftables.conf` quali tornano al prossimo avvio.

**Se resti chiuso fuori lo stesso.** La finestra della VM in VirtualBox è uno schermo e una tastiera attaccati alla macchina: non passa dalla rete, quindi nessuna regola la chiude. Apri VirtualBox, doppio clic su `net-debian`, entra come `remoto` e scrivi `sudo nft -f /etc/nftables.conf`. Se è sbagliato anche quel file, `sudo nft flush ruleset` toglie ogni regola, NAT compreso. Se non sai più che cosa hai cambiato: `make rete-spegni`, poi `NOME=inizio-08 make rete-ripristina`.

## La mappa

| # | Passo | Stato |
|---|---|---|
| 1 | L'inventario del traffico | — |
| 2 | Da dove passa un pacchetto | — |
| 3 | Il ritorno automatico | — |
| 4 | Chi entra nel router | — |
| 5 | Chi attraversa il router | — |
| 6 | Connessioni aperte e connessioni nuove | — |
| 7 | DROP o REJECT | — |
| 8 | Quale regola lo scarta | — |
| 9 | Il firewall della Rocky | — |
| 10 | Il riavvio | — |
| G | Il guasto: il sito scade | — |

---

## 1. L'inventario del traffico

**Situazione.** Stai per scrivere un firewall che scarta tutto ciò che non è permesso. Ciò che dimentichi di permettere smette di funzionare, e magari non subito. Prima delle regole serve l'elenco di chi parla con chi.

> [!info] Il contesto
> **Lo scenario.** In azienda nessuno ha l'elenco. C'è un disegno vecchio, c'è chi si ricorda qualcosa, e c'è il traffico vero, che è l'unico a dire la verità: di solito ne dice di più di quello che ti aspettavi.
> - **Firewall** («parete tagliafuoco»): il muro che in un edificio impedisce all'incendio di passare da una parte all'altra. In rete è il programma che decide quali pacchetti passano da un lato all'altro.
> - **Flusso** (*flow*): i pacchetti di una stessa conversazione. Lo descrivi con cinque dati: da chi, a chi, con quale protocollo, da quale porta, a quale porta. Per una regola la porta di partenza non serve: la sceglie il client, a caso.
> - **Inventario:** l'elenco dei flussi che esistono, e per ognuno se deve esistere.
>
> **Perché conta.** Le regole si scrivono in dieci minuti. Il danno lo fa la riga che manca nell'elenco: il salvataggio notturno, il rinnovo di un indirizzo, il server che manda gli allarmi.

**Previsione.** Prima di guardare, scrivi l'elenco a memoria, dalle lezioni 03-07: chi parla con il router? Chi lo attraversa? Con chi parla il router, di sua iniziativa? Conta quanti flussi hai trovato, e poi confronta.

> [!example]- Sulla Debian: che cosa offre il router
> ```sh
> sudo ss -tulnp
> ```

> [!example]- Sulla Arch e sulla Rocky: fai un po' di traffico
> ```sh
> bash ~/prove.sh > /dev/null; curl -sS -m 5 http://sito.filiale.internal/
> ```

> [!example]- Sulla Debian: che cosa è passato davvero
> ```sh
> sudo conntrack -L 2> /dev/null | grep -v 'src=127' | sort | cut -c 1-150
> ```
>
> È la tabella della [[04-il-nat|lezione 04]]: conntrack segna ogni conversazione che entra nel router, lo attraversa o ne esce. Il primo `src` è chi l'ha cominciata, `dst` e `dport` sono la destinazione che ha chiesto.

> [!example]- Sul Mac: le tue strade
> ```sh
> ssh remoto@192.168.56.30 true; echo "codice $?"
> ssh -p 2230 -o ConnectTimeout=5 remoto@127.0.0.1 true; echo "codice $?"
> curl -sS -m 5 http://192.168.56.20/; echo "codice $?"
> ```
>
> `true` è un comando che non fa niente e riesce sempre: qui serve solo a sapere se si entra. Con la password o con la chiave, come fai di solito.

> [!check]- Verifica
> `ss` elenca `dnsmasq` sulla porta 53, UDP e TCP, e sulla 67 UDP; `sshd` sulla 22 di **tutti** gli indirizzi, `0.0.0.0`; e la 68 di `dhcpcd`, che chiede l'indirizzo della scheda NAT. Le righe con le parentesi quadre sono IPv6, e aspettano la lezione 10.
>
> `conntrack` ha qualche decina di righe. Molte sono lo stesso flusso ripetuto: quando `src`, `dst` e `dport` sono uguali, cambia solo la porta di partenza, `sport`.
>
> Sul Mac i tre comandi riescono, codice 0. Il secondo usa la porta 2230 del Mac, quella che nella preparazione del [[networking/00-percorso|percorso]] ti serviva per entrare la prima volta: VirtualBox la inoltra alla scheda NAT del router, `enp0s3`. **Visto dal router, quello è qualcuno che entra da internet.** Il terzo apre il sito dalla rete di gestione, senza attraversare il router.
>
> L'inventario intero:
>
> | # | Chi comincia | Verso | Protocollo e porta | A che cosa serve | Deve passare? |
> |---|---|---|---|---|---|
> | 1 | Mac, da `gestione` | router | TCP 22 | amministrarlo | sì |
> | 2 | `lan` e `srv` | router | UDP e TCP 53 | i nomi | sì |
> | 3 | `lan` | router | UDP 67 | l'indirizzo dal DHCP, e il rinnovo ogni sei ore | sì |
> | 4 | tutti | router | ICMP, *echo request* | `ping`, per cercare un guasto | sì |
> | 5 | router | se stesso, su `lo` | tutto | i suoi programmi chiedono i nomi al suo DNS | sì |
> | 6 | router | internet | DNS verso `1.1.1.1`, l'ora, gli aggiornamenti, il DHCP di `enp0s3` | far funzionare il router | sì |
> | 7 | `lan` e `srv` | internet | tutto | navigare, aggiornarsi | sì |
> | 8 | `lan` | Rocky | TCP 80 | il sito | sì |
> | 9 | `lan` | Rocky | TCP 22 | entrare nel server, copiare file | sì |
> | 10 | `lan` e `srv` | l'una verso l'altra | ICMP, *echo request* | `ping`, per cercare un guasto | sì |
> | 11 | `lan` | Rocky | le altre porte | niente | no |
> | 12 | Rocky | `lan` | connessioni nuove | niente: un server risponde, non chiama i PC | no |
> | 13 | `lan` e `srv` | router | TCP 22 | niente: si amministra da `gestione` | no |
> | 14 | internet | router | TCP 22 | era la porta 2230, per la preparazione | no |
> | 15 | Mac, da `gestione` | Rocky | TCP 80 | niente: aggira il router | no |
> | 16 | Mac, da `gestione` | Arch e Rocky | TCP 22 | amministrarle | sì |
>
> Le righe 1-14 le decide il router. La 15 e la 16 non lo attraversano: le decide la Rocky, al passo 9.

**La riga che manca di solito è la 3.** Il rinnovo dell'indirizzo avviene a metà del lease, che nella lezione 05 hai messo di dodici ore: ogni sei. Se fai l'inventario guardando il traffico per un quarto d'ora, quasi di sicuro non la vedi. Lo stesso vale per gli aggiornamenti notturni e per i salvataggi del fine settimana. Per questo l'elenco si fa con tutte e due le fonti: ciò che passa e ciò che è configurato.

---

## 2. Da dove passa un pacchetto

**Situazione.** Nel file del router ci sono già tre catene vuote: `input`, `forward`, `output`. Una regola messa in quella sbagliata non dà errori, e non fa niente. Prima di scriverne una guardi da quali catene passano i pacchetti dell'inventario.

> [!info] Il contesto
> **Lo scenario.** «Ho bloccato la porta sul router, ma il server risponde ancora»: la regola è in `input`, e quel traffico il router lo attraversa soltanto. È l'errore più comune di chi arriva dal firewall di un server.
> - **Netfilter** (*network filter*): i punti del kernel in cui un pacchetto in transito si può esaminare. Ogni punto è un ***hook***, «gancio»: ci si appende una catena di regole.
> - **`input`**, «ingresso»: per i pacchetti destinati al router stesso. **`forward`**, «inoltro»: per quelli che lo attraversano. **`output`**, «uscita»: per quelli che genera lui.
> - **`prerouting`** e **`postrouting`**: prima e dopo la scelta della strada. Il secondo l'hai già usato per il NAT.
>
> **Perché conta.** La scelta fra `input` e `forward` dipende da una cosa sola: l'indirizzo di destinazione è del router oppure no.

I nomi e l'ordine vengono da `nft(8)`; la prova di questo passo li controlla.

```mermaid
flowchart TD
    E(["un pacchetto entra<br/>da una scheda"]) --> PRE["prerouting"]
    PRE --> R{"Scelta della strada:<br/>per chi è?"}
    R -->|"per il router"| INP["input"] --> PRG["programmi del router"]
    R -->|"per un'altra macchina"| FWD["forward"] --> POST["postrouting"]
    PRG -->|"ciò che scrivono loro"| OUT["output"] --> POST
    POST --> U(["esce da una scheda"])
```

**Previsione.** Per ognuno di questi `ping` scrivi da quali dei cinque punti passa la richiesta: la Arch verso `192.168.10.1`; la Arch verso `192.168.20.20`; il router verso `192.168.20.20`. E la Arch verso `192.168.20.1`, che è l'indirizzo del router **dall'altra parte**?

Metti una spia su ogni punto: una tabella a parte, che conta le richieste di `ping` e non ferma niente.

> [!example]- Sulla Debian
> ```sh
> sudo nft -f - << 'FINE'
> table inet spia {
>   chain prerouting  { type filter hook prerouting  priority 0; icmp type echo-request counter; }
>   chain input       { type filter hook input       priority 0; icmp type echo-request counter; }
>   chain forward     { type filter hook forward     priority 0; icmp type echo-request counter; }
>   chain output      { type filter hook output      priority 0; icmp type echo-request counter; }
>   chain postrouting { type filter hook postrouting priority 0; icmp type echo-request counter; }
> }
> FINE
> ```
>
> `-f -` legge le regole da ciò che segue invece che da un file. `counter` è un contatore: conta i pacchetti che arrivano fin lì.

> [!example]- 1. Sulla Arch: verso il router
> ```sh
> ping -c 3 192.168.10.1
> ```

> [!example]- Dopo ogni ping, sulla Debian: leggi e azzera
> ```sh
> sudo nft reset rules table inet spia | grep -E 'chain|counter'
> ```

> [!example]- 2. Sulla Arch: verso la Rocky
> ```sh
> ping -c 3 192.168.20.20
> ```

> [!example]- 3. Sulla Debian: dal router verso la Rocky
> ```sh
> ping -c 3 192.168.20.20
> ```

> [!example]- 4. Sulla Arch: verso l'altro indirizzo del router
> ```sh
> ping -c 3 192.168.20.1
> ```

> [!check]- Verifica
> `reset rules` stampa le regole con i contatori e poi li riporta a zero. Dove leggi `packets 3` la richiesta è passata, dove leggi `packets 0` no:
>
> | `ping` | `prerouting` | `input` | `forward` | `output` | `postrouting` |
> |---|---|---|---|---|---|
> | 1. Arch → `192.168.10.1` | 3 | 3 | 0 | 0 | 0 |
> | 2. Arch → `192.168.20.20` | 3 | 0 | 3 | 0 | 3 |
> | 3. router → `192.168.20.20` | 0 | 0 | 0 | 3 | 3 |
> | 4. Arch → `192.168.20.1` | 3 | 3 | 0 | 0 | 0 |
>
> Nessun pacchetto passa sia da `input` sia da `forward`: o è per il router, o lo attraversa. La quarta riga è quella che inganna. L'indirizzo sta sulla scheda verso `srv`, ma è un indirizzo **del router**: il pacchetto è arrivato, e non attraversa niente. Vuol dire anche che chi sta nella `lan` raggiunge i servizi del router da tutti i suoi indirizzi: una regola scritta solo su `192.168.10.1` ne lascerebbe scoperti tre, perché il router ha un indirizzo per scheda.

**Togli la spia.**

> [!example]- Sulla Debian
> ```sh
> sudo nft delete table inet spia
> sudo nft list tables
> ```

Restano `table inet filter` e `table ip nat`.

**Completa l'inventario** con la catena di ogni riga, prima di leggere sotto.

| Righe | Catena | Perché |
|---|---|---|
| 1-5, 13, 14 | `input` del router | la destinazione è un indirizzo del router |
| 7-12 | `forward` del router | la destinazione è un'altra macchina |
| 6 | `output` del router | comincia il router |
| 15, 16 | `input` della Rocky e della Arch | sulla rete di gestione il router non è in mezzo |

**Come si legge una catena.** Queste cinque regole valgono per tutto il resto della lezione.

1. Le regole si leggono **dall'alto in basso**. La prima che corrisponde e dà un verdetto chiude la catena: quelle sotto non le legge nessuno.
2. I **verdetti** sono `accept` («accetta»), `drop` («lascia cadere») e `reject` («respingi»: scarta e avvisa chi ha mandato). `counter` non è un verdetto: conta, e la lettura continua.
3. Chi arriva in fondo prende la ***policy***, il verdetto di partenza della catena: `accept` se non scrivi niente.
4. Sullo stesso hook possono stare più catene, anche in tabelle diverse. Si leggono in ordine di **priorità**, dal numero più basso: `filter` è il nome del numero 0.
5. **`drop` è definitivo, `accept` no.** Uno scarto ferma il pacchetto lì. Un `accept` chiude solo la catena in cui sta: le catene dopo lo esaminano ancora, e possono scartarlo.

---

## 3. Il ritorno automatico

**Situazione.** Stai per scrivere regole che scartano, su una macchina che raggiungi solo con la rete. Al primo errore ti chiudi fuori. Prima della prima regola ti costruisci la via del ritorno, e la provi sbagliando apposta.

> [!info] Il contesto
> **Lo scenario.** Un router in un'altra città, le nove di sera, una regola dimenticata. Chi sta sul posto non sa entrare in una console, e il primo treno è domattina.
> - **Ritorno automatico** (*rollback*, «riavvolgimento»): prima di cambiare le regole prepari un timer che rimette quelle di prima. Se dopo la modifica entri ancora, fermi il timer. Se non entri più, non devi fare niente: aspetti.
> - È lo stesso giro di `iptables-apply`, che applica le regole e ti chiede se vanno bene: chi si è tagliato fuori non può rispondere, e dopo un po' lui torna indietro.
> - **systemd-run:** crea al volo un servizio, o un timer, senza scriverne il file. Il timer vive nel router: non gli serve la tua connessione.
>
> **Perché conta.** Il timer si arma **prima** di caricare le regole. Dopo potresti non riuscire più a scrivere il comando.

**Previsione.** Metti `policy drop` alla catena `input`, che non ha regole, e carichi il file dal tuo terminale SSH. Che cosa succede al terminale già aperto? E a un `ssh` nuovo dal Mac? Il ping dalla Arch alla Rocky passerà ancora?

**Prima a mano.** `/etc/nftables.conf` è il file buono, quello che il router carica all'avvio: non lo tocchi. Lavori su una copia.

> [!example]- Sulla Debian: una copia, con una riga che ti taglia fuori
> ```sh
> sudo sed 's/hook input priority filter;/& policy drop;/' /etc/nftables.conf | sudo tee /etc/nftables.nuovo
> sudo nft -c -f /etc/nftables.nuovo; echo "codice $?"
> ```
>
> `sed` aggiunge `policy drop;` alla riga della catena `input` (`&` è il testo che ha trovato). `nft -c` (*check*) controlla il file e non carica niente: codice 0 vuol dire che è scritto bene, non che ti lascia entrare.

> [!example]- Sulla Debian: arma il ritorno, e solo dopo carica
> ```sh
> sudo systemd-run --unit=ritorno --on-active=60 --timer-property=AccuracySec=1s /usr/sbin/nft -f /etc/nftables.conf
> systemctl list-timers --no-pager ritorno.timer
> sudo nft -f /etc/nftables.nuovo
> ```
>
> `--on-active=60`: fra sessanta secondi. `AccuracySec=1s`: di suo systemd può far scattare un timer fino a un minuto più tardi, per raggrupparlo con altri; qui il ritardo lo vuoi piccolo. Prima di lanciare la terza riga controlla che la seconda mostri `ritorno.timer`, con il tempo che scende. Se dice `0 timers listed`, il minuto è già passato e non c'è più nessun ritorno: rilancia la prima riga.

> [!example]- Subito, sul Mac e sulla Arch
> ```sh
> ssh -o ConnectTimeout=5 remoto@192.168.56.30 true; echo "codice $?"
> ```
>
> Sulla Arch, intanto: `ping -c 3 192.168.20.20` e `ping -c 3 192.168.10.1`. Nel terminale della Debian prova a premere Invio, una volta.

> [!check]- Verifica
> - Il terminale della Debian non risponde più ai tasti. La connessione è ancora in piedi per tutti e due i lati, ma i tuoi pacchetti il router li scarta in `input`.
> - L'`ssh` nuovo scade: codice 255, con `Operation timed out` o `Connection timed out`.
> - Il ping della Arch verso la Rocky **passa**: attraversa il router, e `forward` non l'hai toccata. Verso `192.168.10.1` no.
> - Dopo un minuto il ritorno scatta e `ssh` dal Mac entra di nuovo. Si riprende anche il terminale bloccato, con i tasti che avevi premuto, ma può metterci un altro minuto: TCP rispedisce ciò che non è arrivato aspettando ogni volta il doppio. Se non hai voglia di aspettare, chiudi la finestra e aprine una nuova.
>
> Non hai fatto niente per rientrare: ha fatto tutto il timer. Un riavvio avrebbe avuto lo stesso effetto, perché all'avvio il router legge `/etc/nftables.conf`, e quello non l'hai mai cambiato.

**Il terminale di prima non è una prova.** Fra poco scriverai una regola che lascia continuare le connessioni già aperte. Da quel momento il tuo terminale funzionerà anche con regole che non fanno entrare più nessuno, e te ne accorgeresti il giorno dopo. **Si prova sempre con una connessione nuova.**

**Ora in uno script**, così non dimentichi un pezzo. Lo script ha due verbi. `prova` controlla il file nuovo, arma il ritorno e carica. `tieni` ferma il ritorno e salva, ma solo se nel frattempo qualcuno è entrato con una connessione SSH nuova: è la prova che si entra ancora.

> [!example]- Sulla Debian
> ```sh
> sudo tee /usr/local/sbin/regole << 'FINE'
> #!/bin/sh
> # regole prova   mette in funzione /etc/nftables.nuovo; dopo 3 minuti torna /etc/nftables.conf
> # regole tieni   ferma il ritorno e salva in /etc/nftables.conf le regole in prova
> set -eu
> export LC_ALL=C
> nuovo=/etc/nftables.nuovo
> buono=/etc/nftables.conf
> prova=/run/regole.prova
> prima=/run/regole.prima
>
> # Le connessioni SSH aperte in questo momento, una per riga
> sessioni() { ss -Htn state established 'sport = :22' | awk '{ print $4 }' | sort; }
>
> case "${1:-}" in
> prova)
>   cp "$nuovo" "$prova"
>   nft -c -f "$prova"
>   nft -c -f "$buono"
>   sessioni > "$prima"
>   systemctl stop ritorno.timer 2> /dev/null || true
>   systemd-run --quiet --collect --unit=ritorno --on-active=180 \
>     --timer-property=AccuracySec=1s /usr/sbin/nft -f "$buono"
>   nft -f "$prova"
>   echo "In prova per 3 minuti. Entra da un terminale nuovo: se tutto va, sudo regole tieni"
>   ;;
> tieni)
>   if ! systemctl is-active --quiet ritorno.timer; then
>     echo "Nessuna prova in corso: sono in funzione le regole salvate" >&2
>     exit 1
>   fi
>   if [ -z "$(sessioni | comm -13 "$prima" -)" ]; then
>     echo "Da quando provi non è entrato nessuno: apri un terminale nuovo, e lancia da lì" >&2
>     exit 1
>   fi
>   systemctl stop ritorno.timer
>   cp "$prova" "$buono"
>   echo "Salvate in $buono"
>   ;;
> *)
>   echo "uso: regole prova|tieni" >&2
>   exit 2
>   ;;
> esac
> FINE
> sudo chmod 755 /usr/local/sbin/regole
> ```
>
> `set -e` ferma lo script al primo comando che fallisce: se il file nuovo ha un errore, si esce prima di armare e di caricare. L'errore nomina `/run/regole.prova`, la copia che lo script prova; il numero di riga è lo stesso. `comm -13` confronta due elenchi ordinati e stampa ciò che è solo nel secondo: le connessioni che prima non c'erano. `LC_ALL=C` fa ordinare gli elenchi allo stesso modo in ogni terminale, qualunque lingua abbia.

**Previsione.** `/etc/nftables.nuovo` è ancora quello che ti taglia fuori. Lanci `sudo regole prova`, poi dallo stesso terminale `sudo regole tieni`. Che cosa succede, e quanto dura?

> [!example]- Sulla Debian
> ```sh
> sudo regole prova
> ```

> [!example]- Sul Mac, subito e poi dopo tre minuti
> ```sh
> ssh -o ConnectTimeout=5 remoto@192.168.56.30 'sudo regole tieni'; echo "codice $?"
> ```
>
> Se `sudo` ti chiede la password in una riga così, aggiungi `-t` dopo `ssh`: gli dà un terminale in cui chiederla.

> [!check]- Verifica
> Il primo `ssh` scade, codice 255: nessuno può entrare, quindi nessuno può salvare quelle regole. Dopo tre minuti lo stesso comando entra, e `regole` risponde `Nessuna prova in corso: sono in funzione le regole salvate`, codice 1. **Le regole sbagliate non sono mai finite nel file buono.**

Da qui in poi non carichi più un file a mano. Il giro è sempre questo: modifichi `/etc/nftables.nuovo`, `sudo regole prova`, provi da fuori, apri un terminale nuovo e da lì `sudo regole tieni`. Se in mezzo passano i tre minuti, in funzione c'è di nuovo il file salvato, e le prove danno gli esiti di prima: rilancia `sudo regole prova` e ripeti.

> [!warning] `stop` e `restart` non sono `reload`
> `systemctl stop nftables` non ferma un programma: lancia `nft flush ruleset`, cioè **toglie tutte le regole**, NAT compreso. `restart` fa la stessa cosa e poi le rimette, con un attimo in cui il router è aperto. `systemctl reload nftables`, come `nft -f`, sostituisce tutto in un colpo solo: o entra in funzione il file intero, o restano le regole di prima.

---

## 4. Chi entra nel router

**Situazione.** Cominci dalla catena `input`: le righe 1-5, 13 e 14 dell'inventario. Chiudi subito tutto tranne SSH da `gestione`, e poi riapri una riga alla volta, guardando ogni volta che cosa torna a funzionare. Il laboratorio è tuo, e puoi romperlo: vedere che cosa manca è il modo più svelto per capire a che cosa serve ogni regola.

> [!info] Il contesto
> **Lo scenario.** Un router di filiale fa anche da DNS e da DHCP. Chi lo chiude senza pensarci spegne la filiale: non subito, un pezzo per volta.
> - ***Default deny***, «di partenza, no»: si scarta tutto, e si scrive ciò che passa. Il contrario, elencare ciò che è vietato, lascia aperto ogni servizio che nascerà domani.
> - **Firewall con stato** (*stateful*): un firewall che ricorda le conversazioni. Prima ogni pacchetto si giudicava da solo, e per far passare le risposte bisognava aprire anche al ritorno.
> - **`ct state`** (*connection tracking state*, «stato secondo conntrack»): `new`, il primo pacchetto di una conversazione; `established`, uno di una conversazione che ha già avuto risposta; `related`, uno legato a una conversazione che c'è, come un errore ICMP; `invalid`, uno che non appartiene a niente.
>
> **Perché conta.** Una regola sola, quella dello stato, fa passare le risposte di tutto. Senza, il router non riesce nemmeno a farsi le sue domande.

**Il file di partenza.** Lo riscrivi intero, con la prima regola. È quella della rete di gestione, e sta in cima, prima di qualunque scarto: così nessuna riga aggiunta sotto te la può togliere.

> [!example]- Sulla Debian
> ```sh
> sudo tee /etc/nftables.nuovo << 'FINE'
> #!/usr/sbin/nft -f
>
> flush ruleset
>
> table inet filter {
> 	chain input {
> 		type filter hook input priority filter; policy drop;
>
> 		iifname "enp0s8" tcp dport 22 counter accept
>
> 		counter
> 	}
> 	chain forward {
> 		type filter hook forward priority filter; policy accept;
> 	}
> 	chain output {
> 		type filter hook output priority filter; policy accept;
> 	}
> }
> table ip nat {
> 	chain postrouting {
> 		type nat hook postrouting priority srcnat; policy accept;
> 		oifname "enp0s3" masquerade
> 	}
> }
> FINE
> sudo regole prova
> ```
>
> Una regola si legge come una frase. `iifname` (*input interface name*) è la scheda da cui il pacchetto entra, `tcp dport` (*destination port*) la porta a cui è diretto: «chi entra da `enp0s8`, verso la porta TCP 22: conta, accetta». L'ultima riga, `counter` da solo, conta chi arriva in fondo: chi sta per prendersi la policy.

**Previsione.** Con una regola sola: chi entra ancora con SSH? Quali righe di `prove.sh` cambieranno sulla Arch? E il router, che in uscita non ha limiti, riuscirà a fare `ping 1.1.1.1`?

> [!example]- Sul Mac
> ```sh
> ssh -o ConnectTimeout=5 remoto@192.168.56.30 true; echo "codice $?"
> ```

> [!example]- Sulla Arch
> ```sh
> bash ~/prove.sh
> ```

> [!example]- Sulla Debian
> ```sh
> ping -c 2 -W 2 1.1.1.1
> getent hosts sito.filiale.internal; echo "codice $?"
> ```

> [!check]- Verifica
> Dal Mac si entra, codice 0. Sulla Arch si spengono i servizi del router, e solo quelli: i due nomi e `ping router` danno `nessuna risposta`, `router, 22 SSH` è `scaduta`. Il sito, per indirizzo, si apre ancora: attraversa il router.
>
> Sulla Debian il ping a `1.1.1.1` perde tutto, `100% packet loss`. La domanda è uscita, `output` accetta. È la **risposta** che non rientra: per la catena `input` è un pacchetto che nessuna regola conosce. Anche `getent` non trova il nome, codice 2, e ci mette parecchio: il router chiede i nomi a se stesso, sulla scheda `lo`, e anche quel pacchetto passa da `input`.

**Una regola, una prova.** Da qui aggiungi una cosa sola per volta, con l'editor che usi (`sudo nano /etc/nftables.nuovo`), e dopo ognuna guardi da fuori che cosa è cambiato. Se ne aggiungi cinque e qualcosa si rompe, non sai quale.

**Le risposte.** Sotto la regola di SSH, le due righe dello stato:

```nft
		ct state established,related counter accept
		ct state invalid counter drop
```

> [!example]- Sulla Debian
> ```sh
> sudo regole prova
> ping -c 2 -W 2 1.1.1.1
> getent hosts sito.filiale.internal; echo "codice $?"
> ```

> [!example]- Sulla Arch: e da fuori?
> ```sh
> bash ~/prove.sh
> ```

> [!check]- Verifica
> Il ping adesso riceve risposta: conntrack ha visto uscire la domanda e riconosce ciò che torna. Non serve scrivere da chi, né su quale porta. `getent` invece fallisce ancora: la sua domanda è `new`, e viene dal router stesso.
>
> Sulla Arch gli esiti sono gli stessi di prima. Queste righe servono alle conversazioni già cominciate: chi bussa da fuori deve ancora cominciare, e nessuna regola glielo permette.

**Il router con se stesso.** Sotto le righe dello stato:

```nft
		iifname "lo" counter accept
```

> [!example]- Sulla Debian
> ```sh
> sudo regole prova
> getent hosts sito.filiale.internal; echo "codice $?"
> ```

> [!example]- Sulla Arch: e da fuori?
> ```sh
> bash ~/prove.sh
> ```

Sulla Debian esce `192.168.20.20`, codice 0. `lo` (*loopback*, «giro che torna indietro») è la scheda con cui una macchina parla a se stessa: chi la chiude rompe i propri programmi, e gli errori parlano d'altro. Sulla Arch ancora niente di nuovo, ed è giusto così: da fuori nessuno entra da `lo`.

**I servizi per le reti interne.** Il ping e i nomi, righe 4 e 2 dell'inventario. Tre righe, una alla volta, ognuna sotto l'altra. La prima, sotto `lo`:

```nft
		icmp type echo-request counter accept
```

> [!example]- Dopo ogni riga, sulla Debian
> ```sh
> sudo regole prova
> ```

> [!example]- Dopo ogni riga, sulla Arch
> ```sh
> bash ~/prove.sh
> ```

La seconda:

```nft
		iifname { "enp0s9", "enp0s10" } udp dport 53 counter accept
```

La terza:

```nft
		iifname { "enp0s9", "enp0s10" } tcp dport 53 counter accept
```

Le graffe sono un insieme: «una di queste». Il DNS vuole due regole, perché le risposte lunghe passano in TCP, come hai visto nella lezione 06.

> [!example]- Dopo la terza, sulla Rocky
> ```sh
> bash ~/prove.sh
> ```

> [!check]- Verifica
> Ogni riga riaccende una prova sola: la prima `ping router`, la seconda `nome, UDP`, la terza `nome, TCP`. Se se ne accendono due, una delle regole è più larga di quello che credi.
>
> Alla fine sulla Arch è tutto com'era prima del firewall, tranne `router, 22 SSH`, che è `scaduta`. Lo stesso sulla Rocky. È quello che volevi: righe 2 e 4 aperte, 13 chiusa. Sembra finita.

**Previsione.** Riguarda l'inventario: quale riga di `input` non hai ancora permesso? `prove.sh` non se n'è accorto. Chi se ne accorgerebbe, e quando?

La riga 3, il DHCP. La Arch ha già il suo indirizzo, e lo tiene fino alla scadenza. Non aspettare sei ore: chiedi tu il rinnovo. Se dall'ultima `prova` sono passati tre minuti, in funzione c'è di nuovo il file salvato, che per ora lascia passare tutto: il rinnovo riuscirebbe e non vedresti niente. Nel dubbio, prima `sudo regole prova`.

> [!example]- Sulla Arch, da root (`su -`): chiedi il rinnovo adesso
> ```sh
> networkctl renew enp0s9; echo "codice $?"
> sleep 2; networkctl status enp0s9 --no-pager | grep 'DHCPv4 Client State'
> ```

> [!example]- Sulla Debian: che cosa ha visto il server
> ```sh
> sleep 5; sudo journalctl -u dnsmasq --since -1min --no-pager | grep -c DHCPACK
> sudo nft list chain inet filter input
> ```

> [!check]- Verifica
> `0`: nel registro di `dnsmasq` non c'è nessun `DHCPACK`, la conferma del rinnovo. La domanda del client si è fermata prima di lui, e il contatore in fondo alla catena è salito. Sulla Arch **non si rompe niente**: `networkctl renew` esce con codice 0, l'indirizzo c'è, le prove passano. L'unico segno è lo stato del client, `renewing` («sto rinnovando») al posto di `bound` («assegnato»), e nessuno va a leggerlo. Il client riproverebbe a chiedere fino alla dodicesima ora, poi perderebbe l'indirizzo. A quel punto nessuno penserebbe più a una regola scritta il giorno prima.

Aggiungi la riga che manca, sotto quelle del DNS. Il DHCP lo usa solo la `lan`:

```nft
		iifname "enp0s9" udp dport 67 counter accept
```

> [!example]- Sulla Debian
> ```sh
> sudo regole prova
> ```

La Arch però sta ancora aspettando la risposta alla domanda di prima, e finché aspetta un altro `renew` non manda niente. `reconfigure` la fa ricominciare da capo: lascia l'indirizzo e lo chiede di nuovo.

> [!example]- Sulla Arch, da root
> ```sh
> networkctl reconfigure enp0s9
> sleep 5; networkctl status enp0s9 --no-pager | grep 'DHCPv4 Client State'
> ```

> [!example]- Sulla Debian: e adesso?
> ```sh
> sleep 5; sudo journalctl -u dnsmasq --since -1min --no-pager | grep DHCPACK
> ```

Lo stato torna `bound`, e nel registro c'è una riga come `DHCPACK(enp0s9) 192.168.10.10 08:00:27:00:0a:03 net-arch`: il DHCP passa. Ripeti `prove.sh` sulle due macchine, poi salva, da un terminale **nuovo**.

> [!example]- Sul Mac
> ```sh
> ssh -t remoto@192.168.56.30 'sudo regole tieni'; echo "codice $?"
> ssh -p 2230 -o ConnectTimeout=5 remoto@127.0.0.1 true; echo "codice $?"
> ```

> [!check]- Verifica
> `Salvate in /etc/nftables.conf`, codice 0. La porta 2230 adesso non fa più entrare, codice 255: è la riga 14, internet verso la porta 22 del router. La regola in cima apre la 22 solo a chi entra da `enp0s8`.

**E il lato internet del router?** Anche `enp0s3` ha preso l'indirizzo da un DHCP, quello di VirtualBox, e il router lo deve rinnovare. Non serve una regola: qui il router è il **client**. Quando rinnova, la domanda la fa lui a un server che conosce già, e la risposta rientra con `established`. Quando invece chiede a tutti, in broadcast, come all'accensione, conntrack non sa abbinare la risposta alla domanda, e la policy la scarta. `dhcpcd` l'indirizzo lo prende lo stesso: in quei momenti legge i pacchetti direttamente dalla scheda, prima che ci arrivi nftables.

---

## 5. Chi attraversa il router

**Situazione.** La catena `forward`: le righe 7-12. Qui passa il lavoro degli altri, e non puoi chiudere tutto per vedere chi si lamenta. Fai il contrario: prima le regole che lasciano passare, ognuna con il suo contatore, a policy ancora aperta. Quando in fondo non arriva più nessuno che debba passare, chiudi.

> [!info] Il contesto
> **Lo scenario.** Un router in funzione da anni, a cui aggiungere un filtro senza fermare l'ufficio. Le regole si mettono di giorno, si guardano per una settimana, e si chiude in una finestra di manutenzione.
> - **Contatore in fondo:** l'ultima riga della catena, senza verdetto. Finché la policy è `accept` ti dice quanti pacchetti **avresti** scartato.
> - **`oifname`** (*output interface name*): la scheda da cui il pacchetto uscirà. In `forward` ci sono tutte e due, perché la strada è già stata scelta. In `input` non c'è: il pacchetto non esce.
> - **`ip daddr`** (*destination address*), `ip saddr` (*source address*): gli indirizzi di arrivo e di partenza.
>
> **Perché conta.** Chiudere per ultimo costa una settimana in più. Chiudere per primo costa una telefonata del direttore.

**Previsione.** Traduci in regole le righe 7, 8, 9 e 10 dell'inventario: da quale scheda, verso dove, quale porta. Le risposte della Rocky alla Arch hanno bisogno di una regola che va da `srv` a `lan`?

Riscrivi la catena `forward` di `/etc/nftables.nuovo` così, con le sole righe dello stato e il contatore in fondo:

```nft
	chain forward {
		type filter hook forward priority filter; policy accept;

		ct state established,related counter accept
		ct state invalid counter drop

		counter
	}
```

> [!example]- Dopo ogni modifica, sulla Debian: carica
> ```sh
> sudo regole prova
> ```

> [!example]- Sulla Arch: le quattro prove
> ```sh
> ping -c 1 192.168.20.20
> ncat -z -v -w 3 1.1.1.1 80
> ncat -z -v -w 3 192.168.20.20 80
> ncat -z -v -w 3 192.168.20.20 22
> ```

> [!example]- Dopo ogni prova, sulla Debian: conta
> ```sh
> sudo nft list chain inet filter forward
> ```

Le quattro prove riescono, e il contatore in fondo segna quattro pacchetti: i **primi** di ogni conversazione. Tutto il resto l'ha preso la riga `established,related`. Se la policy fosse già `drop`, quei quattro sarebbero quattro guasti.

Se sono più di quattro, qualcuno parla senza che tu glielo chieda. Di solito è l'ora: la Rocky, con `chronyd`, e la Arch, se ha un servizio dell'ora acceso, interrogano a intervalli dei server su internet, porta UDP 123. È la riga 7 dell'inventario: smettono di arrivare in fondo appena aggiungi la sua regola. Per vederli, sulla Debian: `sudo tcpdump -n -i any udp port 123`.

Ora aggiungi le regole **una alla volta**, sopra il `counter` da solo. Dopo ognuna carica, ripeti la sua prova dalla Arch e conta. A ogni caricamento i contatori ripartono da zero.

```nft
		iifname { "enp0s9", "enp0s10" } icmp type echo-request counter accept
```

```nft
		iifname { "enp0s9", "enp0s10" } oifname "enp0s3" counter accept
```

```nft
		iifname "enp0s9" ip daddr 192.168.20.20 tcp dport 80 counter accept
```

```nft
		iifname "enp0s9" ip daddr 192.168.20.20 tcp dport 22 counter accept
```

Quando ci sono tutte e quattro, rifai il giro completo da fuori.

> [!example]- Sulla Arch e sulla Rocky
> ```sh
> bash ~/prove.sh
> ```

> [!example]- Sulla Debian
> ```sh
> sudo nft list chain inet filter forward
> ```

> [!check]- Verifica
> Dopo ogni regola, la sua prova fa salire **lei** e lascia fermo il contatore in fondo (fino alla seconda regola ci può finire l'ora). Una regola che resta a zero dopo la sua prova è scritta male.
>
> Dopo il giro completo gli esiti sono quelli di prima: non stai ancora chiudendo niente. I contatori:
>
> - la prima riga, `established,related`, ha quasi tutti i pacchetti. È per questo che sta in alto, e che la Rocky non ha bisogno di una regola per rispondere;
> - in fondo ci sono due pacchetti. Li puoi nominare: la Arch verso la porta 8080 della Rocky, la Rocky verso la porta 22 della Arch. Sono le righe 11 e 12, quelle da chiudere.

Se in fondo ci fosse qualcosa che non sai nominare, qui ti fermeresti a cercarlo: come si fa, lo vedi al passo 8. Ora chiudi: nella catena `forward`, `policy accept` diventa `policy drop`.

> [!example]- Sulla Debian
> ```sh
> sudo regole prova
> ```

> [!example]- Sulla Arch e sulla Rocky
> ```sh
> bash ~/prove.sh
> ```

> [!example]- Sul Mac, se gli esiti sono quelli giusti
> ```sh
> ssh -t remoto@192.168.56.30 'sudo regole tieni'; echo "codice $?"
> ```

> [!check]- Verifica
> Sulla Arch cambia solo `Rocky, 8080`: da `irraggiungibile` a `scaduta`. Sulla Rocky cambia `Arch, 22 SSH`: da `riuscita` a `scaduta`. Tutto il resto passa come prima.
>
> La 8080 era chiusa già da prima, eppure l'esito è diverso. **È cambiato chi la ferma:** prima il firewall della Rocky, che rifiuta e lo dice; adesso il router, che scarta in silenzio e alla Rocky il pacchetto non arriva più.

**Perché `output` resta aperta.** È ciò che il router fa di sua iniziativa: nomi, ora, aggiornamenti. Su un server che tratta dati delicati si chiude anche quella, per ostacolare un programma malevolo che voglia mandare fuori qualcosa. Su questo router ogni riga in più sarebbe un guasto in attesa, e l'inventario dice che non c'è niente da vietare.

---

## 6. Connessioni aperte e connessioni nuove

**Situazione.** Ti chiedono di togliere subito l'SSH dalla `lan` alla Rocky: un PC è sospetto. Togli la regola, la prova dice che è chiusa. Chi era già dentro è ancora dentro.

> [!info] Il contesto
> **Lo scenario.** «Ho chiuso la porta mezz'ora fa, e dai registri l'intruso sta ancora copiando file.» Non è un errore delle regole: fanno quello che c'è scritto.
> - **`new`:** solo il primo pacchetto di una conversazione arriva fino alla regola della porta 22.
> - **`established`:** tutti quelli dopo escono dalla catena alla prima riga, senza che nessuno guardi la porta.
> - **`conntrack -D`** (*delete*): toglie una conversazione dalla tabella. Per il firewall, il pacchetto dopo sarà di nuovo il primo.
>
> **Perché conta.** Cambiare una regola decide chi entra da adesso. Chi è dentro va fatto uscire a parte.

**Previsione.** Apri una sessione SSH dalla Arch alla Rocky, attraverso il router. Poi togli la regola della porta 22 da `forward`. Nella sessione aperta scrivi `uptime`: risponde? E un `ssh` nuovo? Se dopo cancelli la voce da conntrack, che cosa cambia?

> [!example]- Sulla Arch, in un secondo terminale: entra e resta dentro
> ```sh
> ssh remoto@192.168.20.20
> ```

In `/etc/nftables.nuovo`, nella catena `forward`, cancella la riga con `tcp dport 22`.

> [!example]- Sulla Debian
> ```sh
> sudo regole prova
> sudo conntrack -L -p tcp --orig-src 192.168.10.10 --orig-port-dst 22
> ```

> [!example]- Sulla Arch: una connessione nuova
> ```sh
> ncat -z -v -w 3 192.168.20.20 22
> ```

Nella sessione aperta scrivi `uptime`.

> [!check]- Verifica
> `ncat` dice `TIMEOUT`: di nuovi non ne entrano. Nella sessione aperta `uptime` risponde, come se niente fosse. conntrack ha la riga di quella sessione, `ESTABLISHED`, e il firewall la fa passare alla prima regola.

**Falla uscire davvero.** Hai tre minuti dall'ultima `prova`; se sono passati, rilanciala.

> [!example]- Sulla Debian
> ```sh
> sudo regole prova
> sudo conntrack -D -p tcp --orig-src 192.168.10.10 --orig-port-dst 22
> ```

Nella sessione aperta scrivi di nuovo `uptime`, poi guarda i contatori.

> [!example]- Sulla Debian: dove si è fermato
> ```sh
> sudo nft list chain inet filter forward
> ```

> [!check]- Verifica
> La sessione è bloccata. Il tasto che hai premuto è diventato il primo pacchetto di una conversazione che conntrack non conosce più: per le regole è `new`, verso la porta 22, e nessuna lo accetta. Il contatore in fondo alla catena sale. Chi era dentro non riceve nemmeno un errore.

**Rimetti la regola.** Non hai salvato, quindi basta aspettare che il ritorno scatti. Riporta a posto anche il file di lavoro.

> [!example]- Sulla Debian
> ```sh
> sudo cp /etc/nftables.conf /etc/nftables.nuovo
> sudo regole prova
> ```

> [!example]- Sul Mac
> ```sh
> ssh -t remoto@192.168.56.30 'sudo regole tieni'; echo "codice $?"
> ```

Nella sessione bloccata aspetta qualche secondo e premi Invio: si riprende, perché la regola fa passare di nuovo il suo pacchetto e conntrack ricomincia a seguirla. Chiudila con `exit`.

**Il contrario è la stessa cosa.** Al passo 4 hai visto il router senza `established`: usciva la domanda e la risposta restava fuori. Le due regole fanno due lavori diversi, e un firewall con stato le vuole tutte e due: una decide **chi può cominciare**, l'altra lascia **finire** ciò che è cominciato.

---

## 7. DROP o REJECT

**Situazione.** Il firewall chiude in silenzio. Un collega della `lan` prova la porta sbagliata, aspetta, riprova, e ti scrive che «la rete è lenta». Decidi a chi rispondere di no, e a chi non rispondere.

> [!info] Il contesto
> **Lo scenario.** La stessa porta chiusa, vista dal client, può sembrare un guasto, un divieto o un servizio spento. Lo scegli tu, con una parola.
> - **`drop`**, «lascia cadere»: il pacchetto sparisce. Il client aspetta tutto il tempo che si è dato.
> - **`reject`**, «respingi»: il pacchetto sparisce, e a chi l'ha mandato torna un errore. **`icmpx`** è l'ICMP giusto per la famiglia del pacchetto, IPv4 o IPv6; `admin-prohibited` è il codice 13, «proibito dall'amministratore».
> - Il documento con i requisiti dei router IPv4 (RFC 1812) vuole che si possano fare tutte e due le cose, regola per regola, e consiglia di contare ciò che si scarta.
>
> **Perché conta.** Dentro l'azienda un no chiaro risparmia telefonate. Verso internet, rispondere a chiunque bussa è lavoro fatto per lui.

**Previsione.** Per la porta 8080 della Rocky, vista dalla Arch: con `drop`, con `reject`, e con un `reject` che manda un `RST`. Quale messaggio darà `ncat`, dopo quanto, e chi avrà risposto? Usa la tabella della lezione 07.

**Il silenzio** ce l'hai già.

> [!example]- Sulla Arch, da root (`su -`)
> ```sh
> time ncat -z -v -w 5 192.168.20.20 8080
> nmap -Pn -n --reason -p 22,80,8080 192.168.20.20
> ```
>
> `nmap` da root manda i pacchetti da sé e ne legge le risposte per intero, TTL compreso. `time` misura quanto dura il comando. `nmap --reason` scrive da che cosa ha dedotto lo stato di ogni porta; `-Pn` gli dice di non cominciare con un ping.

**La risposta.** Nel file di lavoro, in fondo alla catena `forward`, subito sopra il `counter` da solo:

```nft
		iifname { "enp0s9", "enp0s10" } counter reject with icmpx admin-prohibited
```

> [!example]- Sulla Debian
> ```sh
> sudo regole prova
> ```

> [!example]- Sulla Arch, da root (`su -`)
> ```sh
> time ncat -z -v -w 5 192.168.20.20 8080
> nmap -Pn -n --reason -p 22,80,8080 192.168.20.20
> ```

Poi la stessa riga, identica, in fondo alla catena `input`: per chi bussa al router.

> [!example]- Sulla Debian: anche `input`
> ```sh
> sudo regole prova
> ```

> [!example]- Sulla Arch e sulla Rocky: tutte le prove
> ```sh
> bash ~/prove.sh
> ```

> [!example]- Sul Mac: salva
> ```sh
> ssh -t remoto@192.168.56.30 'sudo regole tieni'; echo "codice $?"
> ```

**La bugia.** Un firewall può anche fingersi una porta chiusa. Provalo senza salvare: nel file di lavoro, solo nella catena `forward`, sopra la riga con `reject` metti questa.

```nft
		iifname "enp0s9" tcp dport 8080 counter reject with tcp reset
```

> [!example]- Sulla Debian
> ```sh
> sudo regole prova
> ```

> [!example]- Sulla Arch, da root (`su -`)
> ```sh
> time ncat -z -v -w 5 192.168.20.20 8080
> nmap -Pn -n --reason -p 22,80,8080 192.168.20.20
> ```

> [!example]- Sulla Debian: butta via la prova
> ```sh
> sudo cp /etc/nftables.conf /etc/nftables.nuovo
> sudo nft -f /etc/nftables.conf
> sudo systemctl stop ritorno.timer
> ```
>
> Rimetti tu il file buono, senza aspettare i tre minuti, e fermi il ritorno, che non serve più.

> [!check]- Verifica
> | Regola | `ncat` | Dopo quanto | `nmap`, stato e motivo | Chi ha risposto |
> |---|---|---|---|---|
> | `drop` | `TIMEOUT.` | 5 secondi, il tuo `-w` | `filtered`, `no-response` | nessuno |
> | `reject with icmpx admin-prohibited` | `No route to host.` | subito | `filtered`, `admin-prohibited from 192.168.10.1 ttl 64` | il router |
> | `reject with tcp reset` | `Connection refused.` | subito | `closed`, `reset ttl 64` | il router, con un `RST` a nome della Rocky |
>
> `No route to host` non parla di rotte: è la frase con cui il client racconta quell'ICMP. E `Connection refused`, che di solito viene dal kernel del server quando non ascolta nessuno, qui l'ha scritto un firewall. Lo tradisce il TTL: `64` è una macchina a zero salti dalla Arch, il router. La Rocky, che è un salto più in là, arriva con `63`: guarda la riga della porta 80.
>
> Con `prove.sh`, adesso, ciò che è chiuso risponde `irraggiungibile`, sia per la 8080 della Rocky sia per la 22 del router.
>
> **E `traceroute`?** Nella lezione 03 l'ultima riga era la Rocky, con `!X`. Adesso, dalla Arch, `traceroute -n 192.168.20.20` scrive due volte `192.168.10.1`, e il `!X` è sulla seconda: le sue sonde vanno a porte UDP alte, che nell'inventario non ci sono, e a rifiutarle è il router. Da root, `traceroute -n -I` manda sonde ICMP, come `ping`, e arriva fino alla Rocky.

**Come scegliere.**

- **Verso le tue reti, `reject`.** Il collega legge subito un errore, e i programmi non restano appesi.
- **Verso internet, `drop`.** Chi prova migliaia di porte aspetta a ogni porta, e il router non spende traffico per rispondergli. Per questo la riga nuova nomina solo `enp0s9` ed `enp0s10`: chi viene da altrove arriva in fondo e prende la policy.
- **`drop` non nasconde la macchina.** Se una porta sola risponde, o risponde il ping, chi scandisce sa che ci sei. Non è una difesa: è solo silenzio.

**Non bloccare «tutto l'ICMP».** È un consiglio che si trova spesso, e fa danni. Con ICMP non viaggia solo il ping: viaggiano gli errori, fra cui «il pacchetto è troppo grande, mandamelo a pezzi». Senza quello certe connessioni si aprono e poi si bloccano, e ne riparlerai nella lezione 09. Qui gli errori ICMP passano con `related`, perché sono legati a una conversazione che c'è già. La RFC 2979, sui firewall, trova scortese ma lecito fermare il ping, e vieta di fermare quell'errore.

---

## 8. Quale regola lo scarta

**Situazione.** Un collega scrive: «dalla Arch la porta 443 della Rocky non va, è il firewall?». Le regole sono una ventina, e domani saranno duecento. Invece di rileggerle, chiedi al kernel che strada ha fatto **quel** pacchetto.

> [!info] Il contesto
> **Lo scenario.** Un firewall vero lo scrivono in dieci, in dieci anni. Nessuno lo sa a memoria, e chi legge le regole cercando «quella giusta» trova quella che si aspetta.
> - **Contatore:** dice quante volte una regola è stata usata. Si legge prima e dopo una prova: quella che sale è lei.
> - ***Handle***, «maniglia»: il numero con cui nftables chiama ogni regola. Lo mostra `nft -a` e resta lo stesso finché la regola vive.
> - ***Trace***, «traccia»: segni un pacchetto quando entra, e il kernel racconta ogni catena e ogni regola da cui passa, fino al verdetto.
>
> **Perché conta.** Il contatore basta quando le regole le conosci. La traccia trova anche quelle che non sapevi di avere.

**Previsione.** Quale regola fermerà la porta 443? Da quante catene passerà il pacchetto prima di fermarsi? E un pacchetto per la porta 80, che passa: dopo l'`accept` di `forward` avrà finito?

**Con i contatori.**

> [!example]- Sulla Debian: azzera
> ```sh
> sudo nft reset rules > /dev/null
> ```

> [!example]- Sulla Arch
> ```sh
> ncat -z -v -w 3 192.168.20.20 443
> ```

> [!example]- Sulla Debian
> ```sh
> sudo nft -a list chain inet filter forward
> ```

> [!check]- Verifica
> Fra le regole che scartano, una sola è salita di un pacchetto: quella con `reject`, l'ultima prima del contatore in fondo. (Se nel frattempo una macchina ha chiesto l'ora, si muove anche la regola per internet.) In coda alla riga c'è la sua maniglia, `# handle` e un numero. È l'effetto della regola «tutto ciò che non è permesso»: nessuno ha vietato la 443, nessuno l'ha permessa.

**Con la traccia.** Serve una tabella che segni i pacchetti che ti interessano appena entrano. Restringi il più possibile: su un router vero, tracciare tutto riempie lo schermo e rallenta la macchina.

> [!example]- Sulla Debian
> ```sh
> sudo nft -f - << 'FINE'
> table inet traccia {
>   chain prerouting {
>     type filter hook prerouting priority raw - 1;
>     ip saddr 192.168.10.10 ip daddr 192.168.20.20 tcp dport { 80, 443 } tcp flags syn meta nftrace set 1
>   }
> }
> FINE
> sudo timeout 20 nft monitor trace
> ```
>
> `raw - 1` è una priorità più bassa di tutte quelle con un nome che userai: la spia passa per prima. `meta nftrace set 1` accende la traccia per quel pacchetto. `tcp flags syn` prende solo il primo di ogni connessione. La cattura dura venti secondi: intanto lancia i comandi sulla Arch.

> [!example]- Sulla Arch
> ```sh
> ncat -z -v -w 3 192.168.20.20 443
> ncat -z -v -w 3 192.168.20.20 80
> ```

> [!check]- Verifica
> Ogni pacchetto ha un numero suo, lo stesso su tutte le righe che lo riguardano. Le righe con `packet:` descrivono il pacchetto, e qui le tolgo; resta la sua strada:
>
> ```text
> trace id 87015b43 inet traccia prerouting rule ip saddr 192.168.10.10 … meta nftrace set 1 (verdict continue)
> trace id 87015b43 inet traccia prerouting policy accept
> trace id 87015b43 inet filter forward rule iifname { "enp0s9", "enp0s10" } counter … reject with icmpx admin-prohibited (verdict drop)
>
> trace id 204e4893 inet traccia prerouting rule ip saddr 192.168.10.10 … meta nftrace set 1 (verdict continue)
> trace id 204e4893 inet traccia prerouting policy accept
> trace id 204e4893 inet filter forward rule iifname "enp0s9" ip daddr 192.168.20.20 tcp dport 80 counter … accept (verdict accept)
> trace id 204e4893 ip nat postrouting policy accept
> ```
>
> Ogni riga dice famiglia, tabella e catena, poi la regola o la policy che ha deciso. Il primo pacchetto, per la 443, finisce in `inet filter forward`, sulla regola con `reject`. Il secondo lì prende `accept`, **e la traccia continua**: dopo c'è la catena del NAT, che lo lascia andare. `accept` ha chiuso una catena, non il viaggio. Il verdetto che conta è l'ultimo.

> [!example]- Sulla Debian: togli la tabella
> ```sh
> sudo nft delete table inet traccia
> sudo nft list tables
> ```

**Dove finisce ciò che scarti.** I contatori dicono quanti, non chi. Se ti serve sapere anche chi, nftables ha il verdetto che non è un verdetto `log`, che scrive una riga nel registro del kernel e passa oltre. Va messo sempre con un limite (`limit rate 5/minute`), o il primo che scandisce le porte ti riempie il disco.

---

## 9. Il firewall della Rocky

**Situazione.** Restano le righe 15 e 16: ciò che arriva alla Rocky senza passare dal router. Sulla Rocky il firewall c'è già, `firewalld`, e finora gli hai solo aggiunto un servizio. Tratta tutte le schede allo stesso modo: dalla rete di gestione si apre anche il sito, che lì non serve a nessuno.

> [!info] Il contesto
> **Lo scenario.** Un router filtra ciò che lo attraversa. Due macchine sulla stessa rete si parlano senza chiedergli niente, e una rete di gestione le unisce tutte: chi ci entra ha aggirato il filtro. Per questo anche il server ha il suo.
> - **`firewalld`** (*firewall daemon*): un servizio che scrive le regole di nftables al posto tuo, partendo da una descrizione più semplice.
> - ***Zone***, «zona»: un insieme di permessi per le schede che ci metti dentro, secondo quanto ti fidi di quella rete. Ogni scheda sta in una zona sola.
> - ***Service***, «servizio»: un nome per una o più porte. `http` è la 80 TCP.
> - ***Runtime*** e ***permanent***: la configurazione in funzione e quella su disco. Una modifica tocca la prima, oppure, con `--permanent`, la seconda. `--reload` butta la prima e la rilegge dalla seconda.
>
> **Perché conta.** Sul router le regole incrociano due reti e il NAT: conviene scriverle. Su un server la domanda è solo «quali servizi, da quale rete», e `firewalld` risponde a quella. È la stessa divisione che consiglia Red Hat.

**Previsione.** In quale zona sono le due schede della Rocky? Che cosa lascia passare, oltre a ciò che serve? E se ci scrivessi accanto le tue regole di nftables, chi vincerebbe?

> [!example]- Sulla Rocky: guarda
> ```sh
> sudo firewall-cmd --get-active-zones
> sudo firewall-cmd --zone=public --list-all
> systemctl is-enabled firewalld nftables
> sudo nft list table inet firewalld | head -2
> sudo nft list chain inet firewalld filter_INPUT
> ```

> [!check]- Verifica
> Le schede `enp0s8` ed `enp0s9` sono tutte e due in `public`, la zona di partenza. I servizi sono quattro: `cockpit`, la pagina di amministrazione di Red Hat, sulla porta 9090, che qui nessuno usa; `dhcpv6-client`; `http`; `ssh`. Solo `http` l'hai messo tu, nella lezione 06: gli altri tre c'erano dall'installazione.
>
> `firewalld` è `enabled`, `nftables` è `disabled`. L'ultimo comando mostra la catena che riceve i pacchetti: ci ritrovi `established,related`, `lo`, `invalid`, e in fondo `reject with icmpx admin-prohibited`. È lo stesso firewall che hai scritto sul router. Qui le regole le scrive `firewalld`, e le tiene per sé: `flags owner` vuol dire che la tabella è sua, e nessun altro la può cambiare.

**Uno solo dei due.** Che cosa succede se accanto metti una tabella tua? Per la quinta regola del passo 2 può solo togliere:

- il tuo `accept` non salva niente: la catena di `firewalld` viene dopo (`priority filter + 10`) e scarta lo stesso;
- il tuo `drop` vince, e `firewall-cmd --list-all` continua a dire che la porta è aperta. Chi cerca il guasto lì non lo trova.

C'è di peggio dove `flags owner` manca (è un'impostazione di `firewalld`, `NftablesTableOwner`, che qualcuno può aver spento): `flush ruleset`, la prima riga del file di `nftables.service`, cancella anche le regole di `firewalld`, che continua a dirsi `running`. Quindi su ogni macchina il firewall lo gestisce un programma solo. Sul router sei tu, con nftables; sulla Rocky è `firewalld`.

**Il ritorno automatico c'è già.** Le modifiche senza `--permanent` spariscono con `--reload`. Quindi basta un timer che lanci il `--reload`: è la stessa idea del passo 3. Prima crei la zona nuova, vuota di schede, che da sola non cambia niente.

> [!example]- Sulla Rocky: una zona per la rete di gestione, solo SSH
> ```sh
> sudo firewall-cmd --permanent --new-zone=gestione
> sudo firewall-cmd --permanent --zone=gestione --add-service=ssh
> sudo firewall-cmd --reload
> ```
>
> Una zona si può creare solo su disco: per questo qui c'è `--permanent`, e il `--reload` la mette in funzione.

> [!example]- Sulla Rocky: arma il ritorno, poi cambia ciò che è in funzione
> ```sh
> sudo systemd-run --unit=ritorno --on-active=180 --timer-property=AccuracySec=1s /usr/bin/firewall-cmd --reload
> sudo firewall-cmd --zone=gestione --change-interface=enp0s8
> sudo firewall-cmd --zone=public --remove-service=cockpit
> sudo firewall-cmd --zone=public --remove-service=dhcpv6-client
> sudo firewall-cmd --get-active-zones
> ```

> [!example]- Sul Mac: una connessione nuova, e il sito dalla parte sbagliata
> ```sh
> ssh -o ConnectTimeout=5 remoto@192.168.56.20 true; echo "codice $?"
> curl -sS -m 5 http://192.168.56.20/; echo "codice $?"
> ```

> [!example]- Sulla Arch
> ```sh
> bash ~/prove.sh
> ```

> [!check]- Verifica
> SSH dal Mac entra, codice 0. Il sito no: codice 7, `No route to host` o `Could not connect to server`, perché `firewalld` di suo rifiuta con un ICMP, come il tuo `reject`. Sulla Arch non è cambiato niente: il sito, che passa dal router, si apre.

**Tieni.** Le prove sono andate bene: ferma il ritorno e scrivi su disco ciò che è in funzione. Se `systemctl stop` risponde che `ritorno.timer` non è caricato (`not loaded`), i tre minuti sono passati e in funzione c'è di nuovo la configurazione di prima: riparti da «arma il ritorno», o salveresti quella.

> [!example]- Sulla Rocky
> ```sh
> sudo systemctl stop ritorno.timer
> sudo firewall-cmd --runtime-to-permanent
> sudo firewall-cmd --reload
> sudo firewall-cmd --get-active-zones
> sudo firewall-cmd --zone=public --list-services
> sudo firewall-cmd --zone=gestione --list-services
> nmcli -g connection.zone connection show gestione
> ```

> [!check]- Verifica
> `--runtime-to-permanent` fa ciò che dice il nome: da «in funzione» a «permanente». Il `--reload` dopo è il controllo: butta tutto ciò che non è su disco, e restano `enp0s8` in `gestione` ed `enp0s9` in `public`. I servizi sono `http ssh` in `public` e `ssh` in `gestione`.
>
> L'ultima riga stampa `gestione`: la zona di una scheda è scritta nel profilo della connessione di NetworkManager, che la comunica a `firewalld` ogni volta che la accende. Se la zona cambia da sola dopo un riavvio, si guarda lì.

**Che cosa ci guadagni.** D'ora in poi un errore nella zona `public`, quella su cui lavori, non ti toglie l'accesso: SSH da `gestione` sta in un'altra zona.

---

## 10. Il riavvio

**Situazione.** Tutto funziona, adesso. Resta da sapere se funziona domani mattina, quando qualcuno avrà riavviato le macchine.

> [!info] Il contesto
> **Lo scenario.** Una regola caricata a mano mesi fa, mai scritta in un file. Il server si riavvia per un aggiornamento, e il servizio sparisce: chi l'aveva aggiunta non lavora più lì.
> - **Persistente:** che resta dopo un riavvio. Le regole nel kernel non lo sono mai. Lo diventano se un servizio le ricarica: `nftables` da `/etc/nftables.conf`, `firewalld` dai suoi file.
> - **Prima della rete:** `nftables.service` parte prima che le schede siano accese (`Before=network-pre.target`), così non c'è un momento in cui il router è acceso e aperto. È anche il motivo di `iifname`, che confronta un nome: `iif` cerca la scheda quando il file si carica, e a quel punto può non esserci ancora.
>
> **Perché conta.** Una configurazione che non hai visto ripartire da sola non è finita.

**Previsione.** Dopo il riavvio delle tre macchine, quali righe di `prove.sh` potrebbero cambiare? E la Arch, che all'accensione chiede l'indirizzo da capo, passerà dal firewall?

> [!example]- Sul Mac
> ```sh
> make rete-spegni
> make rete-stato
> make rete-avvia
> ```
>
> `rete-spegni` chiede alle macchine di spegnersi: prima di `rete-avvia` aspetta che `rete-stato` le dia tutte `poweroff`.

> [!example]- Sulla Debian
> ```sh
> systemctl is-active nftables dnsmasq
> sudo nft list chain inet filter input
> sudo nft list chain inet filter forward
> ```

> [!example]- Sulla Arch
> ```sh
> ip -4 -br addr show enp0s9
> curl -sS -m 5 http://sito.filiale.internal/; echo "codice $?"
> bash ~/prove.sh
> ```

> [!example]- Sulla Rocky
> ```sh
> sudo firewall-cmd --get-active-zones
> bash ~/prove.sh
> ```

> [!example]- Sul Mac
> ```sh
> ssh remoto@192.168.56.30 true; echo "codice $?"
> ssh -p 2230 -o ConnectTimeout=5 remoto@127.0.0.1 true; echo "codice $?"
> curl -sS -m 5 http://192.168.56.20/; echo "codice $?"
> ```

> [!check]- Verifica
> La Arch ha di nuovo `192.168.10.10/24`, il sito stampa la sua pagina, e gli esiti sono questi:
>
> ```text
> (Arch)                                   (Rocky)
> nome, UDP              riuscita          nome, UDP              riuscita
> nome, TCP              riuscita          nome, TCP              riuscita
> ping router            riuscita          ping router            riuscita
> ping Rocky             riuscita          internet, 80           riuscita
> ping internet          riuscita          Arch, 22 SSH           irraggiungibile
> internet, 80           riuscita          router, 22 SSH         irraggiungibile
> Rocky, 80 sito         riuscita
> Rocky, 22 SSH          riuscita
> Rocky, 8080            irraggiungibile
> router, 22 SSH         irraggiungibile
> ```
>
> Dal Mac: la prima riga 0, la seconda 255, la terza 7. Confronta con l'inventario del passo 1: ogni «sì» passa, ogni «no» è chiuso. Il sito parte dopo SSH: se la sua riga è `rifiutata`, aspetta qualche secondo e ripeti.
>
> Sulla Debian il contatore in fondo a `input` può avere già qualche pacchetto. Sul banco erano quattro, tutti arrivati da `enp0s3`: annunci IPv6 che la rete NAT manda a chiunque. Nessuna regola li aspetta, e la policy li scarta.

**IPv6.** La tabella è di famiglia `inet`, quindi vale anche per IPv6: ciò che non è scritto è chiuso, e nessuna delle tue regole di `input` apre qualcosa in IPv6, a parte SSH da `gestione` e il DNS. Resta fuori anche ciò che a IPv6 serve per funzionare, cioè la scoperta dei vicini, che viaggia in ICMPv6. Oggi sul banco nessuno lo usa, e non si rompe niente: ci torni nella lezione 10.

---

## Stato finale

Le lezioni dopo partono da qui. Questa sezione basta da sola: su un banco fermo alla fine della lezione 07 porta le tre macchine allo stesso punto. Se hai fatto tutti i passi, usala per confrontare.

**Sul router.** Il file delle regole, il file di lavoro uguale a lui, lo script del ritorno.

> [!example]- Sulla Debian: `/etc/nftables.conf`, per intero
> ```sh
> sudo tee /etc/nftables.nuovo << 'FINE'
> #!/usr/sbin/nft -f
>
> flush ruleset
>
> table inet filter {
> 	# Pacchetti per il router
> 	chain input {
> 		type filter hook input priority filter; policy drop;
>
> 		# La gestione, prima di qualunque scarto: qui non si aggiunge niente sopra
> 		iifname "enp0s8" tcp dport 22 counter accept
>
> 		ct state established,related counter accept
> 		ct state invalid counter drop
> 		iifname "lo" counter accept
>
> 		# Servizi del router
> 		icmp type echo-request counter accept
> 		iifname { "enp0s9", "enp0s10" } udp dport 53 counter accept
> 		iifname { "enp0s9", "enp0s10" } tcp dport 53 counter accept
> 		iifname "enp0s9" udp dport 67 counter accept
>
> 		# Dentro si risponde di no, verso internet si tace
> 		iifname { "enp0s9", "enp0s10" } counter reject with icmpx admin-prohibited
> 		counter
> 	}
>
> 	# Pacchetti che attraversano il router
> 	chain forward {
> 		type filter hook forward priority filter; policy drop;
>
> 		ct state established,related counter accept
> 		ct state invalid counter drop
> 		iifname { "enp0s9", "enp0s10" } icmp type echo-request counter accept
> 		iifname { "enp0s9", "enp0s10" } oifname "enp0s3" counter accept
>
> 		# Dalla lan al server: il sito e SSH
> 		iifname "enp0s9" ip daddr 192.168.20.20 tcp dport 80 counter accept
> 		iifname "enp0s9" ip daddr 192.168.20.20 tcp dport 22 counter accept
>
> 		iifname { "enp0s9", "enp0s10" } counter reject with icmpx admin-prohibited
> 		counter
> 	}
>
> 	# Pacchetti del router
> 	chain output {
> 		type filter hook output priority filter; policy accept;
> 	}
> }
>
> # Il NAT della lezione 04
> table ip nat {
> 	chain postrouting {
> 		type nat hook postrouting priority srcnat; policy accept;
> 		oifname "enp0s3" masquerade
> 	}
> }
> FINE
> ```
>
> I commenti, con `#`, li legge chi verrà dopo di te. Le tue regole possono avere un altro ordine o altre parole: contano gli esiti di `prove.sh`.

> [!example]- Sulla Debian: `/usr/local/sbin/regole`
> ```sh
> sudo tee /usr/local/sbin/regole << 'FINE'
> #!/bin/sh
> # regole prova   mette in funzione /etc/nftables.nuovo; dopo 3 minuti torna /etc/nftables.conf
> # regole tieni   ferma il ritorno e salva in /etc/nftables.conf le regole in prova
> set -eu
> export LC_ALL=C
> nuovo=/etc/nftables.nuovo
> buono=/etc/nftables.conf
> prova=/run/regole.prova
> prima=/run/regole.prima
>
> # Le connessioni SSH aperte in questo momento, una per riga
> sessioni() { ss -Htn state established 'sport = :22' | awk '{ print $4 }' | sort; }
>
> case "${1:-}" in
> prova)
>   cp "$nuovo" "$prova"
>   nft -c -f "$prova"
>   nft -c -f "$buono"
>   sessioni > "$prima"
>   systemctl stop ritorno.timer 2> /dev/null || true
>   systemd-run --quiet --collect --unit=ritorno --on-active=180 \
>     --timer-property=AccuracySec=1s /usr/sbin/nft -f "$buono"
>   nft -f "$prova"
>   echo "In prova per 3 minuti. Entra da un terminale nuovo: se tutto va, sudo regole tieni"
>   ;;
> tieni)
>   if ! systemctl is-active --quiet ritorno.timer; then
>     echo "Nessuna prova in corso: sono in funzione le regole salvate" >&2
>     exit 1
>   fi
>   if [ -z "$(sessioni | comm -13 "$prima" -)" ]; then
>     echo "Da quando provi non è entrato nessuno: apri un terminale nuovo, e lancia da lì" >&2
>     exit 1
>   fi
>   systemctl stop ritorno.timer
>   cp "$prova" "$buono"
>   echo "Salvate in $buono"
>   ;;
> *)
>   echo "uso: regole prova|tieni" >&2
>   exit 2
>   ;;
> esac
> FINE
> sudo chmod 755 /usr/local/sbin/regole
> ```

> [!example]- Sulla Debian: in prova
> ```sh
> sudo regole prova
> ```

> [!example]- Sul Mac: se entri ancora, salva
> ```sh
> ssh -t remoto@192.168.56.30 'sudo regole tieni'; echo "codice $?"
> ```

**Sulla Rocky.** Due zone: `gestione` con `enp0s8` e il servizio `ssh`; `public` con `enp0s9` e i servizi `http` e `ssh`.

> [!example]- Sulla Rocky
> ```sh
> sudo firewall-cmd --permanent --new-zone=gestione
> sudo firewall-cmd --permanent --zone=gestione --add-service=ssh
> sudo firewall-cmd --permanent --zone=public --add-service=http
> sudo firewall-cmd --permanent --zone=public --remove-service=cockpit
> sudo firewall-cmd --permanent --zone=public --remove-service=dhcpv6-client
> sudo firewall-cmd --permanent --zone=gestione --change-interface=enp0s8
> sudo firewall-cmd --reload
> sudo firewall-cmd --get-active-zones
> ```
>
> Se una riga dice `ALREADY_ENABLED`, `NOT_ENABLED` o `NAME_CONFLICT`, quel pezzo c'era già: va bene così. `--change-interface` risponde che la scheda è `under control of NetworkManager`: ha scritto la zona nel profilo della connessione, ed è ciò che vuoi.

**Le prove.** Sulla Arch non cambia niente nella rete. `~/prove.sh` serve ancora, su Arch e Rocky: gli esiti giusti sono quelli del passo 10. Se il file non c'è, perché sei arrivato qui senza fare i passi, crealo con il riquadro «Sulla Arch e sulla Rocky» di «Prima di cominciare».

| Da | Verso | Passa |
|---|---|---|
| `gestione` | router, Arch, Rocky | SSH; `ping` |
| `lan` | router | `ping`, DNS, DHCP |
| `srv` | router | `ping`, DNS |
| `lan` | Rocky | `ping`, sito (80), SSH (22) |
| `srv` | `lan` | `ping` |
| `lan`, `srv` | internet | tutto |
| internet | router | `ping` |
| router | ovunque | tutto |
| chiunque | altrove | niente: `reject` dentro, silenzio da internet |

---

## Il guasto: il sito scade

**Situazione.** Lunedì mattina il sito della filiale non si apre da nessun PC. Venerdì funzionava, e il firewall è quello che hai provato tu. Un collega dei turni ha già guardato: «le tue regole le ho lette tutte, la riga che fa passare il sito c'è, e sulla Rocky il sito si apre. Sarà la rete».

> [!info] Il contesto
> **Lo scenario.** Su una macchina che amministrano in più persone, la configurazione che hai scritto tu e quella in funzione non sono per forza la stessa cosa.
> - ***Drift***, «deriva»: la distanza fra ciò che c'è scritto nella documentazione e ciò che gira davvero. Cresce una modifica urgente alla volta.
> - **Finestra di manutenzione** (*maintenance window*): le ore in cui si possono fare modifiche. Il fine settimana è una finestra, e il lunedì mattina è quando se ne vedono gli effetti.
>
> **Perché conta.** Chi cerca un guasto nella configurazione che conosce lo trova solo se è lì.

> [!example]- Sul Mac: prepara il guasto
> ```sh
> LEZIONE=08 make rete-guasto
> ```
>
> Servono accese le tre VM, con la lezione finita fino al passo 10. Il kit entra in due VM dalla rete di gestione: ti chiede la password di `remoto` per ognuna, e poi quella per `sudo`. Ci mette circa un minuto: prima di dire «guasto pronto» rifà dalla Arch le prove della lezione. Se un passo è rimasto a metà si ferma, e ti dice quale. Se lo rilanci dopo averlo riparato, il router torna prima allo «Stato finale»: le regole che hai aggiunto nelle lezioni dopo vanno rimesse. Non aprire `lab/networking/guasti/08.sh`: è la soluzione.

**Il sintomo.**

> [!example]- Sulla Arch
> ```sh
> curl -sS -m 5 http://sito.filiale.internal/; echo "codice $?"
> bash ~/prove.sh
> ```

> [!example]- Sulla Rocky
> ```sh
> curl -sS -m 5 http://192.168.20.20/; echo "codice $?"
> ```

Sulla Arch `curl` dà `Connection timed out`, codice 28, e in `prove.sh` è cambiata una riga sola: `Rocky, 80 sito` è `scaduta`. Sulla Rocky la pagina esce, codice 0.

**Compito.** Trova che cosa ferma il sito e riparalo. Alla fine deve essere tutto come nello «Stato finale»: ogni riga di `prove.sh` con il suo esito, comprese quelle chiuse, e deve restare così dopo un riavvio. Valgono «Indizi» e «Comandi e soluzioni» della Modalità problema: niente soluzione, un indizio alla volta.

**Verifica.** Prima e dopo un riavvio delle tre VM (`make rete-spegni`, poi `make rete-avvia`):

> [!example]- Sulla Arch
> ```sh
> curl -sS -m 5 http://sito.filiale.internal/; echo "codice $?"
> bash ~/prove.sh
> ```

> [!example]- Sulla Rocky
> ```sh
> bash ~/prove.sh
> ```

> [!example]- Sulla Debian
> ```sh
> systemctl is-active nftables
> systemctl is-enabled nftables
> sudo cmp /etc/nftables.nuovo /etc/nftables.conf; echo "codice $?"
> ```

La Arch stampa `Sito della filiale`, codice 0. Gli esiti dei due `prove.sh` sono quelli del passo 10, uno per uno. Poi `active`, `enabled` e `codice 0`: il file di lavoro è uguale a quello salvato, come nello «Stato finale», e la prossima `regole prova` non cambia niente. Se il sito si apre ma una porta che era chiusa adesso è `riuscita`, hai aperto più del necessario; se dopo il riavvio il sito scade di nuovo, la riparazione non è finita.

> [!question]- Indizio 1
> Le tue regole, quando dicono di no a chi sta nella `lan`, come lo dicono? Il messaggio che leggi adesso è quello?

> [!question]- Indizio 2
> Prima di chiederti quale regola, chiediti quale macchina. Fin dove arriva il `SYN`? Con `tcpdump` hai due schede su cui guardare, come nel passo 6 della lezione 07.

> [!question]- Indizio 3
> Il contatore della tua regola per il sito sale o resta fermo, quando provi? Metti insieme la risposta con ciò che hai visto con `tcpdump`. Poi rileggi la quinta regola di «Come si legge una catena», al passo 2.

> [!question]- Indizio 4
> Al passo 8 hai chiesto al kernel che strada fa un pacchetto. Fallo raccontare anche a questo, fino all'ultima riga. Quando hai una riparazione, chiediti da dove il router rilegge le regole all'avvio, e se lì è cambiato qualcosa.

**Dopo.** Una domanda alla volta, a guasto risolto.

1. Sei in reperibilità. Alle 02:40 arriva l'allarme «il sito della filiale scade», e un collega propone in chat: «`systemctl stop nftables` e almeno riparte, il firewall lo guardiamo domani». Che cosa succede in quel momento al sito, a chi naviga dalla `lan`, e alla porta 22 vista da internet? Che cosa faresti tu nei primi cinque minuti?
2. Devi aggiungere una regola su un router in un'altra città. Il collega ha già un terminale aperto e dice «carico le regole, tanto se sbaglio ho la sessione». Quale prova gli manca? Che cosa vedrebbe nella sessione aperta, e che cosa vedrebbe chi prova a entrare?
3. Dalla `lan` una porta della Rocky dà `Connection refused`. Può essere il firewall? E `No route to host`? Per ognuno: chi può averlo mandato, e quale comando ti toglie il dubbio?
4. Fra un mese si aggiunge un server di posta in `srv`, che deve ricevere dalla `lan` sulla porta 587 e mandare verso internet. Quali righe aggiungi all'inventario, quali regole scrivi, in quale catena? Quale delle due direzioni funziona già?
5. Su un server con `firewalld` un collega vuole aprire la porta 8443 e aggiunge a mano una tabella di nftables con un `accept`. La porta si apre? Un altro ci mette un `drop` per una porta che `firewalld` ha aperto: che cosa dice `firewall-cmd --list-all`, e che cosa vede il client?

---

## Tornare allo stato di partenza

- Il guasto lo togli con la riparazione che hai trovato, e resta.
- Le tabelle `spia` e `traccia` le hai tolte ai passi 2 e 8. Il ritorno è fermo, se hai chiuso ogni prova con `regole tieni`.
- **La lezione non torna al punto di partenza: si ferma allo «Stato finale»**, che è quello da cui cominciano le prossime.

> [!example]- Sulla Debian e sulla Rocky: è rimasto qualcosa?
> ```sh
> systemctl list-timers --no-pager ritorno.timer
> sudo nft list tables
> systemctl --failed
> ```
>
> La prima riga dice `0 timers listed`. Sulla Debian le tabelle sono `inet filter` e `ip nat`, sulla Rocky `inet firewalld`. L'ultima dice `0 loaded units listed`.

> [!example]- Sul Mac
> ```sh
> make rete-spegni
> make rete-stato
> ```
>
> Devono risultare tutte `poweroff`.

**Per rifare la lezione da capo** torna all'inizio con l'istantanea. Il file `prove.sh` lo riscrivi in «Prima di cominciare».

> [!example]- Sul Mac, a VM spente
> ```sh
> NOME=inizio-08 make rete-ripristina
> ```

## Da verificare al primo giro

Ho rifatto i passi due volte, dalla partenza al ritorno, con i comandi e le regole copiati dal testo, su tre VM con i sistemi veri: Debian 13.8 (nftables 1.1.3, `conntrack` 1.4.8, `dnsmasq` 2.91), Arch (`ncat` e `nmap` 7.993, `curl` 8.24.0), Rocky 9.8 (kernel 5.14, `firewalld` 1.3.4, NetworkManager 1.54.3). Le accendeva QEMU al posto di VirtualBox, con le stesse schede e gli stessi MAC. Il Mac era un Linux con un `VBoxManage` simulato, internet un server solo.

Dopo ogni passo che cambia le regole, uno script ha provato 49 flussi dell'inventario, permessi e vietati, da ogni macchina, e di nuovo dopo il riavvio delle tre VM. Lo «Stato finale» l'ho applicato anche da solo, su un banco fermo alla lezione 07: stessi esiti, prima e dopo un riavvio. La scadenza del DHCP l'ho provata con un'assegnazione di due minuti al posto di dodici ore: con la regola la Arch rinnova e tiene l'indirizzo, senza lo perde.

Con VirtualBox e macOS veri restano da vedere:

- **La finestra di una VM accesa senza finestra** («Prima di cominciare»): `make rete-avvia` accende le VM senza schermo. In VirtualBox un doppio clic su `net-debian`, o il pulsante «Mostra», deve aprire la console con la richiesta di accesso. Provalo adesso, che non ti serve.
- **I messaggi di `ssh` di macOS** quando il router tace (passo 3): `Operation timed out` al posto di `Connection timed out`. Il codice è 255.
- **La porta 2230 chiusa** (passi 4 e 10): il Mac parla con VirtualBox, che accetta la connessione e poi bussa al router. Può scadere, o chiudersi subito con `Connection closed` o `Connection reset`. Conta il codice, 255.
- **`curl` di macOS** verso `192.168.56.20` (passi 9 e 10): la frase cambia con la versione. Il codice è 7.
- **I contatori in fondo alle catene** (passi 5, 8 e 10): sul banco in `forward` c'erano solo i pacchetti delle prove, in `input` anche quelli che la rete NAT manda di sua iniziativa. Il NAT di VirtualBox può mandarne altri, o nessuno: se ne trovi, dai loro un nome con la traccia del passo 8.
- **I tempi:** le VM del banco erano lente. I tuoi `getent` e `regole prova` finiscono prima.
- **Il guasto:** `LEZIONE=08 make rete-guasto` deve finire con `guasto pronto`, e subito dopo il sintomo dev'essere quello scritto sopra.

## Fonti

- **RFC:**
  - RFC 1812, requisiti per i router IPv4: scartare in silenzio o con un ICMP codice 13, regola per regola, e contare ciò che si scarta (5.3.9); il codice 13 (5.2.7.1); la risposta al ping (4.3.3.6);
  - RFC 2979, comportamento dei firewall: gli errori ICMP da non fermare, e il ping che si può fermare (3.1.1).
- **Pagine di manuale:**
  - `nft(8)`, dal pacchetto `nftables` 1.1.3 di Debian 13: priorità e policy delle catene, «accept» e «drop» (VERDICT STATEMENTS), `reject`, `reset rules`, `monitor trace`; `nftables.service`: `ExecStop`, `ExecReload`, `Before=network-pre.target`;
  - `conntrack(8)`: `-L`, `-D`, `--orig-src`, `--orig-port-dst`;
  - `systemd-run(1)`, `systemd.timer(5)`: `--on-active`, `AccuracySec`; `iptables-apply(8)`: la stessa procedura per iptables;
  - `firewall-cmd(1)`: `--permanent`, `--reload`, le zone; `nmap(1)`: `--reason`; `ncat(1)`: `-z`, `-w`; `dhcpcd(8)`, NOTES: il filtro con cui legge dalla scheda.
- **Red Hat Enterprise Linux 9**, *Configuring firewalls and packet filters*: quando usare `firewalld` e quando nftables (1.1 e 2.2.1), le zone (1.2), la zona scritta nel profilo di NetworkManager.
- **Kernel:** `Documentation/networking/nf_conntrack-sysctl.rst`: `nf_conntrack_tcp_loose`.

## Diario

Domande numerate, risposte e correzioni dei passi. Per il guasto: sintomi, ipotesi, indizi usati e cosa me l'ha fatto capire.

## Sintesi

Da scrivere a lezione finita, con le tue parole.

---

← [[07-porte-tcp-udp|Lezione 07 — Porte, TCP e UDP]] · → Lezione 09 — MTU (in preparazione) · ↑ [[networking/00-percorso|Il percorso]] · [[mappa-networking|Networking]]
