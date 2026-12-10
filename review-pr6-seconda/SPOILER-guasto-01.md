# SPOILER — il guasto della lezione 01

> [!warning]
> Questo file racconta il guasto, i sintomi, gli indizi e le risposte alle
> domande «Dopo». **Non aprirlo prima di aver fatto la lezione 01.**
> Negli altri file della review il guasto non compare: i reperti che lo
> riguardano rimandano qui, a una sezione.

Stato di avanzamento: scritto in T105 (lettura di `lab/networking/guasti/01.sh`).
Le sezioni 2, 3 e 4 si completano in T112 (testo della lezione) e in T504-T506
(prove in network namespace).

---

## 1. Il guasto

`lab/networking/guasti/01.sh` sposta la **scheda 3 del server** dalla rete
interna `lan` alla rete interna `srv`. Niente altro cambia: il tipo di scheda
resta `intnet`, il cavo resta collegato, i MAC e gli indirizzi dentro le VM
restano quelli di prima. Dal punto di vista delle due VM è come se qualcuno
avesse spostato il cavo del server su un altro switch, lasciando la spina
inserita.

Il commento del file lo dice in tre righe (righe 7-9) e aggiunge la riparazione:
rimettere la scheda su `lan`.

Lo script ha due rami (righe 19-23):

- server **accesa**: `VBoxManage controlvm <server> nic3 intnet srv` — cambia
  la scheda al volo;
- server **spenta**: `VBoxManage modifyvm <server> --intnet3 srv`.

Prove in `../log/T105.log`:

| Sezione | Cosa prova | Esito |
|---|---|---|
| A | stato dopo `rete-pronto`: tutte le schede 3 su `lan`, scheda 4 del router su `srv` | atteso |
| B | guasto a VM spenta | `intnet3="srv"` solo sul server |
| C | guasto applicato due volte | idempotente, nessun doppio effetto |
| D | ritorno con `rete-ripristina` | `intnet3` torna a `lan` su tutte e tre |
| E | guasto a VM accesa, poi spegnimento ACPI | il cambio di `controlvm` **resta** dopo lo spegnimento |
| F | server in pausa | errore grezzo di VirtualBox sul lock, `rc=1` |
| G | banco non creato | errore grezzo `VBOX_E_OBJECT_NOT_FOUND`, `rc=1` |

Il punto E conta per la didattica: il guasto sopravvive a un riavvio della VM,
quindi chi riavvia per «sistemare» non lo fa sparire e non viene sviato.

## 2. Il sintomo nei vari stati della tabella dei vicini

Provato in T112a (`banco/prova-vicini.sh`, seconda parte: due namespace su un
bridge Linux, poi la porta del vicino esce dal bridge — le due schede restano
`UP` e `LOWER_UP` e le trame non arrivano più). Copre in anticipo quasi tutto
T504 e T505.

Confermato per lettura e per prova: il cambio è sotto il livello che le VM
vedono. `ip link` continua a dire `UP` e `LOWER_UP` ai due capi, perché il cavo
virtuale resta collegato. Nel banco finto la portante è su da entrambe le parti
anche dopo la rottura (prova: «la portante resta su da entrambi i capi»).

**Caso 1 — la voce dell'altra macchina è ancora in tabella (`STALE`).** È il
caso normale dopo i passi 5-7, dove l'ultimo traffico fra le due macchine è di
qualche minuto prima. Cronologia misurata, con `ping -c 15` e
`ip -ts monitor neigh` dalla parte del client:

```
t+0.0   il pacchetto parte verso il MAC noto: la voce è STALE e si usa
        -> la voce passa a DELAY, nessun messaggio a schermo
t+5.0   PROBE: prima sonda ARP unicast verso il MAC noto
t+6.0   seconda sonda unicast
t+7.0   terza sonda unicast
t+8.0   FAILED
t+9.0   riprende da zero: tre richieste ARP in broadcast, una al secondo
t+12.0  FAILED di nuovo, e così via a gruppi di tre
```

