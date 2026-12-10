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

Riapre in parte **R06 della prima review** («una VM in stato `saved` passa per
spenta»): `7e01a60` ha messo il guardiano in `tutte_spente` e lo spiega nel
percorso alla riga 132, ma `cmd_avvia` non lo chiama, quindi lo stato salvato
entra ancora in una lezione senza che nessuno lo dica.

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

Non riapre nessun reperto della prima review: nasce dalla correzione di
**R03** («`rete-nat` cambia anche VM fuori dal banco»), che in `7e01a60` ha
aggiunto i guardiani su `NODO` e `CAVO`. Quei guardiani coprono il nome e il
valore, non lo stato della VM.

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

  **Aggiunta di T201: lo stesso vale per i nomi delle VM, in quattro punti.**
  `vm_esiste` (`crea-banco.sh:17-21` e `rete.sh:12-16`) fa
  `grep -q "^\"$1\" "`, e `lab/vm/lab.sh:82,130` e `crea-lab.sh:16`
  confrontano allo stesso modo. Il sorgente di VirtualBox 7.2.22 stampa una
  riga per VM come `"<nome>" {<uuid>}`
  (`src/VBox/Frontends/VBoxManage/VBoxManageInfo.cpp:1198`), quindi
  l'àncora e lo spazio fanno il loro lavoro; è il nome a restare
  un'espressione regolare. `NODO=net.arch make rete-nat` passa il controllo di
  esistenza e poi muore sull'errore grezzo di VirtualBox
  («Could not find a registered machine named 'net.arch'») invece del
  messaggio del kit. Conseguenza più piccola che per le istantanee — qui il
  kit non afferma niente di falso, si limita a non intercettare l'errore — ma
  la correzione è la stessa riga di `grep -Fqx`, sui nomi estratti con
  `cut -d'"' -f2`.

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

## R13 — [ritirato] «Il passo 6 promette la parola `Broadcast`, ma il comando che dà non la fa comparire mai»

**Ritirato in T113, prima della pubblicazione: l'affermazione è falsa.** La
lascio qui, con la smentita, perché il dato che l'aveva fatta nascere resta
utile.

- **Dove:** `studio/lezioni/networking/01-un-cavo.md:260`
- **Cosa avevo scritto:** che la frase «`tcpdump` lo scrive così o con la
  parola `Broadcast`, secondo la versione: quello della Rocky usa la parola»
  attribuisce alla versione una differenza che invece dipende dall'opzione
  `-n`, e che quindi con il comando della lezione la parola non compare mai.
- **La prova che avevo:** in network namespace, con `tcpdump` 4.99.4 di Ubuntu,
  `-n -e` stampa `> ff:ff:ff:ff:ff:ff` e `-e` da solo stampa
  `(oui Unknown) > Broadcast` (`log/T111.log` sezione C). Il dato è giusto: su
  quella build `-n` spegne davvero la tabella dei nomi, `Broadcast` compreso.
