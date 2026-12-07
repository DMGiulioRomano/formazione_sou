# Reperti della review della PR 6

Testa della PR: `53c8ced`. Livelli: lettura, sorgente VirtualBox, simulatore, namespace, QEMU. Un reperto visto solo nel simulatore vale quanto la sua fedeltà in quel punto (vedi `REVIEW.md`, «Limiti»).

## R01 — [minore] Il controllo dei conflitti di `gestione` vede solo reti con `LowerIP` nella stessa /24
- **Dove:** `lab/networking/crea-banco.sh:63`
- **Livello:** simulatore (formato di `list hostonlynets` dal sorgente: `VBoxManageList.cpp`, `listHostOnlyNetworks`)
- **Prova:** `log/D02.log`, caso b: una host-only network `larga` con maschera `255.255.248.0` e `LowerIP 192.168.57.1` (copre anche 192.168.56.0/24) → `'gestione' creata`, `rc=0`. Il caso a (altra rete con `LowerIP 192.168.56.1`) invece viene rifiutato, come previsto. Una vecchia *host-only adapter* (caso c) non viene vista, ma su macOS recente le *host-only adapter* non esistono (manuale 7.2.22, §9.7, p. 154): non è un difetto sul Mac.
- **Effetto:** con una rete host-only più larga già definita (per esempio da un altro laboratorio), due interfacce del Mac coprono 192.168.56.0/24 e il ping a `.10` può uscire da quella sbagliata.
- **Proposta:** confrontare le sottoreti (indirizzo e maschera), non solo il prefisso di `LowerIP`; oppure dirlo nel percorso e lasciare il controllo com'è.

## R02 — [minore] Una rete `GESTIONE` già esistente viene usata senza guardarne intervallo e maschera
- **Dove:** `lab/networking/crea-banco.sh:61-62`
- **Livello:** simulatore
- **Prova:** `log/D02.log`, caso d: `HostNetwork` con DHCP fino a `192.168.56.199`, `GESTIONE=HostNetwork make rete-crea` → `'HostNetwork' esiste già`, `rc=0`. Lo stesso vale per una `gestione` rimasta da un tentativo con altri valori.
- **Effetto:** gli indirizzi fissi `.10`, `.20`, `.30` cadono dentro l'intervallo del DHCP: un'altra VM sulla stessa rete può riceverne uno, e l'SSH della lezione 01 finisce sulla macchina sbagliata. Il caso a, invece, si ferma con «Un'altra rete host-only usa già…», e il percorso non dice cosa fare a quel punto.
- **Proposta:** se la rete esiste, confrontare `NetworkMask`, `LowerIP` e `UpperIP` con la configurazione e fermarsi se diversi; nel percorso, una riga su cosa fare quando c'è già una rete su 192.168.56.0/24.

## R03 — [minore] `rete-nat` cambia anche VM fuori dal banco
- **Dove:** `lab/networking/rete.sh:140-156`
- **Livello:** simulatore
- **Prova:** `log/D06.log`: `NODO=lab-rocky CAVO=off make rete-nat` → `lab-rocky: cavo NAT off`, `cableconnected1="off"`, `rc=0`.
- **Effetto:** un nome sbagliato (`lab-rocky` invece di `net-rocky`) stacca il NAT alla VM delle lezioni di scripting; il cambio resta nella configurazione, e lì `ssh -p 2222` smette di rispondere senza una ragione visibile.
- **Proposta:** accettare solo le VM di `BANCO`, come fa già `cmd_stato`.

