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

Da completare in T504 e T505.

Quello che già si deduce dalla lettura: il cambio è sotto il livello che le VM
vedono. `ip link` sul server continua a dire `UP` e `LOWER_UP`, perché il cavo
virtuale resta collegato e il dispositivo e1000 non riceve un evento di
scollegamento — il backend cambia, non il link. Quindi i due sintomi attesi
sono: le due macchine non si raggiungono più, e nessuno dei due comandi che la
lezione insegna per guardare la scheda mostra qualcosa di strano.

Casi da provare in namespace, perché cambiano ciò che lo studente vede:

- **T504** — la voce dell'altra macchina è ancora `REACHABLE` nella tabella dei
  vicini quando il guasto arriva: il primo `ping` riesce a partire (il MAC è
  noto) ma non torna risposta, e la voce passa a `STALE` e poi a `FAILED`.
- **T505** — la voce è assente o già scaduta: il `ping` non parte affatto, ARP
  non riceve risposta, e la voce resta `INCOMPLETE`.

I due casi hanno sintomi diversi e portano a indizi diversi: se la lezione
descrive solo uno dei due, lo studente che si trova nell'altro non riconosce il
proprio caso. Da verificare sul testo in T112.

## 3. Percorribilità degli indizi

Da completare in T112 (lettura dei riquadri `> [!question]- Indizio N` della
lezione) e T506.

## 4. Risposte attese alle domande «Dopo»

Da completare in T112 e T506.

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