- **La smentita:** su una Rocky 9.9 vera, in emulazione, con
  `tcpdump 4.99.0-9.el9` e **lo stesso comando della lezione**, la riga è
  `08:00:27:00:0a:03 > Broadcast, ethertype ARP (0x0806), length 60`: MAC di
  provenienza numerico (è `-n` che toglie l'`(oui …)`) e destinazione come
  parola. È il reperto R10 della prima review, con la prova in
  `review-pr6/log/F06.log` riga 46, ed è proprio quella prova ad aver fatto
  aggiungere la frase in `7e01a60`. Quindi la frase della lezione descrive ciò
  che l'utente vedrà sulla sua Rocky, e la differenza fra le due build è reale.
- **Cosa resta, e non è un reperto:** la frase è vera per la Rocky 9 di oggi,
  non per sempre: la stessa serie 4.99 si comporta nei due modi secondo la
  build, quindi un aggiornamento di `tcpdump` sulla Rocky può far comparire
  `ff:ff:ff:ff:ff:ff`. La lezione se ne protegge già con «secondo la versione».
  Voce in `CHECKLIST-MAC.md` per guardarlo una volta, e prova da rifare in F6
  (T603), come chiede il mandato di questa review: non fidarsi delle
  conclusioni della prima, rifare le prove. Qui la prova rifatta ha smentito me,
  non lei.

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

  Aggiunta di T203: il sorgente conferma il motivo del rifiuto. `snapshot
  restore` cerca per nome con `i_findChildOrSelf`
  (`Main/src-server/MachineImpl.cpp:9350` e seguenti), che restituisce la
  prima corrispondenza nell'albero: con due omonime si ripristinerebbe la più
  vecchia (`log/T203.log` sez. C).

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

---

## R16 — [minore] `rete-crea` con un clone salvato chiude con «spegnili e rilancia», ma il clone non è acceso e `rete-spegni` non lo tocca

- **Dove:** `lab/networking/crea-banco.sh:257` (riga finale), con
  `crea-banco.sh:150-152` (`spento`, ramo dello stato salvato) e
  `lab/networking/rete.sh` `cmd_spegni`, che agisce solo sulle VM `running`
- **Livello:** simulatore
- **Prova:** `banco/prova-rete-crea.sh`, caso S4 (`log/T303.log` sez. S4): banco
  creato, `net-arch` messa nello stato salvato, poi `make rete-crea`:

  ```
  == net-arch, clone di lab-arch ==
    esiste già
    'net-arch' ha lo stato salvato: la salto. Buttalo via e rilancia:
      VBoxManage discardstate net-arch
  ...
  Alcuni cloni erano accesi e non sono stati toccati: spegnili e rilancia.
  make: *** [Makefile:142: rete-crea] Error 1
  ```

  Seguendo l'ultima riga: `make rete-spegni` non stampa niente ed esce con 0
  (è R06), e il nuovo `make rete-crea` si ferma allo stesso punto.
- **Effetto:** due indicazioni in contraddizione nella stessa uscita. Quella
  giusta (`discardstate`) è più in alto, in mezzo all'elenco dei cloni;
  l'ultima, quella che si legge per prima, chiama «acceso» un clone che non lo
  è e manda verso un comando che non fa nulla. Lo stesso vale per lo stato
  `aborted-saved` e, con «Spegnila», per gli altri stati diversi da `running`
  (una VM in pausa: T313). Non si perde niente, ma si gira a vuoto.
- **Proposta:** riga finale neutra, che rimandi alle righe dei singoli cloni:
  `echo "Alcuni cloni non sono stati toccati: fai quello che è scritto sopra per ciascuno e rilancia." >&2`.
  L'alternativa è contare a parte accesi e salvati e dare due messaggi: più
  preciso, ma ripete ciò che `spento` ha già detto. Scelgo la riga neutra.

---

## R17 — [minore] `rete-istantanea` fallita a metà: il rilancio rifiuta il nome senza dire come rimediare, mentre `rete-pronto` per lo stesso caso stampa i comandi

- **Dove:** `lab/networking/rete.sh:186-206` (`nome_libero` e
  `fai_istantanea`), da confrontare con `cmd_pronto` (`rete.sh:247-267`)
- **Livello:** simulatore (fallimento iniettato), regola dei comandi
  verificata sul sorgente in T203
- **Prova:** `banco/prova-rete-istantanea.sh`, caso B (`log/T307.log`
  sez. B). Banco pronto, fallimento iniettato sul `take` del server, poi il
  comando della lezione con un altro nome:

  ```
  $ QUALI="net-arch net-rocky" NOME=prova-b make rete-istantanea
  Snapshot taken. UUID: 4a56b4a6-...
  VBoxManage: error: simulated failure of 'snapshot take' on 'net-rocky'
  make: *** [Makefile:160: rete-istantanea] Error 1

  $ QUALI="net-arch net-rocky" NOME=prova-b make rete-istantanea
  'net-arch' ha già un'istantanea 'prova-b'.
  make: *** [Makefile:160: rete-istantanea] Error 1

  $ QUALI="net-arch net-rocky" NOME=prova-b make rete-ripristina
  'net-rocky' non ha un'istantanea 'prova-b'.
  ```

  Con `VBoxManage snapshot net-arch delete prova-b` il rilancio passa.
  `set -e` ferma `fai_istantanea` al primo `take` fallito, e nessuno dei due
  comandi riconosce il caso. `rete-pronto`, con lo stesso meccanismo, lo
  riconosce e stampa il rimedio (provato in T306, caso D: «La preparazione si
  è fermata a metà ... Togli l'istantanea dove c'è», con i comandi `delete`).
- **Effetto:** raro: `snapshot take` su una VM spenta fallisce per disco pieno
  o per uno stato transitorio (`SnapshotImpl.cpp:1636-1645`). Quando succede
  con `inizio-01`, chi segue la lezione resta con un nome che non può né rifare
  né ripristinare, e nessun testo del repo dice come si cancella
  un'istantanea (R14). È lo stesso vuoto di R14 visto da un'altra parte: il kit
  sa creare le istantanee ma non dice mai come toglierle, salvo in
  `rete-pronto`.
- **Proposta:** far stampare a `nome_libero` i comandi `delete` per ogni VM
  scelta che ha già il nome, come fa `cmd_pronto`:

  ```bash
  nome_libero() {
    local v con=()
    for v in "${scelte[@]}"; do
      istantanea_esiste "$v" "$1" && con+=("$v")
    done
    (( ${#con[@]} == 0 )) && return 0
    echo "Un'istantanea '$1' c'è già su: ${con[*]}." >&2
    echo "Se è di un tentativo fallito, toglila e rilancia:" >&2
    for v in "${con[@]}"; do
      echo "  VBoxManage snapshot $v delete $1" >&2
    done
    return 1
  }
  ```

  L'alternativa è disfare da sé, in `fai_istantanea`, le istantanee già
  fatte quando un `take` fallisce: tutto automatico, ma cancella senza
  chiedere e allunga il codice più critico del kit. Scelgo il messaggio: copre
  anche il caso di R14 (nome rimasto da un giro precedente) con la stessa riga.

---

## R18 — [minore] Con il banco in piedi, `make lab-distruggi` su `lab-arch` o `lab-rocky` si ferma a metà: la VM sparisce dall'elenco, i suoi file restano, e `rete-crea` non riparte più

- **Dove:** l'interazione fra i cloni collegati che la PR introduce
  (`lab/vm/lab.sh:151-152`, `crea-banco.sh` `clona_se_manca`) e
  `lab/vm/distruggi-lab.sh` (fuori dal diff, chiamato da `make lab-distruggi`);
  nei testi, `studio/lezioni/networking/00-percorso.md` «Preparare le
  macchine», che non dice che le VM di partenza reggono il banco
- **Livello:** sorgente (meccanismo) e simulatore (effetto sul kit)
- **Prova:** il meccanismo in `log/T302.log` sez. A: `unregistervm --delete`
  deregistra la VM (`MachineImpl.cpp:4810`) e poi cancella i dischi dal più
  giovane al più vecchio; si ferma sul primo che ha figli
  (`MediumImpl.cpp:7867-7870`, «Cannot close medium '%s' because it has %d
  child media») e lascia lì tutti i file che restano, compresa la cartella
  della VM. Il disco base resta anche nel registro del clone
  (`MachineImpl.cpp:10532-10579`), quindi il clone continua a funzionare.
  L'effetto sul kit in `banco/prova-lab-distruggi.sh` (`log/T312.log`), con il
  banco creato da `make rete-crea`:

  ```
  $ printf 'y\n' | VM=lab-rocky make lab-distruggi
  0%...
  VBoxManage: error: Cannot close medium '.../lab-rocky-base.vdi' because it has 1 child media
  VBoxManage: error: Details: code VBOX_E_OBJECT_IN_USE (0x80bb000c), component MediumWrap, interface IMedium
  VBoxManage: error: Machine delete failed (messaggio approssimato: ordine e forma da verificare sul Mac)
  make: *** [Makefile:86: lab-distruggi] Error 1

  $ make rete-crea
  Manca la VM di partenza 'lab-rocky'.
  Debian si installa con: VM=deb-base make lab-crea
  ```

  `lab-rocky` non è più in `list vms`, il suo disco base è ancora sul disco,
  `net-rocky` si accende. Il secondo `lab-distruggi` dice «VM 'lab-rocky' non
  registrata, salto.». Nell'ordine inverso — prima `make rete-distruggi`, poi
  `lab-distruggi` — tutto va a buon fine.
- **Effetto:** prima della PR `lab-distruggi VM=lab-rocky` funzionava; dopo
  `rete-crea` le VM di partenza hanno figli e il comando le lascia a metà:
  non registrate, ma con cartella e disco base al loro posto, e senza più il
  disco dello stato corrente. `rete-crea` da quel momento si ferma (e consiglia
  di installare Debian, R05), ricrearle con lo stesso nome si scontra con la
  cartella rimasta, e il disco base resta orfano anche dopo
  `rete-distruggi`, perché nessuna VM lo restituisce più. Il caso tipico è chi
  vuole reinstallare la Rocky dopo il percorso di scripting, con il banco
  ancora lì. Non si perdono i cloni, ma si perde tempo a capire cosa è
  successo, e i messaggi sono quelli di VirtualBox.
- **Proposta:** due righe in `00-percorso.md`, alla fine del passo 2 di
  «Preparare le macchine»: «I cloni sono collegati: dipendono dall'istantanea
  `base-rete` delle VM di partenza. Finché il banco esiste non distruggere
  `lab-arch`, `lab-rocky` e `deb-base`, e non toglierne `base-rete`: prima
  `make rete-distruggi`.» L'alternativa è un controllo in
  `distruggi-lab.sh` che rifiuti una VM con cloni collegati: più sicuro, ma
  il file è fuori dalla PR e il controllo (trovare i cloni di una VM) non è
  banale con `VBoxManage`. Scelgo la riga nel percorso; il controllo può
  venire quando si toccherà `distruggi-lab.sh`.

---

## R19 — [minore] Una VM del banco in pausa blocca `rete-avvia` (contata due volte nel limite, poi `startvm` fallisce e ferma il ciclo) e `rete-spegni` la ignora

- **Dove:** `lab/networking/rete.sh:116-139` (`cmd_avvia`) e `:144-153`
  (`cmd_spegni`): entrambi distinguono solo `running`
- **Livello:** simulatore; messaggio d'errore e regola confermati sul
  sorgente (`MachineImpl.cpp:7300-7306`, `i_launchVMProcess`: una VM con una
  sessione aperta, come una VM in pausa, rifiuta l'avvio; `list runningvms`
  elenca le VM in pausa, T201)
- **Prova:** `banco/prova-pausa.sh` (`log/T313.log`), banco creato, router
  acceso e messo in pausa, client e server spenti:

  ```
  $ make rete-avvia
  Con queste sarebbero 4 VM accese, il limite è 3.
  Accese ora:
    net-debian

  $ MAX_ACCESE=4 make rete-avvia
  VBoxManage: error: The machine 'net-debian' is already locked by a session (or being locked or unlocked)
  make: *** [Makefile:148: rete-avvia] Error 1
  ```

  Nel primo caso le VM sarebbero tre, non quattro: il router in pausa è
  contato fra le accese (`list runningvms`) e anche fra quelle da accendere
  (non è `running`). Nel secondo il primo `startvm`, sul router, fallisce e
  `set -e` ferma il ciclo: client e server restano spenti. Poi
  `make rete-spegni` spegne le altre e tace sul router (R06), `rete-pronto`
  dice «'net-debian' è 'paused': prima make rete-spegni», e un altro
  `rete-spegni` non fa nulla: si gira a vuoto.
- **Effetto:** una VM del banco va in pausa se la si mette in pausa dalla
  finestra di VirtualBox, o se VirtualBox la ferma da sé (per esempio con il
  disco del Mac pieno). Da lì nessun comando del kit la sblocca, e i messaggi
  mandano verso comandi che non fanno nulla. Stessa causa di R06, R07 e R08:
  il kit guarda solo `running` e `poweroff`.
- **Proposta:** trattare `paused` in tutti e due i comandi, collaudata su una
  copia del kit (diff completo in `banco/proposta-r19.diff`): in `cmd_avvia`
  una VM in pausa si riprende con `controlvm resume` e non entra fra quelle
  da accendere (nel limite è già contata); in `cmd_spegni` si riprende e poi
  si preme il pulsante ACPI, perché in pausa il sistema della VM non lo vede.
  Con la proposta, lo stesso caso dà «net-debian: era in pausa, ripresa» e
  accende le altre due, e `rete-spegni` porta tutte e tre a `poweroff`.
  L'alternativa è rifiutare con un messaggio («'net-debian' è in pausa:
  VBoxManage controlvm net-debian resume»): più semplice, ma lascia il lavoro
  allo studente per un caso che il kit sa risolvere. Scelgo la ripresa. Una
  riga di R06 (dire cosa non si spegne) resta valida per gli altri stati.