## R04 — [minore] `make lab-clona` senza `VM` crea un clone chiamato `lab-test`
- **Dove:** `Makefile:23` (`VM ?= lab-test`), `lab/vm/lab.sh` `cmd_clona`, `lab/vm/config.sh:13`
- **Livello:** simulatore
- **Prova:** `log/D07.log`: `SORGENTE=lab-arch make lab-clona` → istantanea `base` su `lab-arch` e `Machine has been successfully cloned as "lab-test"`, `rc=0`; il secondo lancio, con un'altra sorgente, risponde `Esiste già una VM 'lab-test', salto.` con `rc=0`.
- **Effetto:** il clone prende il nome della VM predefinita di `lab/vm`: `make lab-crea` poi dice che `lab-test` esiste già, e `make lab-distruggi` distrugge il clone. Il commento di `config.sh` dice che `SORGENTE` va sempre indicata, ma vale anche per `VM`.
- **Proposta:** in `cmd_clona`, fermarsi se `VM` non è stato indicato esplicitamente (per esempio con una variabile vuota apposta, come `SORGENTE`).

## R05 — [minore] Un'istantanea fallita a metà di `rete-pronto` lascia il banco «già chiuso» a metà
- **Dove:** `lab/networking/rete.sh:175-182` e `211-225`
- **Livello:** simulatore (errore provocato con `_sim fail "snapshot take" net-arch`)
- **Prova:** `log/D10.log`, «S5»: dopo il fallimento `net-debian` ha `pronto`, `net-arch` e `net-rocky` no, ma hanno già il cavo NAT staccato. Il rilancio risponde `La preparazione è già chiusa. Per rifarla, togli l'istantanea da ogni VM`; `rete-crea` rimette le schede di `net-arch` e `net-rocky` (cavo NAT di nuovo attaccato) e lascia `net-debian`.
- **Effetto:** con il disco del Mac pieno (caso realistico con tre cloni e le istantanee) il banco resta incoerente, e il messaggio fa cancellare un'istantanea che su due VM non esiste.
- **Proposta:** dire nel messaggio su quali VM c'è e su quali manca; oppure, in `cmd_pronto`, trattare come «già chiusa» solo il caso in cui `pronto` c'è su tutte.

## R06 — [minore] Una VM in stato `saved` passa per spenta: `pronto` e le istantanee delle lezioni contengono lo stato salvato
- **Dove:** `lab/networking/rete.sh:56-66` (`tutte_spente`)
- **Livello:** sorgente VirtualBox (`SnapshotImpl.cpp`, `Machine::takeSnapshot`: `MutableOrSavedOrRunningStateDep`, e ~1813 per lo stato salvato) e simulatore
- **Prova:** `log/D12.log`: `net-arch` in `saved`, `make rete-pronto` → `Istantanea 'pronto' su: net-debian net-arch net-rocky`; dopo `rete-ripristina` `net-arch` torna `saved`, non spenta.
- **Effetto:** se una VM è stata chiusa con «Salva lo stato» (la scelta proposta da VirtualBox quando si chiude la finestra), ogni ripristino di `pronto` o di `inizio-01` la fa ripartire da quel momento, con la memoria di allora, invece che da un avvio pulito. Le lezioni dicono «A VM spente l'istantanea salva solo dischi e configurazione».
- **Proposta:** in `tutte_spente` accettare solo `poweroff` e `aborted`, e per `saved` suggerire `VBoxManage discardstate <vm>`.