Numeri del kernel che la governano (`arp(7)`, `ip-neighbour(8)`):
`delay_first_probe_time` 5 s, `ucast_solicit` 3, `mcast_solicit` 3,
`retrans_time_ms` 1000.

Quindi il `ping -c 15` del «Sintomo» mostra davvero due metà diverse: i primi
otto secondi senza nessun messaggio, poi gli errori. La frase della lezione
«i primi secondi e gli ultimi non si somigliano» è esatta.

**Caso 2 — nessuna voce in tabella.** Il client non ha un MAC da usare: tre
richieste ARP in broadcast, una al secondo, poi `FAILED` dopo circa 3 secondi.
Gli errori cominciano quasi subito. È il caso che la lezione prevede con «Se il
messaggio è comparso fin dal primo ping, prevedilo». ✅

**Il messaggio di `ping`.** Nel banco finto non compare: il kernel genera
l'errore ICMP (contatori `IcmpOutDestUnreachs` che crescono) ma, uscendo da una
veth con il capo in un bridge, l'errore non torna al socket
(`IcmpInDestUnreachs` resta 0) e `ping` non stampa nulla. Non è un difetto
della lezione: nel namespace radice di questo container, con un dispositivo
vero, lo stesso caso stampa quello che la lezione si aspetta:

```
# ping -c 6 -W 1 <indirizzo morto sulla propria rete>
From 192.0.2.2 icmp_seq=1 Destination Host Unreachable
From 192.0.2.2 icmp_seq=2 Destination Host Unreachable
From 192.0.2.2 icmp_seq=3 Destination Host Unreachable
--- statistics ---
6 packets transmitted, 0 received, +3 errors, 100% packet loss, time 5120ms
pipe 4
```

Da notare per il Mac: gli errori non sono uno per pacchetto, perché
`net.ipv4.icmp_ratelimit` ne lascia passare circa uno al secondo. Lo studente
vedrà quindi meno righe di errore che pacchetti persi, e il riepilogo di `ping`
conterrà `+N errors` e `pipe N`.

**Conseguenza per il metodo di collaudo dell'autore.** La riga 391 della lezione
dice che il guasto è stato collaudato in network namespace. Un banco in
namespace con veth e bridge non mostra la riga `Destination Host Unreachable`,
cioè proprio ciò su cui si regge la domanda «Dopo» 1. Non è un reperto — il
comportamento sulle VM è quello descritto — ma è il motivo per cui quella riga
va vista una volta sul Mac: voce in `CHECKLIST-MAC.md`.

### Nota: la risposta è semi-visibile nel percorso

`00-percorso.md`, nella tabella delle schede, dice che la scheda 3 del server
sta su `lan` «nelle lezioni 01-02, poi `srv`, 192.168.20.20», e la tabella
delle lezioni aggiunge «server su `srv` dalla 03». Chi ha letto il percorso ha
quindi già in mano il nome della rete su cui il guasto sposta la scheda: il
guasto è la topologia della lezione 03 applicata in anticipo. Non è un difetto
— `make rete-stato` mostra la verità in ogni momento, e l'indizio 4 ci manda
apposta — ma spiega perché uno studente attento può arrivarci prima degli
indizi. Se l'autore vuole che il salto costi di più, basta che il guasto usi un
nome di rete che non compare in nessuna tabella (per esempio `armadio`), senza
cambiare nient'altro.

## 3. Percorribilità degli indizi

Letti i quattro riquadri `> [!question]- Indizio N` (righe 345-357). Vanno dal
più lontano al più vicino, come chiede la Modalità problema, e nessuno scrive
un comando che risolve:

1. **Indizio 1** porta sul «chi parla»: fa guardare il mittente del messaggio e
   la tabella dei vicini dell'altra macchina. È il livello giusto per
   cominciare e non nomina niente di VirtualBox.
2. **Indizio 2** sposta l'osservazione dall'interno delle VM al cavo, e chiede
   di ascoltare ai due capi insieme: è l'esperimento che separa «non parte» da
   «non arriva». Da qui lo studente sa che le trame partono e non arrivano, che
   è il passo decisivo. Gli strumenti li ha: `tcpdump` è installato su tutte e
   tre le VM dalla preparazione (`00-percorso.md:81,94,110`).