---

## R20 — [minore] `make lab-clona VM= SORGENTE=…`, con `VM` vuota, crea ancora un clone chiamato `lab-test`

Riapre in parte R04 della prima review («`make lab-clona` senza `VM` crea un
clone chiamato `lab-test`»): la correzione della PR copre la `VM` assente,
non la `VM` vuota.

- **Dove:** `Makefile:92` (`VM_INDICATA` guarda solo da dove viene `VM`, con
  `$(origin VM)`, non se è vuota) e `lab/vm/config.sh:16-17` (una `VM`
  vuota diventa `lab-test`)
- **Livello:** simulatore
- **Prova:** `banco/prova-vuote.sh`, parte C (`log/T404.log`):

  ```
  $ make lab-clona SORGENTE=lab-arch
  Manca VM, il nome del clone: VM=<nome> SORGENTE=<vm> make lab-clona
  make: *** [Makefile:92: lab-clona] Error 1

  $ make lab-clona VM= SORGENTE=lab-arch
  0%...10%...20%...30%...40%...50%...60%...70%...80%...90%...100%
  Snapshot taken. UUID: …
  0%...10%...20%...30%...40%...50%...60%...70%...80%...90%...100%
  Machine has been successfully cloned as "lab-test"
  ```

  Stesso risultato con `VM` vuota nell'ambiente (`VM='' make lab-clona
  SORGENTE=lab-arch`). Lanciato senza make, `lab.sh clona` con `VM` vuota
  risponde «Manca VM», perché lì decide `${VM:+si}` in `config.sh:16`.
  Con `make` `$(origin VM)` vale `command line` o `environment` anche per
  un valore vuoto, `VM_INDICATA` diventa `si`, e `config.sh:17` rimette
  `lab-test`.
- **Effetto:** basta una variabile della shell non impostata
  (`VM=$NUOVA make lab-clona …`). Il clone prende il nome della VM del
  laboratorio: se `lab-test` esiste, il kit risponde «Esiste già una VM
  'lab-test', salto.» con codice 0 e nessun clone; se non esiste, `make
  start` e `make lab-distruggi`, che usano `lab-test` per difetto, agiscono
  su un clone di `lab-arch`. È il caso che la PR voleva escludere (commento
  di `config.sh:13-14`).
- **Proposta:** in `Makefile:92` chiedere anche che `VM` non sia vuota,
  con `$(and …)`, che GNU Make ha dalla 3.81 (NEWS di GNU Make, sezione
  3.81):

  ```make
  lab-clona:  ## Clone collegato: VM=<nuova> SORGENTE=<vm> [ISTANTANEA=<nome>]
  	@VM_INDICATA=$(if $(and $(filter command% environment%,$(origin VM)),$(strip $(VM))),si,no) $(SCRIPTS)/lab.sh clona
  ```

  Collaudata su una copia (`banco/proposta-r20.diff`): `VM=` sulla riga di
  comando e `VM` vuota nell'ambiente danno «Manca VM, il nome del clone: …»
  e make 2; senza `VM` e con `VM=c4` il comportamento non cambia.
  Alternativa: in `cmd_clona` rifiutare `VM=lab-test`. Più corta, ma
  vieterebbe anche un clone chiamato `lab-test` voluto davvero, e lascerebbe
  `VM_INDICATA` a dire una cosa falsa. Scelgo la riga del Makefile.

## R21 — [documentazione] La mappa del percorso linka dodici lezioni che non esistono: un clic crea una nota vuota nella radice del vault, che poi fa ombra alla lezione vera

- **Dove:** `studio/lezioni/networking/00-percorso.md:151-163` (lezioni 02-13
  nella tabella «La mappa») e `studio/lezioni/networking/01-un-cavo.md:421`
  (`[[02-indirizzi-maschere|Lezione 02]]`).
- **Livello:** 1 (lettura; il comportamento di Obsidian non è provabile qui).
  I link mancanti sono contati con `banco/prova-link.py`, livello 3.
- **Prova:** `log/T701.log`. Su 249 link dei file `.md` della PR, 236 si
  risolvono, compresi l'ancora `#Preparare le macchine` e gli alias `\|`
  nelle tabelle. Mancano solo i 13 verso le lezioni 02-13. Il percorso di
  scripting, per confronto, è entrato nel repo insieme a tutte le sue
  lezioni (`37bf36a`): è la prima volta che una mappa linka lezioni future.
