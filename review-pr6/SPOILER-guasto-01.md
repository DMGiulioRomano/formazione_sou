# SPOILER — il guasto della lezione 01

> Da aprire solo dopo aver fatto la lezione 01.

## A07 — lettura di `lab/networking/guasti/01.sh`

- Il guasto sposta la scheda 3 del server (`net-rocky`, `enp0s9`) dalla rete interna `lan` alla rete interna `srv`: a VM accesa con `VBoxManage controlvm net-rocky nic3 intnet srv`, a VM spenta con `modifyvm --intnet3 srv`.
- Nella lezione 01 il router è spento: su `srv` non c'è nessun altro. Le due VM restano con cavo collegato e indirizzi giusti, ma su due switch diversi.
- Sintomo atteso dalla Arch: se la voce della Rocky manca o è già `FAILED`, ARP in broadcast senza risposta e poi «Destination Host Unreachable» scritto dalla Arch (`From 192.168.10.10`). Se la voce è ancora `STALE`/`REACHABLE`, i primi ping si perdono in silenzio (DELAY, PROBE unicast), poi lo stesso messaggio. È la domanda «Dopo» 2.
- Indizi: 1 (chi scrive il messaggio, `ip neigh`) → 2 (`tcpdump` ai due capi: le richieste partono dalla Arch e non arrivano alla Rocky) → 3 (lo switch, il passo 3) → 4 (`make rete-stato` mostra la rete della scheda; manuale §15.12.2.14, `controlvm nicN`). L'indizio 4 nomina quasi la soluzione: è l'ultimo, va bene.
- Riparazione attesa: `VBoxManage controlvm net-rocky nic3 intnet lan` (a VM accesa) oppure `modifyvm net-rocky --intnet3 lan` (a VM spenta).
- Da provare: se `rete-stato` mostra la rete cambiata a VM accesa (S8, B03/D08), se il guasto resta dopo lo spegnimento, se il cambio di rete a caldo fa vedere alla Rocky un «Link is Down/Up» nel giornale del kernel (sarebbe un segno «dentro la VM» che il testo esclude).

## B03 — dal sorgente

- `controlvm nicN intnet <rete>` chiama `SaveSettings()` (`VBoxManageControlVM.cpp` ~1233 e 2300): il guasto resta nella configurazione anche dopo lo spegnimento, e `make rete-stato` lo mostra subito (scheda 3 di `net-rocky` su `srv`). Il ripristino di `inizio-01` lo toglie.
- Il cambio di rete a caldo stacca e riattacca il driver della scheda (`Console::i_doNetworkAdapterChange`); la e1000 emulata, quando un driver si riattacca, abbassa il link e lo rialza dopo `LinkUpDelay` (5000 ms predefiniti): `e1kR3Attach` → `e1kR3LinkDownTemp` (`DevE1000.cpp` ~8895-8899, ~9278). Sulla Rocky, nel giornale del kernel, al momento del guasto ci dovrebbe essere un «NIC Link is Down» e poi «Up» di `enp0s9`: un segno, realistico (un cavo spostato fa lo stesso), che il testo «Nelle VM tutto sembra a posto» non prevede. Voce di checklist (guasto su VirtualBox vero).

## E08 — il guasto nei namespace (`log/E08.log`)

- `LEZIONE=01 make rete-guasto` a VM accese: `controlvm net-rocky nic3 intnet srv`; `rete-stato` mostra subito `scheda 3 intnet srv`.
- **Il sintomo dipende dalla voce della Rocky nella tabella dei vicini della Arch:**
  - voce `REACHABLE` o `STALE` (il caso normale, se si arriva dai passi 5-7: le voci `STALE` restano finché la tabella è piccola): `ping -c 4` perde tutto **in silenzio**, `4 packets transmitted, 0 received, 100% packet loss`, nessun «Destination Host Unreachable». Il messaggio compare solo dopo `DELAY` (5 s) e le tre prove unicast: con `ping -c 12` dalla sequenza 10 in poi.
  - voce `FAILED` o assente: `From 192.168.10.10 icmp_seq=1 Destination Host Unreachable` fin dal primo pacchetto (`+4 errors`).
  - Quindi l'indizio 1 («Chi scrive il messaggio che vedi nel ping») e la domanda «Dopo» 1 presuppongono un messaggio che, al primo `ping -c 4`, di solito non c'è. La domanda «Dopo» 2 descrive proprio il caso silenzioso, ma come eccezione («Se la Arch ricordava ancora…»), mentre è la regola.
  - **Proposta:** nel sintomo, `ping -c 10` (o lanciare il ping due volte), oppure far precedere il guasto da `ip neigh flush dev enp0s9` sulla Arch; e scambiare il peso delle domande «Dopo» 1 e 2.
- Indizio 2: `tcpdump` sulla Arch vede tre `Request who-has 192.168.10.20` in broadcast, uno al secondo; sulla Rocky `0 packets captured`. Porta alla causa.
- Indizio 3 e 4: `make rete-stato` mostra `scheda 3 intnet srv` per `net-rocky`. Sulla Rocky `enp0s9` resta `UP` con `LOWER_UP` e `192.168.10.20/24`: «nelle VM tutto sembra a posto» è vero, tranne il segno nel giornale del kernel (sezione B03).

## E09 — riparazione, Verifica, persistenza (`log/E09.log`)

- `VBoxManage controlvm net-rocky nic3 intnet lan` ripara; i due ping della Verifica rispondono; la voce della Arch sulla Rocky è `DELAY`, non `REACHABLE` (R08), per 5 s.
- Persistenza: il guasto resta dopo uno spegnimento ACPI (`scheda 3 intnet srv` a VM spenta), come da sorgente (`SaveSettings`); `QUALI=net-rocky NOME=inizio-01 make rete-ripristina` lo toglie. Fatto a VM spenta (E10), il guasto è un `modifyvm --intnet3 srv` e si vede allo stesso modo.
- Risposte attese alle domande «Dopo»:
  1. La Arch (il proprio kernel: `From 192.168.10.10`), dopo 3 richieste ARP senza risposta (`mcast_solicit` 3, una al secondo), con la voce della Rocky in `INCOMPLETE` e poi `FAILED`.
  2. Voce `STALE`: il primo pacchetto la porta in `DELAY`; dopo 5 s `PROBE`, tre richieste ARP **unicast** al vecchio MAC; poi `FAILED` e le richieste in broadcast. Fino a lì nessun messaggio.
  3. Un cavo patch spostato sulla porta di un altro switch, o una porta dello switch assegnata alla VLAN sbagliata. L'osservazione: le richieste ARP partono dalla Arch e non arrivano alla Rocky, con il link su da tutte e due le parti.
  4. `ip neigh | grep 192.168.10.2` stampa anche `192.168.10.200 dev enp0s9 FAILED` (il grep cerca una sottostringa); `ip neigh show 192.168.10.20` mostra solo la voce esatta.