3. **Indizio 3** nomina il livello («cosa c'è fra i due cavi») e rimanda al
   passo 3, cioè alla rete interna. Non dice ancora quale scheda né quale rete.
4. **Indizio 4** è l'ultimo e il più vicino: dice che lo switch è una rete
   interna di VirtualBox, chiede quale comando del kit mostra l'attacco di ogni
   scheda (`make rete-stato`, che stampa le reti di ogni scheda) e manda alla
   sezione 15.12.2.14 del manuale. Non scrive il comando della riparazione: la
   sezione lo contiene, ed è «dove guardare», che la Modalità problema permette.

Il riferimento al manuale è giusto: nel 7.2.22, §15.12.2.14 «Set the Type of
Networking to Use for a Virtual Machine» è esattamente
`VBoxManage controlvm <uuid|vmname> nicN <null|nat|bridged|intnet|hostonly|generic|natnetwork> [device#name]`,
a p. 313 (righe 15395-15418 del testo estratto). La sezione accanto,
§15.12.2.13, è `setlinkstateN`, che è l'altra strada che uno studente potrebbe
imboccare: averle vicine non guasta.

Nessun rilievo sugli indizi. Una sola osservazione, non un reperto: nessun
indizio porta a guardare *dove* la lezione dice che il guasto non è, cioè la
configurazione dentro le VM; il «Compito» lo esclude già a parole («Nessun file
dentro le VM va cambiato»), quindi la scala degli indizi non ha buchi.

## 4. Risposte attese alle domande «Dopo»

1. **Chi ha scritto «Destination Host Unreachable», dopo quante richieste ARP
   senza risposta, e in che stato era la voce.** L'ha scritto il kernel del
   client: è un errore ICMP che la macchina genera per sé, non una risposta
   dell'altra macchina né di un router. Dopo tre sonde ARP senza risposta
   (`ucast_solicit` = 3 se il MAC era noto, `mcast_solicit` = 3 se si partiva
   da zero). La voce era in `PROBE` durante le sonde e passa a `FAILED`
   nell'istante in cui l'errore nasce. Misurato in sezione 2.
2. **Cosa fa il client nei secondi di silenzio e in quali stati passa la
   voce.** Usa il MAC che ha in tabella e manda i pacchetti a un indirizzo che
   non risponde più: partono davvero, e per questo non c'è nessun messaggio.
   La voce passa `STALE` -> `DELAY` (cinque secondi) -> `PROBE` (tre sonde
   unicast, una al secondo) -> `FAILED`, e da lì riprende in broadcast a gruppi
   di tre. Nel caso senza voce in tabella: `INCOMPLETE` -> tre richieste in
   broadcast -> `FAILED`, con gli errori quasi subito.
3. **A cosa corrisponde in un ufficio vero, e quale osservazione dentro le VM
   ha messo sulla strada giusta.** Corrisponde a un cavo di permutazione
   rimesso nella porta sbagliata dello switch, o a una porta spostata su
   un'altra VLAN: la porta è attiva, la spia è accesa, ma il dominio di
   broadcast non è più lo stesso. L'osservazione decisiva è quella
   dell'indizio 2: le richieste ARP partono dal client e non arrivano
   all'altra macchina, con la portante su e gli indirizzi giusti ai due capi.
4. **Il `grep` e il comando di `ip` «senza sorprese».** `ip neigh | grep
   192.168.10.2` stampa una riga in più, quella di `192.168.10.200` lasciata
   dal `ping -c 1`, perché `192.168.10.2` è un pezzo di testo contenuto anche
   in `192.168.10.200`: `grep` confronta caratteri, non indirizzi. Il comando
   che fa lo stesso senza sorprese è `ip neigh show 192.168.10.20` (oppure
   `ip neigh get 192.168.10.20 dev enp0s9`), che filtra per indirizzo.
   Provato: con la voce `.200` in tabella, il `grep` dà due righe e
   `ip neigh show 192.168.10.20` una sola.
   Due dettagli per chi segue la lezione: `ping -c 1` verso un indirizzo che
   non risponde ci mette dieci secondi a tornare, e la voce `.200` resta in
   tabella come `FAILED` anche dopo settanta secondi (la raccolta periodica non
   parte sotto `gc_thresh1`, 128 voci), quindi la trappola si vede anche con
   calma.

## 5. Reperti sul guasto

### S-R10 — i dettagli del reperto R10

`R10` in `../REPERTI.md` è scritto senza nominare il guasto. Qui i dettagli.

- **Dove:** `lab/networking/guasti/01.sh:15-23`
- **Prova:** `../log/T105.log`, sezioni F e G.

  Sezione G, con il banco non ancora creato:

  ```
  VBoxManage: error: Could not find a registered machine named 'net-rocky'
  VBoxManage: error: Details: code VBOX_E_OBJECT_NOT_FOUND (0x80bb0001), ...
  rc=1
  ```

  Sezione F, con il server in pausa:

  ```
  VBoxManage: error: The machine 'net-rocky' is already locked for a session (or being unlocked)
  rc=1
  ```

- **Perché:** la riga 15 legge lo stato del server senza prima controllare che
  la VM esista, e la riga 19 manda su `controlvm` solo lo stato `running`:
  la pausa finisce sul ramo `modifyvm`, che vuole il lock in scrittura.
  È la stessa causa di `R08` (`rete.sh:173-178`), nello stesso punto logico.
  Il resto del kit invece controlla: `cmd_nat` ha il controllo di esistenza a
  `rete.sh:169-172`, `scegli()` a `rete.sh:47-52`.
- **Effetto:** chi lancia `make rete-guasto LEZIONE=01` prima di
  `make rete-crea` — ordine facile da sbagliare, perché il percorso elenca i
  due comandi vicini — legge un errore di VirtualBox che nomina una VM di cui
  non sa niente, e che per di più **rivela il nome della macchina su cui agisce
  il guasto**: un pezzo dell'indovinello regalato da un messaggio d'errore.
  Questo secondo effetto è il motivo per cui vale la pena correggerlo anche se
  l'errore è innocuo.
- **Proposta:** due righe prima della riga 15, con i messaggi del kit:

  ```bash
  if ! VBoxManage list vms | grep -q "^\"$SERVER\" "; then
    echo "Il banco non c'è ancora: prima make rete-crea, poi make rete-ripristina." >&2
    exit 1
  fi
  ```

  e sul ramo dello stato, come per `R08`, trattare `paused` come `running`,
  dicendo per gli altri stati «riprendi la VM e rilancia». Il messaggio di
  errore non deve nominare la VM del guasto: basta «il banco».

### Nota, non un reperto: i due rami non fanno la stessa cosa

Il ramo a VM accesa (riga 20) usa `controlvm <vm> nic3 intnet <rete>`, che
imposta **tipo e nome** della rete. Il ramo a VM spenta (riga 22) usa
`modifyvm <vm> --intnet3 <rete>`, che imposta **solo il nome**: se la scheda 3
non fosse già di tipo `intnet`, il guasto non si applicherebbe e lo script
stamperebbe comunque «guasto pronto».

Dallo stato di partenza documentato (`rete-pronto`, provato nella sezione A del
log) la scheda 3 è sempre `intnet`, quindi oggi la differenza non si vede. Non
la conto come reperto perché non ha effetto osservabile dal percorso previsto;
la segnalo perché un `--nic3 intnet --intnet3 <rete>` nella riga 22 costa una
parola e rende i due rami equivalenti.

### Da verificare: il server guastato finisce sulla stessa rete interna del router

Dopo il guasto, la scheda 3 del server sta su `srv`, dove `crea-banco.sh:234`
mette anche la **scheda 4 del router** (`intnet4="srv"`, sezione A del log).
Nelle lezioni 01 e 02 il router non serve, ma `make rete-avvia` senza `QUALI`
accende tutte e tre le VM del banco.

La domanda è se il router, con quell'interfaccia non ancora configurata, metta
traffico su `srv` — per esempio sollecitazioni IPv6 o MLD se il kernel alza il
link — e quindi se uno `tcpdump` sul server durante la caccia al guasto mostri
pacchetti che non c'entrano e sviino lo studente.

Dipende da come la preparazione del percorso lascia quell'interfaccia sul
router: da leggere in T108 e da provare in T504-T505.

## 6. Le tabelle del T105 (spostate qui in T114)

`log/T105.log` conteneva le righe con la rete di ogni scheda prima e dopo il
guasto: dicono in una riga cosa il guasto cambia. Stanno qui, verbatim come le
ha stampate il simulatore; nel log resta tutto il resto dell'output e un
rimando a questa sezione.

```
## A. stato di partenza (dopo rete-pronto)
net-debian  nic3="intnet" intnet3="lan"
net-arch    nic3="intnet" intnet3="lan"
net-rocky   nic3="intnet" intnet3="lan"
net-debian/4 intnet4="srv"

## B. guasto a VM spenta
Lezione 01: guasto pronto.
rc=0
net-debian  nic3="intnet" intnet3="lan"
net-arch    nic3="intnet" intnet3="lan"
net-rocky   nic3="intnet" intnet3="srv"
net-debian/4 intnet4="srv"

## C. idempotenza: guasto applicato due volte
Lezione 01: guasto pronto.
rc=0
net-debian  nic3="intnet" intnet3="lan"
net-arch    nic3="intnet" intnet3="lan"
net-rocky   nic3="intnet" intnet3="srv"
net-debian/4 intnet4="srv"

## D. ritorno con rete-ripristina
Restoring snapshot 'pronto' (2b8f2602-1b88-48bc-917d-405c88ccd325)
0%...10%...20%...30%...40%...50%...60%...70%...80%...90%...100%
Restoring snapshot 'pronto' (880ca317-3ef9-486f-8ce7-127150007711)
0%...10%...20%...30%...40%...50%...60%...70%...80%...90%...100%
Restoring snapshot 'pronto' (a6bf4177-333d-4b31-a9b2-4f4ba0bdf6f9)
0%...10%...20%...30%...40%...50%...60%...70%...80%...90%...100%
Ripristinata 'pronto' su: net-debian net-arch net-rocky
rc=0
net-debian  nic3="intnet" intnet3="lan"
net-arch    nic3="intnet" intnet3="lan"
net-rocky   nic3="intnet" intnet3="lan"
net-debian/4 intnet4="srv"

## E. guasto a VM accesa, e persistenza dopo lo spegnimento
Lezione 01: guasto pronto.
rc=0
net-debian  nic3="intnet" intnet3="lan"
net-arch    nic3="intnet" intnet3="lan"
net-rocky   nic3="intnet" intnet3="srv"
net-debian/4 intnet4="srv"
-- stato di net-rocky --
net-rocky    poweroff   istantanea: pronto
-- dopo lo spegnimento --
net-debian  nic3="intnet" intnet3="lan"
net-arch    nic3="intnet" intnet3="lan"
net-rocky   nic3="intnet" intnet3="srv"
net-debian/4 intnet4="srv"

## F. guasto con il server in pausa
VBoxManage: error: The machine 'net-rocky' is already locked for a session (or being unlocked)
VBoxManage: error: Details: code VBOX_E_INVALID_OBJECT_STATE (0x80bb0007), component MachineWrap, interface IMachine, callee nsISupports
rc=1

## G. guasto senza che il banco esista
VBoxManage: error: Could not find a registered machine named 'net-rocky'
VBoxManage: error: Details: code VBOX_E_OBJECT_NOT_FOUND (0x80bb0001), component VirtualBoxWrap, interface IVirtualBox, callee nsISupports
rc=1
```

## 7. Sintassi delle chiamate di `guasti/01.sh` (T204)

- `guasti/01.sh:20`, `VBoxManage controlvm <server> nic3 intnet <rete>`:
  `VBoxManageControlVM.cpp:1129` (ramo `nic`), `:1179` (tipo `intnet`), che
  imposta `InternalNetwork` e poi `AttachmentType` Internal. Sintassi
  corretta; serve una VM accesa (`:379`).
- `guasti/01.sh:22`, `VBoxManage modifyvm <server> --intnet3 <rete>`:
  `VBoxManageModifyVM.cpp:373`. `setInternalNetwork` ammette anche lo stato
  salvato (`NetworkAdapterImpl.cpp:688`), quindi il ramo a VM spenta o salvata
  funziona; a VM in pausa la scrittura fallisce (stesso meccanismo di R08,
  caso F della sez. 6).

## 8. `make rete-guasto` sul simulatore, in forma ripetibile (T308)

`banco/prova-rete-guasto.sh` conta le righe cambiate senza nominarle (14/14).
Il confronto completo, in `/var/tmp/review-pr6-v2/t308/`, mostra che l'unica
riga cambiata in tutto il banco è quella attesa (sez. 1):

```
84c84
< net-rocky intnet3="lan"
---
> net-rocky intnet3="srv"
```

Uguale applicando il guasto a VM spente e a VM accese (dopo lo spegnimento);
`rete-ripristina` con `inizio-01` riporta il banco identico a prima.

## 9. Il sintomo con la strada vera del kit (T504, T505)

Prova: `banco/prova-sintomo-01.sh`, 14/14. Banco creato dal kit nel
simulatore in namespace (`VBOXSIM_NETNS=1`), indirizzi del passo 4 salvati
nelle VM, istantanea `inizio-01`, poi `LEZIONE=01 make rete-guasto` e il
`ping -c 15 192.168.10.20` del «Sintomo» dalla Arch, con
`ip -ts monitor neigh dev enp0s9` sulla Arch. Nel simulatore il guasto sposta
la scheda 3 della Rocky dal bridge `i-lan` al bridge `i-srv`: le due veth
restano `UP` e `LOWER_UP`.

**Caso A — voce della Rocky in `STALE`** (guasto a VM accese, dopo 65 s
senza traffico). Tempi dal via del ping:

```
+5.0 s  192.168.10.20 lladdr 08:00:27:00:14:03 PROBE
+8.1 s  192.168.10.20 FAILED
+11.3 s 192.168.10.20 FAILED     (e così via ogni ~3 s)
```

`ip monitor` non notifica il passaggio a `DELAY`: la voce ci passa al primo
pacchetto (sez. 2), ma il primo evento visibile è `PROBE` a 5 s. Il ping:

```
From 192.168.10.10 icmp_seq=9 Destination Host Unreachable
...
From 192.168.10.10 icmp_seq=15 Destination Host Unreachable
15 packets transmitted, 0 received, +7 errors, 100% packet loss, time 14343ms
pipe 4
```

Otto ping muti, poi un errore per ciascuno dei sette rimasti. Lo scrive la
Arch stessa (`From 192.168.10.10`), dopo le tre sonde unicast andate a
vuoto: risposte attese alle domande «Dopo» 1 e 2 confermate (sez. 4).

**Caso B — tabella vuota** (ripristino di `inizio-01`, guasto a VM spente,
riaccensione). Nessun `PROBE`; primo `FAILED` a +3.1 s, poi ogni ~3 s.
`From 192.168.10.10 icmp_seq=1 Destination Host Unreachable` fin dal primo
ping, `+15 errors`. È il caso «Se il messaggio è comparso fin dal primo ping».

**Ritorno.** `rete-spegni`, `QUALI="net-arch net-rocky" NOME=inizio-01 make
rete-ripristina`, `rete-avvia`: la Arch raggiunge di nuovo la Rocky.

**Correzione della sezione 2.** Lì avevo scritto che in un banco a veth e
bridge la riga `Destination Host Unreachable` non compare. Valeva per il
banco di T112a (la porta del vicino tolta dal bridge). Con il guasto vero,
cioè la scheda spostata su un altro bridge, compare: un errore per ping, da
`192.168.10.10`. Il limite non è del livello 4 in generale. La voce della
checklist su quella riga resta utile per il Mac, ma non è più motivata da un
limite del collaudo: va riformulata in T804.

## 10. Il router acceso durante la caccia (T507)

Risponde al «Da verificare» della sezione 5: dopo il guasto il server sta
su `srv`, dove c'è anche la scheda 4 del router. Se lo studente accende tutto
il banco (`make rete-avvia` senza `QUALI`), il `tcpdump` sulla Rocky mostra
traffico del router che svia?

Prova: `banco/prova-router-acceso.sh`, 8/8, banco del kit in namespace,
tutte le schede delle VM accese su (caso peggiore). Due situazioni: il router
acceso prima del guasto; il router acceso dopo il guasto, mentre la Rocky
ascolta. In entrambe, durante il `ping -c 15` della Arch, la Rocky non
cattura nessuna trama, né con il filtro del passo 6 né senza filtro. Il
router non ha indirizzi IPv4 su `enp0s10` (la preparazione non glieli dà),
quindi non manda ARP né IPv4.

Limite: il kernel del container non ha IPv6 (`/proc/sys/net/ipv6` manca),
quindi le trame IPv6 di avvio di un'interfaccia (DAD, sollecitazioni di
router, MLD) qui non esistono. Il filtro della lezione le esclude comunque:
`tcpdump -d 'arp or icmp'` accetta solo ethertype 0x806 e 0x800 con
protocollo 1, non 0x86dd. Senza filtro, sul Mac, il server potrebbe vedere le
trame IPv6 di avvio del router se il router si accende durante la caccia e
porta su `enp0s10` (con ifupdown una scheda non configurata resta giù). La
lezione accende solo client e server: rischio basso, nessun reperto.