- **Effetto:** in Obsidian un link non risolto si apre lo stesso, e il clic
  crea una nota vuota con quel nome nella cartella predefinita per le note
  nuove (di serie la radice del vault, `studio/`). Lo studente che esplora la
  mappa trova una pagina bianca. Più avanti, quando la lezione 02 nasce in
  `studio/lezioni/networking/`, esistono due note `02-indirizzi-maschere`, e i
  link senza percorso diventano ambigui. La conseguenza dipende dalla regola
  di Obsidian sui nomi doppi: non l'ho potuta provare. Riapre in parte la
  conclusione «atteso» della prima review (A08).
- **Proposta:** finché una lezione non esiste, il suo titolo nella mappa è
  testo semplice, senza `[[ ]]`; il link si mette quando la lezione nasce,
  come nel percorso di scripting. In `01-un-cavo.md:421` lo stesso: «Lezione
  02 — Indirizzi e maschere» senza link. In alternativa, link con il percorso
  completo (`[[networking/02-indirizzi-maschere|…]]`), che non diventa
  ambiguo ma crea comunque la nota vuota al clic, in un'altra cartella.
  Scelgo la prima: non lascia file vuoti.

## R22 — [documentazione] La verifica del passo 4 promette `metric 102` sulla rotta di `lan` della Rocky; nello stato della lezione è `metric 101`

