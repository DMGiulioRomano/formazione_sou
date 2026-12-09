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
- **Proposta:** «il servizio DHCP del framework `vmnet` di macOS dà gli altri,
  fino al più alto compreso; l'intervallo si cambia solo con
  `hostonlynet modify`, non con `VBoxManage dhcpserver`».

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
