# Review della PR 6 — Networking: banco di lavoro, percorso e lezione 01

Testa della PR: `53c8ced` (branch `pino/funny-bardeen-556phc`). Review del 7 dicembre 2026, sul branch `review/pr6-networking`.

## Esito

1. Il kit funziona e si può usare: sul simulatore di VBoxManage, con la rete in network namespace, tutti i comandi `rete-*` e `lab-clona` fanno ciò che dicono, e ogni formato che il kit legge con `sed`/`grep` corrisponde al sorgente di VirtualBox 7.2.22. Nessun reperto bloccante o importante.
2. Sette reperti minori (casi d'errore e stati poco comuni del kit, l'attesa della rete all'avvio della Rocky) e tre di documentazione sulla lezione 01: due nel guasto, uno su come `tcpdump` della Rocky scrive il broadcast.
3. Restano da provare sul Mac soprattutto il DHCP della rete `gestione` (consegna un gateway?) e il formato reale di `list hostonlynets`: `CHECKLIST-MAC.md`, diciassette voci.

## Reperti per gravità

Bloccanti e importanti: nessuno.

| Reperto | Gravità | Titolo | Livello |
|---|---|---|---|
| R01 | minore | Il controllo dei conflitti di `gestione` vede solo reti con `LowerIP` nella stessa /24 | simulatore |
| R02 | minore | Una rete `GESTIONE` già esistente viene usata senza guardarne intervallo e maschera | simulatore |
| R03 | minore | `rete-nat` cambia anche VM fuori dal banco | simulatore |
| R04 | minore | `make lab-clona` senza `VM` crea un clone chiamato `lab-test` | simulatore |
| R05 | minore | Un'istantanea fallita a metà di `rete-pronto` lascia il banco «già chiuso» a metà | simulatore (errore provocato) |
| R06 | minore | Una VM in stato `saved` passa per spenta: `pronto` e le istantanee delle lezioni contengono lo stato salvato | sorgente, simulatore |
| R09 | minore | All'avvio la Rocky aspetta un minuto la rete e finisce `degraded`, per la scheda `lan` senza indirizzo | QEMU |
| R07 | documentazione | Il sintomo del guasto della lezione 01 dipende da uno stato che il testo non fissa (dettagli in SPOILER) | namespace |
| R08 | documentazione | La «Verifica» del guasto chiede `REACHABLE` «subito dopo», ma per qualche secondo la voce è `DELAY` | namespace |
| R10 | documentazione | Il `tcpdump` della Rocky stampa `Broadcast`, non `ff:ff:ff:ff:ff:ff` | QEMU |

Prove e proposte in `REPERTI.md`. I sospetti S2, S3, S4 (in parte), S5 e S7 sono diventati reperti; S1 vale solo per una rete più larga (R01), perché su macOS le *host-only adapter* non esistono più (manuale 7.2.22, §9.7); S8, S9 e S10 non si sono confermati come difetti (S8 e S9 chiariti dal sorgente); S6 resta per il Mac (checklist, voce 1).

## Da verificare al primo giro

Le voci che la lezione 01 e il percorso lasciano «da verificare», con ciò che si è potuto osservare qui.

| Voce | Osservato | Livello | Modifica proposta al testo |
|---|---|---|---|
| Lezione, passo 2: `nmcli device` per `enp0s9` prima del passo 4 | `enp0s9 ethernet connecting (getting IP configuration) Wired connection 1`: profilo automatico in DHCP, senza server | QEMU (Rocky 9.9) | scriverlo nella «Verifica» del passo 2; collega R09 |
| Lezione, passo 2: `networkctl list` sulla Arch | non provato (immagine di Arch non raggiungibile) | — | checklist, voce 9 |
| Lezione, passo 3: righe del driver nel giornale | `e1000: enp0s9 NIC Link is Down`; `e1000: enp0s9 NIC Link is Up 1000 Mbps Full Duplex, Flow Control: RX` | QEMU (e1000 agli slot di VirtualBox) | nessuna: la «Verifica» è giusta |
| Lezione, passo 3: reazione di NetworkManager | la scheda passa a `unavailable`; al ritorno della portante NM riattiva `Wired connection 1` e riparte il DHCP (45 s) | QEMU | una riga nel contesto del passo 3 |
| Lezione, passo 4: rotte sulla Rocky | `192.168.10.0/24 dev enp0s9 proto kernel scope link src 192.168.10.20 metric 102`; indirizzo con `noprefixroute` | QEMU | la previsione chiede «chi l'ha aggiunta?»: sulla Arch il kernel, sulla Rocky NetworkManager (`noprefixroute` vuol dire che il kernel non l'ha aggiunta), anche se la riga dice `proto kernel`. Dirlo nella spiegazione; la metrica è 100 + l'ordine della scheda |
| Lezione, passo 4: `networkctl reload` sulla Arch | non provato | — | checklist, voce 3 |
| Lezione, passi 5-6 | tabella dei vicini e trame come nel testo; richiesta ARP unicast della Rocky a +5 s; `tcpdump` della Rocky scrive `Broadcast` | namespace e QEMU | R10 |
| Lezione, passo 7 e macOS (`route -n get`, firewall, rete di casa) | non provabile | — | checklist, voci 5, 16, 17 |
| Lezione: il guasto dà gli stessi sintomi del collaudo | gli indizi portano alla causa; il sintomo dipende dalla tabella dei vicini | namespace | R07 (SPOILER) |
| Percorso: il DHCP di `gestione` non dà un gateway | non provabile qui | — | checklist, voce 1 |
| Percorso: nomi delle schede da `enp0s3` a `enp0s10` | `enp0s3`, `enp0s8`, `enp0s9` con la e1000 agli slot 3, 8, 9, dopo aver tolto `net.ifnames=0` dell'immagine cloud e lo slot ACPI di QEMU; `enp0s10` non provato (la Rocky ha tre schede, Debian non raggiungibile) | QEMU | nessuna; checklist, voce 10 |
| Percorso: servizio di rete di Debian | non provato | — | checklist, voce 10 |
| Percorso: nomi dei pacchetti | Rocky: `tcpdump` 4.99.0, `traceroute` 2.1.1, `bind-utils` 9.16.50, `nmap-ncat` 7.92, `nftables` 1.0.9: tutti trovati; Arch e Debian non provati | QEMU | nessuna; checklist, voci 10-11 |
| Percorso: `dnf` aggiorna altro? | partendo da Rocky 9.9 no, solo dipendenze nuove; da una 9.8 (come dice la tabella «Da sapere sulle fonti») non provato | QEMU | nessuna |
| Percorso: `nmcli connection delete labnet` senza profilo | `Error: unknown connection 'labnet'.` e `cannot delete unknown connection(s)`, uscita 10 | QEMU | nessuna: il testo lo prevede |
| Percorso: dopo un riavvio vince `gestione` | sì; nessuna `default` da `enp0s8` | QEMU | nessuna |