## R07 — [documentazione] Il sintomo del guasto della lezione 01 dipende da uno stato che il testo non fissa
- **Dove:** `01-un-cavo.md`, «Il guasto»: «Il sintomo», indizio 1 e domanda «Dopo» 1
- **Livello:** namespace (comportamento del kernel Linux dell'ospite, lo stesso sulle VM)
- **Prova:** `log/E08.log`. Dettagli in `SPOILER-guasto-01.md`, sezione E08.
- **Effetto:** seguendo la lezione nell'ordine (passi 1-7, poi il guasto), il primo comando del sintomo può non stampare ciò a cui rimandano l'indizio 1 e la domanda «Dopo» 1; lo stampa solo in un altro stato, o rilanciandolo.
- **Proposta:** vedi SPOILER.

## R08 — [documentazione] La «Verifica» del guasto chiede `REACHABLE` «subito dopo», ma per qualche secondo la voce è `DELAY`
- **Dove:** `01-un-cavo.md`, «Il guasto», **Verifica**
- **Livello:** namespace (kernel Linux: `delay_first_probe_time` 5 s)
- **Prova:** `log/E09.log`: dopo i due ping della Verifica, sulla Rocky `ip neigh show dev enp0s9` → `192.168.10.10 lladdr 08:00:27:00:0a:03 DELAY`. La Rocky ha imparato la Arch da una richiesta ARP (voce `STALE`), poi ha risposto ai ping con quella voce: `DELAY` per 5 s, poi una prova unicast e `REACHABLE`. È lo stesso meccanismo della richiesta ARP unicast che si vede al passo 6 (`log/E07.log`, a +5 s).
- **Effetto:** chi esegue la Verifica alla lettera vede `DELAY` e pensa che qualcosa non vada.
- **Proposta:** «dopo qualche secondo… `REACHABLE`», oppure ammettere `DELAY` o `REACHABLE` e farne una domanda («Dopo»), collegandola al passo 6.

## R09 — [minore] All'avvio la Rocky aspetta un minuto la rete e finisce `degraded`, per la scheda `lan` senza indirizzo
- **Dove:** `00-percorso.md`, «Preparare le macchine», passo 3 (Rocky); stato `pronto` e inizio della lezione 01
- **Livello:** QEMU (Rocky 9.9, immagine cloud, NetworkManager 1.54.4; tempi gonfiati dall'emulazione, ma l'attesa è il limite fisso di `nm-online`)
- **Prova:** `log/F03.log`, «dopo il riavvio»: `1min 694ms NetworkManager-wait-online.service`, `systemctl is-active NetworkManager-wait-online` → `failed`; `nmcli device` → `enp0s9 … connecting (getting IP configuration)  Wired connection 1`, il profilo automatico in DHCP su `lan`, dove nessuno distribuisce indirizzi. Dopo il passo 4 della lezione 01 il profilo `lan` prende la scheda e l'attesa sparisce.
- **Effetto:** a ogni avvio da `pronto` o da `inizio-01` la Rocky impiega un minuto in più a finire l'avvio e `systemctl is-system-running` dice `degraded`; i servizi che aspettano `network-online.target` partono in ritardo. SSH no (dipende da `network.target`). Sulla Arch lo stesso rischio con `20-wired.network` e `systemd-networkd-wait-online`: voce 14 della checklist.
- **Proposta:** nella preparazione, un profilo per `enp0s9` senza IPv4 (`ipv4.method disabled`) o `ipv4.may-fail yes`; oppure dirlo nel percorso come comportamento atteso fino alla lezione 01, passo 4.

## R10 — [documentazione] Il `tcpdump` della Rocky stampa `Broadcast`, non `ff:ff:ff:ff:ff:ff`
- **Dove:** `01-un-cavo.md`, passo 6: «Il contesto» (Broadcast) e la previsione («quali avranno come destinazione `ff:ff:ff:ff:ff:ff`?»)
- **Livello:** QEMU (Rocky 9.9, `tcpdump` 4.99.0-9.el9)
- **Prova:** `log/F06.log`: `08:00:27:00:0a:03 > Broadcast, ethertype ARP (0x0806), length 60: Request who-has 192.168.10.20 tell 192.168.10.10`. Nel namespace, con il `tcpdump` 4.99.4 di Ubuntu, la stessa trama è `> ff:ff:ff:ff:ff:ff` (`log/E07.log`). La prima riga della cattura è anche `dropped privs to tcpdump`, e le trame arrivate dalla Arch sono lunghe 60 byte, non 42 (riempimento al minimo di Ethernet).
- **Effetto:** la previsione chiede un indirizzo che sulla Rocky non compare scritto così; chi cerca `ff:ff` nell'uscita non lo trova.
- **Proposta:** nel contesto, «`tcpdump` lo scrive come `ff:ff:ff:ff:ff:ff` o come `Broadcast`, secondo la versione». Facoltativo: una domanda sui 60 contro 42 byte.