- **Dove:** `studio/lezioni/networking/01-un-cavo.md:210` («Sulla Rocky la riga di
  `192.168.10.0/24` finisce con `metric 102` … tienine conto nella risposta alla
  previsione»).
- **Livello:** 5 (QEMU TCG, Rocky 9.8 dalla ISO minimal, NetworkManager 1.54.3).
- **Prova:** `log/T603.log` sez. D e `log/T604a.log`. Dopo `rete-pronto` il cavo NAT
  è staccato: `enp0s3` non ha profilo attivo, `gestione` prende `metric 100` e `lan`,
  aggiunto al passo 4, `metric 101`. Dopo un riavvio è lo stesso (100 e 101). Con il
  NAT attaccato, nello stato di T602, le metriche erano altre ancora: `enp0s3` 100,
  `labnet` 101, poi `gestione` 103. NetworkManager dà a ogni scheda Ethernet attiva
  un numero diverso, a partire da 100, secondo quali schede sono attive e in che
  ordine le ha attivate.
- **Smentita tentata:** il `102` viene da una misura vera, ma in un altro stato. La
  prima review (F06, `review-pr6/log/F06.log` righe 30-33) l'ha visto con `enp0s3`
  collegato e una rotta `default` con `metric 100`, cioè con il cavo NAT attaccato. La
  lezione 01 invece parte dopo `rete-pronto`, a NAT staccato. Per questo riapre la
  conclusione «metrica 102» della prima review.