(La sezione 10 della prima stesura, con la riparazione, non è nel repo: vedi
STATO, «Azioni rifiutate», T506.)

## 11. Spostato da `log/T112a.log` (T807)

Il controllo spoiler finale ha trovato in quel log tre passaggi che dicevano
troppo. Eccoli, com'erano.

**Sezione B, il banco e le verifiche.** (Le righe elencate sono undici, non
dodici come diceva il testo.)

Le prove stanno in `banco/prova-vicini.sh`, seconda parte: due namespace
collegati da un bridge Linux che fa da switch, con i nomi di scheda e i MAC del
banco; poi la porta di una delle due esce dal bridge, così le due schede
restano `UP` e `LOWER_UP` ma le trame non arrivano più. Dodici verifiche, tutte
passate:

```
ok      la portante resta su da entrambi i capi
ok      da STALE il kernel passa a PROBE e poi a FAILED
ok      le sonde unicast prima del primo FAILED sono tre
ok      la prima sonda parte dopo delay_first_probe_time, non subito
ok      dopo il primo FAILED il kernel riprova in broadcast, a gruppi di tre
ok      la voce resta in tabella, irrisolta
ok      ip neigh | grep 192.168.10.2 prende anche 192.168.10.200
ok      ip neigh show 192.168.10.20 prende solo quella voce
ok      rimesse sullo stesso switch, le due macchine si vedono di nuovo
ok      subito dopo il ping la voce è in DELAY o REACHABLE
ok      e qualche secondo dopo il vicino è REACHABLE dall'altro capo
```

**Sezione C, punto 2, la frase tolta.** «un banco così non mostra proprio la
riga su cui si regge una delle domande "Dopo"». Anche `log/T112b.log`, punto 5,
diceva «il dettaglio su cui si regge una delle domande "Dopo"»: tolto.

**Sezione D, le due voci sugli indizi.**

- `make rete-stato` stampa, per ogni VM, una riga per scheda con tipo, rete,
  stato del cavo e MAC (`rete.sh:99-105`): l'informazione che l'ultimo indizio
  chiede di cercare c'è davvero nel kit.
- Il riferimento al manuale dell'ultimo indizio è corretto: §15.12.2.14 del
  7.2.22, a p. 313. Dettagli in `SPOILER-guasto-01.md`, sezione 3.
