# Reperti — seconda review della PR 6

Numerazione da R01. Gravità: bloccante, importante, minore, documentazione.
Dettagli sul guasto della lezione 01: in `SPOILER-guasto-01.md`, mai qui.

Riferimenti al sorgente di VirtualBox 7.2.22: percorsi relativi a
`/var/tmp/review-pr6-v2/vbox/src/src/`, cioè l'albero `src/VBox/...` del tarball
ufficiale. Il manuale è `UserManual.pdf` della cartella 7.2.22, convertito con
`pdftotext -layout`; cito sezione e pagina del manuale, e in più la riga del
testo estratto.

---

## R01 — [documentazione] `MAC_PREFISSO` non si sovrascrive da ambiente, contro il commento che dice che tutte le variabili lo fanno

- **Dove:** `lab/networking/config.sh:7` (il commento) e `:77` (l'assegnazione)
- **Livello:** lettura
- **Prova:** `log/T101.log`, sezioni «Assegnazioni senza `:-`» e «Prova: MAC_PREFISSO passato da ambiente».

  ```
  77:MAC_PREFISSO="080027"
  osservato MAC_PREFISSO=080027
  atteso dal commento di riga 7: AABBCC
  ```

  Tutte le altre variabili del file usano la forma `${NOME:-default}` e si
  sovrascrivono: nella stessa prova `CLIENT=xx GESTIONE_RETE=10.1.2` dà
  `CLIENT=xx` e `GESTIONE_MAC_IP=10.1.2.1`.
- **Effetto:** la riga 7 promette «Ogni variabile è sovrascrivibile da ambiente,
  come in `lab/vm`». Chi ha già sul Mac una VM con MAC `08:00:27:00:0a:*` e
  vuole spostare il banco su un altro prefisso scrive
  `MAC_PREFISSO=080028 make rete-crea`: il comando riesce, i MAC restano quelli
  di prima e il conflitto resta. Il fallimento è silenzioso.
- **Proposta:** `MAC_PREFISSO="${MAC_PREFISSO:-080027}"`. In alternativa,
  correggere la riga 7 e dire che `MAC_PREFISSO` è fisso perché è il blocco
  OUI di VirtualBox. `BANCO` (riga 39) non rientra nel rilievo: è derivata da
  `ROUTER`, `CLIENT` e `SERVER`, che si sovrascrivono.

## R02 — [documentazione] Il commento attribuisce a VirtualBox il DHCP della rete di gestione; su una host-only network VirtualBox non ne accende nessuno

- **Dove:** `lab/networking/config.sh:56-62` (il blocco di commento sopra `GESTIONE`)
  e `studio/lezioni/networking/00-percorso.md:136`, che fra le cose «da
  verificare al primo giro» scrive «Che il DHCP **di VirtualBox** sulla rete
  `gestione` non consegni un gateway»
- **Livello:** sorgente
- **Prova:** il commento dice «il DHCP di VirtualBox dà gli altri, fino al più
  alto compreso». Nel sorgente 7.2.22, per un'interfaccia collegata a una
  host-only *network*:

  - `src/VBox/Main/src-client/ConsoleImplConfigCommon.cpp:3256-3287`,
    `case NetworkAttachmentType_HostOnlyNetwork`: il driver è `VMNet`, gli
    vengono passati `NetworkMask`, `LowerIP` e `UpperIP`, e la riga 3285 è
    esplicita — `networkName.setNull(); // We do not want DHCP server on our network!`
  - `src/VBox/Devices/Network/DrvVMNet.m:360-364`: quei tre valori diventano
    `vmnet_subnet_mask_key`, `vmnet_start_address_key` e
    `vmnet_end_address_key` passati a `vmnet_start_interface`, cioè al
    framework `vmnet` di macOS.

  La parte sul comportamento è invece giusta: manuale §9.9, p. 154 (riga 7168
  del testo estratto) — «host-only networks, which define a network mask and an
  IP address range, where the host network interface receives the lowest
  address in the range».
- **Effetto:** a chi studia da sistemista il commento insegna che il pool lo
  gestisce VirtualBox, quindi che si tocca con `VBoxManage dhcpserver`
  (manuale §15.17, p. 339). Su una `hostonlynet` quel comando non c'entra: il
  pool lo fa `vmnet`, e l'unico modo di cambiarlo è
  `VBoxManage hostonlynet modify --lower-ip/--upper-ip`. Chi cercasse di
  spostare il pool con `dhcpserver` perderebbe tempo senza capire perché non
  cambia nulla.
  La cosa da verificare, in sé, è giusta e va verificata: non ho potuto
  stabilire dal sorgente quali opzioni DHCP `vmnet` consegni, perché le
  compone il framework di macOS e non VirtualBox. Voce in `CHECKLIST-MAC.md`.
  Nel banco la domanda pesa poco, perché gli indirizzi di gestione sono fissi
  e fuori dal pool (`.10`, `.20`, `.30` contro un pool `.2`-`.9`); pesa sulla
  Rocky, dove prima del passo 3 NetworkManager tiene `enp0s8` in DHCP.
- **Proposta:** «il servizio DHCP del framework `vmnet` di macOS dà gli altri,
  fino al più alto compreso; l'intervallo si cambia solo con
  `hostonlynet modify`, non con `VBoxManage dhcpserver`». Nella riga 136 del
  percorso, «il DHCP della rete `gestione`» senza attribuirlo a VirtualBox.

## R03 — [documentazione] Il vincolo `192.168.56.0/21` è quello degli host-only *adapter*, non delle host-only *network* che il banco usa

- **Dove:** `lab/networking/config.sh:61-62`
- **Livello:** sorgente
- **Prova:** il commento dice che `192.168.56.0/21` è «l'unico intervallo che
  VirtualBox accetta senza `/etc/vbox/networks.conf`». Il controllo esiste, ma
  sta nell'eseguibile che configura gli adapter `vboxnetX`:
  `src/VBox/HostDrivers/adpctl/VBoxNetAdpCtl.cpp:762`
  (`#define VBOX_GLOBAL_NETWORK_CONFIG_PATH "/etc/vbox/networks.conf"`) e `:793`
  (`defaultNetwork() { return "192.168.56.1/21"; }`). Sul percorso delle
  host-only network non c'è nessun controllo del genere:
  `src/VBox/Main/src-server/HostOnlyNetworkImpl.cpp:229-236`
  (`HostOnlyNetwork::setLowerIP`) salva la stringa e basta, e all'avvio della VM
  `ConsoleImplConfigCommon.cpp:3268-3271` rilegge maschera e intervallo e li
  passa al driver senza validarli. Ricerca a vuoto di `192.168.56` e `/21` in
  tutto `src/VBox/Main`: solo i valori di default in `xml/Settings.cpp:1834-1835`
  e `include/netif.h:53`. Il manuale è coerente con questa lettura: «only allow
  IP addresses in 192.168.56.0/21 range to be assigned to **host-only
  adapters**», §9.9, p. 155 (riga 7209 del testo estratto).
- **Effetto:** il commento si contraddice a quattro righe di distanza: le righe
  57-58 spiegano giustamente che su macOS si usano le host-only network e non
  gli adapter, e le righe 61-62 applicano alle prime il vincolo delle seconde.
  La scelta del banco resta sicura, perché sta dentro il `/21`; il danno è solo
  didattico. Resta da confermare sul Mac se `vmnet` rifiuti per conto suo un
  intervallo fuori da quel `/21`: voce in `CHECKLIST-MAC.md`.
  Da notare che `00-percorso.md:241` dice la cosa giusta, e con la prudenza
  dovuta: «Il manuale limita le *host-only adapter* a `192.168.56.0/21`, salvo
  `/etc/vbox/networks.conf`, e non dice se il limite vale anche per le
  *host-only network*. La rete `gestione` resta dentro quell'intervallo, così la
  domanda non si pone». I due file della stessa PR si contraddicono: il reperto
  sta in `config.sh`, non nel percorso.
- **Proposta:** attribuire il vincolo agli host-only adapter e dire che il banco
  resta dentro il `/21` per abitudine e per non dover toccare
  `/etc/vbox/networks.conf` se si tornasse a un adapter — non perché
  `hostonlynet` lo imponga. Il modo più breve è rimandare a
  `00-percorso.md`, «Da verificare», che già lo spiega bene.

## R04 — [minore] Le regole di inoltro NAT si cancellano tutte sulla scheda 1, ma `showvminfo` non dice su quale scheda stanno: `rete-crea` muore a metà e il rilancio fallisce allo stesso punto

- **Dove:** `lab/networking/crea-banco.sh:188-193`
- **Livello:** simulatore (formato confermato sul sorgente)
- **Prova:** `log/T102.log`, sezioni F e G.

  Nel sorgente, `Forwarding(N)` non porta il numero della scheda.
  `src/VBox/Frontends/VBoxManage/VBoxManageInfo.cpp:1664` apre il ciclo
  `for (ULONG currentNIC = 0; currentNIC < maxNICs; currentNIC++)`;
  `strNatForwardings` è dichiarata **dentro** quel ciclo (riga 1687) e stampata
  alla fine del blocco di ogni scheda (righe 2023-2024); la riga 1759 la
  riempie con `appendPrintf("Forwarding(%d)=...", i, ...)`, dove `i` è
  l'indice dentro l'elenco della scheda corrente. Per confronto, `nic%u`
  (1670), `natnet%d` (1786) e `intnet%d` (1825) portano tutti l'indice della
  scheda. La cancellazione invece è per scheda:
  `VBoxManageModifyVM.cpp:2206-2265` prende la scheda dall'indice di
  `--natpf<N>` e chiama `RemoveRedirect`; `:3868` restituisce
  `RTEXITCODE_FAILURE` se la regola non c'è.

  Il simulatore riproduce la collisione come la descrive il sorgente:

  ```
  nic1="nat"
  nic2="nat"
  Forwarding(0)="web,tcp,127.0.0.1,8080,,80"
  ```

  e `crea-banco.sh` muore (sezione G del log):

  ```
  == Rete di gestione ==
    'gestione' creata: il Mac sarà 192.168.56.1
  == net-debian, clone di deb-base ==
  Machine has been successfully cloned as "net-debian"
  VBoxManage: error: A NAT rule of this name does not exist
  rc=1
  ```
- **Effetto:** basta che una VM di partenza abbia il NAT anche su una scheda
  diversa dalla 1, con una regola di inoltro. `make rete-crea` si ferma con
  `set -e` **dopo** aver creato la rete `gestione`, aver aggiunto l'istantanea
  `base-rete` alla VM di partenza e aver clonato `net-debian`: il banco resta a
  un terzo, e l'errore è quello di VirtualBox, che non nomina né la scheda né la
  regola giusta. Peggio, il rilancio non recupera: il clone eredita la stessa
  scheda 2 NAT, quindi `rete-crea` rifallisce nello stesso punto, mentre la
  riga 5 dello script promette «Si può rilanciare». Per uscirne serve un
  `VBoxManage modifyvm net-debian --natpf2 delete web` che nessun testo della PR
  suggerisce. È il caso che il commit `42d24fe` dice di voler coprire («banco di
  rete robusto per VM create a mano»).

  Scelgo **minore** e non bloccante perché il punto di partenza documentato
  (VM nate da `lab/vm/lab.sh`, con il NAT solo sulla scheda 1) non lo innesca:
  serve una VM fatta a mano. L'alternativa era bloccante, perché chi ci finisce
  non esce dal percorso con ciò che la PR scrive; ho preferito pesare la
  probabilità dello stato di partenza.
- **Proposta:** una riga —

  ```diff
  -    VBoxManage modifyvm "$vm" --natpf1 delete "$regola" < /dev/null
  +    VBoxManage modifyvm "$vm" --natpf1 delete "$regola" < /dev/null || true
  ```

  Se la regola non era sulla scheda 1 non c'era niente da cancellare, quindi
  non si perde nulla. In alternativa, più preciso: leggere `nic1` prima e
  saltare del tutto il ciclo se non è `nat`, togliendo poi le regole rimaste
  sulle altre schede NAT con `--natpf<N> delete`. Costa più codice e copre un
  caso ancora più raro.

## R05 — [minore] Se manca `lab-arch` o `lab-rocky`, il kit suggerisce di installare Debian

- **Dove:** `lab/networking/crea-banco.sh:45-54`
- **Livello:** simulatore
- **Prova:** `log/T102.log`, sezione B. Con `lab-rocky` e `deb-base` presenti e
  `lab-arch` tolta:

  ```
  Manca la VM di partenza 'lab-arch'.
  Debian si installa con: VM=deb-base make lab-crea
  rc=1
  ```

  Il suggerimento è fuori dal ciclo (riga 52) e non guarda quale VM manchi.
- **Effetto:** chi ha perso o rinominato la VM Arch legge un consiglio che parla
  di un'altra distribuzione e di un'altra VM. Su tre VM di partenza, due su tre
  ricevono il consiglio sbagliato. Chi lo segue alla lettera crea o ricrea
  `deb-base`, che c'era già, e `rete-crea` rifallisce con lo stesso messaggio.
- **Proposta:** dare il suggerimento dentro il ciclo, per la VM che manca
  davvero: `echo "  si installa con: VM=$base make lab-crea" >&2`. Se la ricetta
  vale solo per Debian, dirlo: per Arch e Rocky rimandare al punto del percorso
  che spiega da dove vengono quelle VM.

## R06 — [minore] `rete-spegni` non dice nulla delle VM che non spegne, ed esce con 0

- **Dove:** `lab/networking/rete.sh:144-153` (`cmd_spegni`)
- **Livello:** simulatore
- **Prova:** `log/T103.log`, sezione F. Banco acceso, poi `net-arch` messa in
  pausa e `net-rocky` con lo stato salvato:

  ```
  -- stati --
  net-debian   running    istantanea: —
  net-arch     paused     istantanea: —
  net-rocky    saved      istantanea: —
  -- rete-spegni --
  net-debian: spegnimento chiesto
  rc=0
  -- stati dopo --
  net-debian   running    istantanea: —
  net-arch     paused     istantanea: —
  net-rocky    saved      istantanea: —
  ```

  Il ciclo agisce solo su `running` (riga 148); per ogni altro stato non fa e
  non dice niente, e la funzione esce con 0.
- **Effetto:** `make rete-spegni` riesce, in silenzio, su un banco che resta
  acceso. Due stati arrivano facilmente: la pausa è il comportamento di
  VirtualBox quando il Mac va in stop con la finestra aperta, e lo stato salvato
  è la scelta predefinita quando si chiude la finestra di una VM. Chi legge
  `rc=0` e nessun messaggio crede che il banco sia spento: poi
  `make rete-istantanea` rifiuta, oppure si ritrova la RAM ancora occupata e
  `make rete-avvia` che rifiuta per il limite di `MAX_ACCESE`. Lo script sa già
  tradurre questi stati in un consiglio: ha `salvata()` e `avviso_salvata()`
  alle righe 58-65, e `tutte_spente()` le usa. `cmd_spegni` no.
- **Proposta:** riusare le funzioni che ci sono già. Per ogni VM non `running`:
  se `salvata`, stampare `avviso_salvata`; se `paused`, dire di riprenderla
  (`VBoxManage controlvm <vm> resume`) e rilanciare; per gli altri stati
  stampare lo stato, come fa `tutte_spente` alla riga 80. E uscire con 1 se
  almeno una VM non è stata spenta, così `make` si ferma.

  Per equità: `00-percorso.md:130` dice «`rete-spegni` chiede lo spegnimento e
  torna subito, quindi controlla con `make rete-stato`». Il percorso quindi
  avvisa di controllare, e chi lo fa vede gli stati rimasti. Il rilievo resta
  perché il silenzio con `rc=0` è del comando, non del testo, e `make` non si
  ferma.

## R07 — [minore] `rete-avvia` riprende una VM con lo stato salvato senza avvisare, e annuncia un boot che non c'è

- **Dove:** `lab/networking/rete.sh:116-139` (`cmd_avvia`), righe 120 e 138
- **Livello:** simulatore
- **Prova:** `log/T103.log`, sezione G. `net-rocky` con lo stato salvato:

  ```
  Waiting for VM "net-rocky" to power on...
  VM "net-rocky" has been successfully started.
  startvm torna prima della fine del boot: SSH risponde qualche secondo dopo.
  rc=0
  net-rocky    running    istantanea: —
  ```

  La riga 120 mette nell'elenco da accendere tutto ciò che non è `running`,
  quindi anche `saved` e `aborted-saved`, e `startvm` su uno stato salvato lo
  riprende.
- **Effetto:** chi chiude la finestra di una VM accettando il «Salva lo stato»
  (la scelta predefinita di VirtualBox) e poi lancia `make rete-avvia` riparte
  dalla RAM di quel momento, non da un avvio pulito — esattamente ciò che il
  commento alle righe 55-57 dello stesso file mette in guardia. Nelle lezioni di
  rete non è neutro: la tabella dei vicini, le rotte e lo stato delle interfacce
  sono quelli di prima, e un passo che chiede di guardare una tabella vuota la
  trova già piena. In più il messaggio della riga 138 parla di boot e di SSH che
  arriva «qualche secondo dopo»: su una ripresa il boot non c'è e SSH risponde
  subito, quindi l'unico messaggio che l'utente legge è falso.
- **Proposta:** nel ciclo della riga 119-121, distinguere: se `salvata "$stato"`,
  stampare `avviso_salvata "$v"` e non accenderla (o accenderla solo con una
  variabile esplicita tipo `RIPRENDI=1`); e stampare il messaggio della riga 138
  solo per le VM che sono partite da `poweroff` o `aborted`. Lo si può fare con
  le funzioni che il file ha già.

  Il percorso ha già insegnato il concetto, e proprio con l'elenco che lascia
  fuori questo comando: `00-percorso.md:132` — «Una VM chiusa con "Salva lo
  stato" non è spenta: ripartirebbe con la memoria di quel momento, e
  l'istantanea la conserverebbe. `rete-pronto`, `rete-istantanea` e `rete-crea`
  la rifiutano…». L'elenco è esatto, e il buco è proprio nel comando che si usa
  più spesso. Chi legge quella riga impara che il kit se ne accorge, e non si
  aspetta che `rete-avvia` riprenda in silenzio.

## R08 — [minore] `rete-nat` su una VM in pausa lascia passare l'errore di VirtualBox

- **Dove:** `lab/networking/rete.sh:173-178` (`cmd_nat`)
- **Livello:** simulatore (regola confermata sul sorgente)
- **Prova:** `log/T103.log`, sezione I:

  ```
  VBoxManage: error: The machine 'net-arch' is already locked for a session (or being unlocked)
  VBoxManage: error: Details: code VBOX_E_INVALID_OBJECT_STATE (0x80bb0007), ...
  rc pausa=1
  ```

  La riga 174 manda su `controlvm` solo lo stato `running`; tutto il resto, la
  pausa compresa, finisce su `modifyvm`, che per cambiare la configurazione
  chiede il lock in scrittura e non lo ottiene da una VM viva.

  Il criterio giusto sta nel sorgente: `NetworkAdapter::setCableConnected`
  (`src/VBox/Main/src-server/NetworkAdapterImpl.cpp:882`, con
  `AutoMutableOrSavedOrRunningStateDependency`) e la regola in
  `src/VBox/Main/src-server/MachineImpl.cpp:8034-8049`, che ammette `Aborted`,
  `Teleported`, `Saved`, `AbortedSaved`, `PoweredOff` e qualunque stato
  «online» secondo `Global::IsOnline` — e la pausa è online. La differenza non è
  lo stato ammesso, è il tipo di lock: `controlvm` prende
  `LockType_Shared` sulla sessione già aperta
  (`VBoxManageControlVM.cpp:369`), `modifyvm` ne vuole una in scrittura.
  Il simulatore si comporta allo stesso modo: `controlvm setlinkstate1` passa su
  una VM in pausa, `modifyvm --cable-connected1` passa su una con lo stato
  salvato (sezioni iniziali del log di T103, seconda parte).
- **Effetto:** piccolo ma fastidioso proprio dove il kit è altrove accurato: chi
  ha messo in pausa una VM e stacca il cavo NAT come chiede il percorso legge un
  errore in inglese su un lock, senza nessun consiglio. Il resto di `cmd_nat`
  traduce ogni altro caso in un messaggio chiaro (tre su tre nelle prove della
  sezione H).
- **Proposta:** scegliere il ramo sullo stato «online», non sul solo `running`:

  ```diff
  -  if [[ "$(stato_vm "$NODO")" == "running" ]]; then
  +  stato="$(stato_vm "$NODO")"
  +  if [[ "$stato" == "running" || "$stato" == "paused" ]]; then
  ```

  Gli altri stati online (`starting`, `stopping`, `saving`, …) sono passaggeri e
  meritano il messaggio «riprova fra un attimo» più che un comando.

## R09 — [minore] `rete-distruggi` ignora `QUALI` e cancella tutto il banco

- **Dove:** `lab/networking/rete.sh:297-309` (`cmd_distruggi`), righe 299 e 301
- **Livello:** simulatore
- **Prova:** `log/T104.log`, sezione J. Banco creato, poi
  `QUALI=net-arch make rete-distruggi` con risposta `y`:

  ```
  net-debian eliminata.
  net-arch eliminata.
  net-rocky eliminata.
  rc=0
  -- VM che restano --
  "lab-arch" ... "lab-rocky" ... "deb-base"
  ```

  `cmd_distruggi` è l'unico comando che agisce su VM senza passare da
  `scegli()`: cicla direttamente su `BANCO` (riga 301) e `QUALI` non viene né
  usato né segnalato. `QUALI` arriva davvero allo script: il `Makefile` lo
  dichiara alla riga 30 e lo esporta alla riga 50, per tutti i target.

  La parte buona, confermata nella stessa prova: le tre VM di partenza e la
  rete `gestione` restano, come promette il commento alle righe 294-295. Nel
  sorgente il motivo è che `Unregister` restituisce solo i dischi **attaccati**
  alla macchina — per un clone collegato, l'immagine differenziale, non il
  disco padre — e `DeleteConfig` cancella solo quelli
  (`src/VBox/Frontends/VBoxManage/VBoxManageMisc.cpp:232-239`;
  `src/VBox/Main/src-server/MachineImpl.cpp:11290-11303` e `:4895-4923`).
  Nella sezione K: con una risposta diversa da `y` non cancella nulla, e con
  stdin chiuso `read` fallisce e `set -e` ferma tutto prima di qualunque
  cancellazione (`rc=1`, nessuna VM toccata).
- **Effetto:** `QUALI` è il modo in cui l'utente impara a scegliere le VM: lo
  usano `avvia`, `spegni`, `istantanea` e `ripristina`, e l'help lo nomina in
  quattro righe su dieci (righe 321-326). Chi vuole rifare solo il clone Arch
  scrive per analogia `QUALI=net-arch make rete-distruggi` e perde anche gli
  altri due, con le loro istantanee e il lavoro delle lezioni già fatte. Chi
  legge la domanda di conferma in un terminale vede i tre nomi e può fermarsi;
  chi tira via premendo `y` no. Nessun dato fuori dal banco va perso.
- **Proposta:** due righe. Far passare anche `distruggi` da `scegli()` e
  cancellare `"${scelte[@]}"`, così `QUALI` funziona come negli altri comandi;
  oppure, se la scelta parziale non si vuole, rifiutare esplicitamente un
  `QUALI` non vuoto: `[[ -z "$QUALI" ]] || { echo "distruggi non accetta QUALI: cancella tutto il banco" >&2; return 1; }`.
  La seconda è più sicura e si legge in un colpo d'occhio; la prima è più utile
  e coerente con l'help. Scelgo la prima, perché il kit nasce per essere
  rilanciato su un pezzo alla volta e l'help già promette quel comportamento;
  in quel caso la domanda di conferma va fatta nominare `${scelte[*]}` invece
  di `${BANCO[*]}`.

## R10 — [minore] Lo script del guasto della lezione 01 non controlla niente prima di agire, e i suoi errori rivelano un pezzo dell'indovinello

- **Dove:** `lab/networking/guasti/01.sh:15-23`
- **Livello:** simulatore
- **Prova:** dettagli in `SPOILER-guasto-01.md`, sezione 5, voce «S-R10»; uscite
  grezze in `log/T105.log`, sezioni F e G.
- **Effetto:** lo script legge lo stato di una VM del banco senza prima
  controllare che il banco esista, e distingue solo lo stato `running`: con il
  banco non ancora creato, o con la VM in pausa, l'utente legge l'errore in
  inglese di VirtualBox invece di un messaggio del kit. Lanciare
  `make rete-guasto` prima di `make rete-crea` è un ordine facile da sbagliare,
  perché il percorso nomina i due comandi a poche righe di distanza. C'è un
  secondo effetto, peggiore per la didattica: l'errore di VirtualBox **nomina la
  VM su cui il guasto agisce**, e quindi regala allo studente una parte della
  risposta prima che la cerchi. È la stessa causa di `R08`: il ramo sullo stato
  guarda solo `running`.
- **Proposta:** in `SPOILER-guasto-01.md`, sezione 5 — un controllo di esistenza
  con il messaggio del kit (che parli del «banco», non della VM), e lo stesso
  trattamento di `paused` proposto in `R08`.

## R11 — [minore] Il nome di un'istantanea viene confrontato come espressione regolare: un punto nel nome fa dire al kit cose false

- **Dove:** tre posti con la stessa causa —
  `lab/vm/lab.sh:137` (nel nuovo `cmd_clona`),
  `lab/networking/rete.sh:28-33` (`istantanea_esiste`),
  `lab/networking/crea-banco.sh:29-34` (`istantanea_esiste`)
- **Livello:** simulatore
- **Prova:** `log/T106.log`, sezione G. In tutti e tre i casi il nome richiesto
  **non esiste**, ma il controllo dice che c'è, perché `.` nel pattern combacia
  con il `-` del nome presente.

  1. Esiste l'istantanea `pronto-1`; chiedo `NOME=pronto.1 make rete-istantanea`:

     ```
     'net-debian' ha già un'istantanea 'pronto.1'.
     rc=1
     ```

     È falso: `pronto.1` non c'è. Il comando viene rifiutato e il messaggio
     afferma una cosa che non è vera.

  2. Stesso stato, `NOME=pronto.1 make rete-ripristina`:

     ```
     VBoxManage: error: Could not find a snapshot named 'pronto.1'
     rc=1
     ```

     Il controllo di `rete.sh:230-233`, che esiste proprio per dare un messaggio
     chiaro, viene scavalcato e l'errore grezzo passa all'utente.

  3. Esiste `base-rete`; chiedo `ISTANTANEA=base.rete VM=cl4 SORGENTE=lab-arch make lab-clona`:

     ```
     VBoxManage: error: Could not find a snapshot named 'base.rete'
     rc=1
     ```

     Qui il danno è un passo in più: `cmd_clona` crede che l'istantanea ci sia e
     **salta la creazione** (righe 135-146), che era il suo compito.

  Le prove della stessa sezione mostrano che con nomi senza metacaratteri tutto
  funziona: `pronto-1` viene creato su tre VM, `lab-clona` crea `base-rete`
  sulla sorgente e poi il clone (sezione C).
- **Effetto:** basta un punto nel nome di un'istantanea, e `.`, `*`, `[`, `+`,
  `?` fanno lo stesso. Nomi come `pronto.2`, `lezione.01` o `v1.0` sono
  plausibili per chi si segna i punti di ripartenza, e il percorso non dice quali
  caratteri evitare. Tutti e tre i fallimenti cadono dalla parte sicura — niente
  si cancella e niente si sovrascrive — ma il kit smette di essere affidabile
  proprio quando dice «ha già un'istantanea X»: quella frase può essere falsa.
- **Proposta:** estrarre i nomi e confrontarli alla lettera, non come pattern.
  Attenzione a non introdurre il problema che il commento di `cmd_clona`
  (righe 131-133) già evita: `grep -q` chiude la pipe alla prima riga e con
  `pipefail` farebbe fallire `VBoxManage`. Quindi prima in una variabile, poi il
  confronto:

  ```bash
  istantanea_esiste() {
    local nomi
    nomi="$(VBoxManage snapshot "$1" list --machinereadable 2>/dev/null \
            | sed -n 's/^SnapshotName\(-[0-9]*\)*="\(.*\)"$/\2/p' || true)"
    grep -Fqx -- "$2" <<< "$nomi"
  }
  ```

  `-F` spegne le espressioni regolari, `-x` vuole la riga intera, `--` protegge
  un nome che comincia per `-`. La stessa sostituzione va nei tre punti.
  L'alternativa — documentare quali caratteri non usare nei nomi — costa meno
  codice ma lascia il messaggio falso in piedi, quindi scelgo la correzione.

## R12 — [documentazione] Due comandi del kit non compaiono in nessun testo: `rete-nat` e `rete-distruggi`; e nessun testo dice come si smonta il banco

- **Dove:** `studio/lezioni/networking/00-percorso.md` — per il cavo NAT la
  riga 48, e per lo smontaggio la sezione «Tornare allo stato di partenza»
  (righe 140-142), che parla solo del ritorno fra una lezione e l'altra
- **Livello:** lettura
- **Prova:** `log/T109.log`. Ricerca su tutto `studio/`:

  ```
  $ grep -rn 'rete-nat\|CAVO=' studio/lezioni/networking/
  (nessun risultato)
  $ grep -rn 'rete-distruggi' studio/
  (nessun risultato)
  ```

  Gli altri otto comandi ci sono tutti: `rete-crea`, `rete-stato` e
  `rete-avvia` alle righe 67-69, `rete-spegni` e `rete-pronto` alle righe
  123-125, `rete-ripristina` nella regola `.claude/rules/networking.md:21`,
  `rete-guasto` alla riga 213, `rete-istantanea` alla riga 132.
- **Effetto:** due cose diverse.

  1. La riga 48 promette un modo di lavorare — «Si riattacca solo per
     installare pacchetti, così l'unica strada verso internet passa dal
     router» — senza dare il comando. Chi, dalla lezione 02 in poi, deve
     installare un pacchetto sul client deve andarselo a cercare in
     `make help`. Nella lezione 01 non serve, perché la preparazione installa
     tutti gli strumenti al passo 3, prima di `rete-pronto`: quindi il buco si
     apre più tardi, ed è lì che farà perdere tempo.
  2. Finito il percorso, sul Mac restano tre cloni, tre istantanee `base-rete`
     su `lab-arch`, `lab-rocky` e `deb-base`, e la rete host-only `gestione`.
     `rete-distruggi` toglie solo i cloni, e nessun testo elenca il resto.
     Peggio, l'ordine conta e non è scritto da nessuna parte: finché i cloni
     collegati vivono, le loro istantanee di partenza non si possono
     cancellare, perché il disco del clone è un'immagine differenziale figlia
     di quella. Chi prova a ripulire partendo dalle istantanee si trova un
     rifiuto che non sa leggere. Questo rende concreto il rischio che il
     percorso non nomina: `make lab-distruggi VM=lab-rocky`, che il repo
     documenta già, su una VM da cui pende un clone collegato — vedi il task
     T312 di `STATO.md`.
- **Proposta:** due aggiunte brevi al percorso.

  1. Nella riga 48, o nel riquadro che la segue, il comando:
     `NODO=net-arch CAVO=on make rete-nat` per riattaccare e `CAVO=off` per
     staccare, con la nota che a VM accesa il cambio è immediato.
  2. Una sezione «Smontare il banco» in fondo, con l'ordine giusto:
     `make rete-distruggi`, poi
     `VBoxManage snapshot <vm> delete base-rete` sulle tre VM di partenza,
     poi `VBoxManage hostonlynet remove --name=gestione`. E la riga che spiega
     perché quell'ordine: finché esiste un clone collegato, l'istantanea da cui
     nasce non si tocca.

---

## R13 — [documentazione] Il passo 6 della lezione 01 promette la parola `Broadcast` nell'output di `tcpdump`, ma il comando che dà non la fa comparire mai

- **Dove:** `studio/lezioni/networking/01-un-cavo.md:260` (riquadro
  «Il contesto» del passo 6), contro il comando della riga 270
  (`sudo tcpdump -n -e -i enp0s9 arp or icmp`)
- **Livello:** network namespace
- **Prova:** il testo dice «`tcpdump` lo scrive così o con la parola
  `Broadcast`, secondo la versione: quello della Rocky usa la parola». La
  differenza non dipende dalla versione ma dall'opzione `-n`, che il comando
  della lezione usa. Stessa cattura, stesso `tcpdump` 4.99.4, due namespace
  collegati da veth con i MAC del banco
  (`banco/prova-vicini.sh`, `log/T111.log` sezione C):

  ```
  --- tcpdump -n -e ---
  08:00:27:00:0a:03 > ff:ff:ff:ff:ff:ff, ethertype ARP (0x0806), ... Request who-has 192.168.10.20
  --- tcpdump -e ---      (senza -n)
  08:00:27:00:0a:03 (oui Unknown) > Broadcast, ethertype ARP (0x0806), ... Request who-has 192.168.10.20
  --- tcpdump -nn -e ---
  08:00:27:00:0a:03 > ff:ff:ff:ff:ff:ff, ethertype ARP (0x0806), ... Request who-has 192.168.10.20
  ```

  `Broadcast` è un nome che `tcpdump` tiene in una tabella interna di MAC,
  insieme a quelli di `/etc/ethers`; il file qui non esiste, quindi il nome non
  viene da lì. Con `-n` quella tabella non viene costruita e i MAC restano
  numerici — si vede anche dall'altro verso, perché senza `-n` `tcpdump`
  aggiunge `(oui Unknown)` dopo ogni MAC, cioè prova a tradurre anche il
  prefisso del costruttore.
  Smentita tentata: con `-nn`, che spegne anche i nomi delle porte, resta
  numerico; e il nome non arriva da `/etc/ethers`, quindi non è un file che
  sulla Rocky potrebbe esserci e qui no. Margine residuo: la Rocky 9 ha
  `tcpdump` 4.99.0 e qui gira 4.99.4 — stessa serie, e il pezzo che conta è
  `-n`. Da riconfermare in F6 (T603).
- **Effetto:** chi segue il passo legge che la sua Rocky scriverà `Broadcast`,
  poi vede `ff:ff:ff:ff:ff:ff` e deve decidere se ha sbagliato qualcosa. Nel
  caso migliore perde tempo; nel caso peggiore impara una cosa falsa sullo
  strumento, cioè che la forma del MAC di destinazione dipende dalla versione
  di `tcpdump` e non da come lo si chiama. È l'unico punto dei passi 5-7 in cui
  il testo annuncia un output diverso da quello che il suo comando produce.
- **Proposta:** sostituire la frase con una che leghi la forma all'opzione, per
  esempio: «Il suo MAC di destinazione è `ff:ff:ff:ff:ff:ff`. Con `-n`
  `tcpdump` scrive i MAC così, numerici; senza `-n` traduce i nomi che conosce
  e per questo stampa `Broadcast`.» Il comando del passo non va cambiato: `-n`
  è la scelta giusta, perché senza di esso ogni MAC si porta dietro un
  `(oui Unknown)`. Se si vuole tenere l'osservazione sulla parola, può
  diventare una riga della «Verifica»: provare la stessa cattura senza `-n` e
  confrontare.

---

## R14 — [documentazione] La lezione fa fare un'istantanea con un nome fisso, ma il kit non sa cancellarne nessuna: al secondo giro il comando rifiuta

- **Dove:** `studio/lezioni/networking/01-un-cavo.md:40` (riquadro «Prima di
  cominciare»), `lab/networking/rete.sh:186-196` (`nome_libero`, usata da
  `fai_istantanea`), e il `Makefile`, che fra gli undici target `rete-*` non ha
  nessun comando per cancellare un'istantanea
- **Livello:** simulatore
- **Prova:** banco finto creato con `make rete-crea`, poi il comando della
  lezione due volte (`log/T112b.log` sezione A):

  ```
  == istantanea inizio-01, prima volta ==
  Snapshot taken. UUID: 75b0b73c-...
  Snapshot taken. UUID: 47fc2ff7-...
  Istantanea 'inizio-01' su: net-arch net-rocky
  rc=0

  == istantanea inizio-01, seconda volta ==
  'net-arch' ha già un'istantanea 'inizio-01'.
  make: *** [Makefile:160: rete-istantanea] Error 1
  rc=2
  ```

  Il rifiuto è corretto e non lascia il banco a metà: `nome_libero` controlla
  tutte le VM scelte prima di toccarne una, quindi se il nome è occupato su una
  sola non viene fatta nessuna istantanea. E `snapshot restore` non consuma
  l'istantanea: dopo `make rete-ripristina` il nome è ancora lì (provato), per
  cui al secondo giro il nome è sempre occupato. Nel kit non c'è nessun
  comando che la cancelli: `rete.sh help` elenca dieci comandi e nessuno è
  `cancella-istantanea`.
- **Effetto:** chi rifà la lezione 01 — cioè chi la ripassa, o chi la
  interrompe e riparte da capo il giorno dopo — vede fallire il secondo dei tre
  comandi del riquadro d'apertura, senza che il testo dica che è normale né
  cosa fare. Il percorso, alla riga 72, dichiara che `rete-crea` «si può
  rilanciare: ciò che c'è già non si ricrea», quindi lo studente si aspetta la
  stessa cosa dagli altri comandi del kit. Qui invece deve capire da sé che
  l'istantanea di ieri va bene, oppure cancellarla con un comando di
  VirtualBox che nessun testo del repo menziona.
  Non è un difetto del kit: rifiutare un nome occupato è la scelta giusta,
  perché VirtualBox accetterebbe due istantanee con lo stesso nome e
  `rete-ripristina`, che cerca il nome, non saprebbe più quale prendere.
- **Proposta:** una riga nel riquadro «Prima di cominciare», per esempio: «Se
  `inizio-01` c'è già da un giro precedente, salta questo comando: va bene
  quella. Per rifarla da zero, prima
  `VBoxManage snapshot net-arch delete inizio-01` e lo stesso su `net-rocky`.»
  L'alternativa è aggiungere al kit un `rete-cancella-istantanea`: risolve
  anche lo smontaggio di cui parla R12, ma allarga il kit di un comando e ne
  lascia già due non documentati. Fra le due scelgo la riga nella lezione: il
  caso è raro, il comando di VirtualBox è uno solo, e la lezione è il posto
  dove lo studente si trova quando sbatte contro il rifiuto.

---

## R15 — [documentazione] Nelle fonti della lezione 01 `ip-neighbour(8)` è citata due volte nella stessa riga

- **Dove:** `studio/lezioni/networking/01-un-cavo.md:403`
- **Livello:** lettura
- **Prova:** la riga dice «Pagine di manuale: `ip-link(8)`,
  `ip-neighbour(8)`, `ip-monitor(8)`, `ip-neighbour(8)` per i nomi degli stati
  (`nud`), `arp(7)` per i loro tempi, …». La seconda occorrenza porta la
  precisazione, la prima no.
- **Effetto:** nessuno sul lavoro; una lista di fonti che si ripete fa
  sospettare che manchi una pagina al posto della seconda occorrenza — per
  esempio `ip-route(8)`, usata al passo 4, che in effetti non è citata.
- **Proposta:** togliere la prima occorrenza e lasciare quella con la
  precisazione, oppure, se al suo posto doveva andare un'altra pagina,
  metterla. Il resto della riga è corretto: `arp(7)` documenta davvero i tempi
  (`base_reachable_time_ms`, `delay_first_probe_time`, `ucast_solicit`,
  `mcast_solicit`, `retrans_time_ms`, `gc_stale_time`),
  `ip-neighbour(8)` i nomi degli stati sotto `nud`, e
  `systemd.net-naming-scheme(7)` i pezzi `en`, `p<bus>` e `s<slot>` dei nomi
  prevedibili (verificato sulle pagine dei pacchetti, `log/T112b.log`
  sezione C).