## Limiti di fedeltà

- **Simulatore** (`banco/sim/VBoxManage`): implementa solo i sottocomandi usati, con i formati del sorgente (`banco/formati.md`). Approssimati: i messaggi d'errore segnati «approssimato» nel codice (clone con nome già usato, rete host-only doppia), il tempo dello spegnimento ACPI (4 s), il ritardo con cui si libera la sessione dopo `poweroff` (parametro, 0 per default), il formato di `list hostonlyifs`. Non controlla il formato dei MAC (un `*_ID` oltre 255 passa). I dischi sono file vuoti: provano chi viene cancellato, secondo la semantica letta nel sorgente, non il comportamento di VirtualBox. Non c'è DHCP sulle reti host-only.
- **Namespace**: niente systemd, NetworkManager né file di configurazione; le schede hanno il suffisso `@ifN` in `ip link`; tutte le schede sono accese. Il comportamento di ARP e della tabella dei vicini è quello del kernel del container (6.18), con i valori predefiniti uguali a quelli delle VM.
- **QEMU**: immagine cloud di Rocky 9.9, non `lab-rocky`: cloud-init al primo avvio, profilo `System enp0s3` creato da cloud-init, `net.ifnames=0` tolto a mano, hotplug ACPI dei PCI disattivato per avere i nomi di VirtualBox, `kdump` disattivato. Emulazione TCG: i tempi assoluti sono gonfiati (avvio in 3-4 minuti), non i limiti fissi come quello di `nm-online`. Il NAT è quello di QEMU, non di VirtualBox; la «Arch» della lezione era un namespace.

## Task saltati

- **F04 e F05** (Debian e Arch in QEMU): `cloud.debian.org`, `deb.debian.org` e `geo.mirror.pkgbuild.com` non rispondono da questo ambiente. Le voci relative sono nella checklist.
- **Commit, push e commento sulla PR (Z03, Z04)**: il controllo dei permessi della sessione ha rifiutato il commit sul branch `review/pr6-networking`, anche in locale (`STATO.md`, D-02). Senza il branch su GitHub il commento rimanderebbe a un file che non esiste: non è stato pubblicato.

## Come si è provato

1. **Sorgente di VirtualBox 7.2.22** (ultima versione, `LATEST.TXT`) e manuale 7.2.22 del 19 ottobre 2026: formati e semantica in `banco/formati.md`; le sezioni citate dalla lezione e dal percorso esistono e dicono ciò che il testo attribuisce loro.
2. **Simulatore** `banco/sim/VBoxManage`, con autoverifica (`banco/test-sim.sh`, 35 prove).
3. **Namespace**: VM accese = network namespace, reti = bridge, schede = `veth` con i nomi e i MAC delle VM, `gestione` con il container a `192.168.56.1` (`banco/test-netns.sh`, 13 prove). La lezione 01 è stata eseguita lì, con `sshd` nei namespace per i comandi lanciati dal «Mac».
4. **QEMU**: Rocky 9.9 con le e1000 agli slot di VirtualBox (`banco/qemu-rocky.sh`), collegata ai bridge del livello 3.

Per rifare tutto in un container nuovo: `STATO.md`, «Ricostruire in un container nuovo».