- **Effetto:** lo studente confronta la riga con la verifica e trova un numero diverso
  proprio nel dettaglio su cui la lezione gli chiede di riflettere. Può pensare di aver
  sbagliato qualcosa al passo 4.
- **Proposta:** non scrivere il numero. Per esempio: «Sulla Rocky la riga di
  `192.168.10.0/24` finisce con `metric` e un numero, 101 se hai seguito il percorso:
  NetworkManager dà a ogni scheda Ethernet attiva un numero diverso, da 100 in su».
  In alternativa, solo «finisce con `metric` e un numero». Scelgo la prima: spiega la
  differenza con la Arch, che è ciò che la previsione chiede.

## R23 — [minore] Il passo 2 promette `enp0s9` in `connecting` con `Wired connection 1`, ma dopo circa tre minuti dall'avvio la Rocky la mostra `disconnected`, senza profilo, per cinque minuti

- **Dove:** `studio/lezioni/networking/01-un-cavo.md:123` («Sulla Rocky, `nmcli device`
  mostra `enp0s9` in `connecting (getting IP configuration)` con il profilo `Wired
  connection 1`»). Lo stesso stato è dato per scontato dalla verifica del passo 3
  (`:170`).
- **Livello:** 5 (QEMU TCG, Rocky 9.8 dalla ISO minimal, NetworkManager 1.54.3).
- **Prova:** `log/T604b.log` (giornale di NetworkManager con i tempi) e `log/T604a.log`
  sez. C (campioni ogni 30 s). Su `lan` nessuno risponde al DHCP. Ogni tentativo del
  profilo automatico fallisce dopo circa 46 s (`ip-config -> failed`, motivo
  `ip-config-unavailable`). Dopo il quarto (`connection.autoconnect-retries` predefinito,
  -1 = 4) NetworkManager non riattiva il profilo: `enp0s9` resta `disconnected`, con la
  colonna CONNECTION vuota, finché non passano 5 minuti o non cambia la portante. Misurato
  dall'avvio di NetworkManager: circa 185 s di `connecting`, poi circa 300 s di
  `disconnected`, poi altri quattro tentativi, e così via. Uno stacco e riattacco del cavo
  sblocca subito i tentativi (a 254 s nel giornale): quindi la verifica del passo 3
  («al riattacco riattiva il profilo e ricomincia a chiedere l'indirizzo») resta vera.
- **Smentita tentata:** in T603, con il passo 2 lanciato meno di un minuto dopo
  l'accensione, la lezione ha ragione. In T604a, con il primo campione dopo la fine
  dell'avvio (circa 2 minuti e mezzo di uptime in TCG), `enp0s9` è `disconnected` dal
  quarto campione all'undicesimo (da 90 a 330 s). Sul Mac l'avvio è più rapido, ma il
  conto parte dall'avvio di NetworkManager: chi accende le VM, entra, fa il passo 1 e
  risponde alla previsione del passo 2 arriva facilmente oltre i tre minuti.
- **Effetto:** nel passo in cui si confronta ciò che vede il sistema con ciò che ci si
  aspetta, lo studente trova `disconnected` e nessun profilo. Può pensare che il profilo
  automatico non ci sia, o che qualcosa sia andato storto nella preparazione.
- **Proposta:** descrivere entrambi gli stati e il perché, per esempio: «Sulla Rocky,
  `nmcli device` mostra `enp0s9` in `connecting (getting IP configuration)` con il profilo
  `Wired connection 1`, oppure `disconnected` senza profilo: NetworkManager chiede un
  indirizzo in DHCP su `lan`, dove nessuno lo dà; dopo quattro tentativi di circa 45
  secondi smette per cinque minuti, poi riprova. Il passo 4 cambia le cose.» Alternativa:
  aggiungere al percorso, nella preparazione della Rocky, `ipv4.method disabled` o
  `autoconnect no` per il profilo automatico. La scarto: toglierebbe il «degraded» che il
  percorso spiega e il comportamento che il passo 3 fa osservare.
