# Seconda review della PR 6

PR 6 di `DMGiulioRomano/formazione_sou`, «Networking: banco di lavoro,
percorso e lezione 01». Branch `pino/funny-bardeen-556phc` → `main`, testa
`7e01a60`, 44 file. Il bersaglio è il Mac dell'utente: Intel, 8 GB,
VirtualBox 7.2.22, bash e make di macOS.

## Esito

- **22 reperti:** nessuno bloccante, nessuno importante, 14 minori,
  8 di documentazione. R13 è ritirato.
- Il kit fa ciò che il percorso promette nel caso normale.
  `banco/collaudo.sh` rilancia tutte le prove ripetibili: da stato pulito
  27 su 27, in 44 minuti, compresa la Rocky in QEMU (T806). Si può
  rilanciare, anche sotto carico di CPU (T806b).
- I difetti stanno ai bordi: VM in pausa o con lo stato salvato, comandi
  rilanciati dopo un fallimento a metà, variabili vuote, nomi con un punto.
- Nella lezione 01 tre frasi non corrispondono a ciò che la Rocky mostra
  (R22, R23) o a ciò che il kit fa al secondo giro (R14).

**Raccomandazione.** Prima di unire la PR, sul Mac la voce 1 di
`CHECKLIST-MAC.md`: una riga, che dice se `rete-crea` parte con la bash di
macOS (sospetto S-02). Se la riga stampa `0` due volte, la PR si può unire e
correggere dopo, con quest'ordine:

1. R22, R23, R14, R21: testo che lo studente legge nella prima lezione.
2. R19 con R06 e R07: `rete-avvia` e `rete-spegni`, usati a ogni sessione.
3. Il resto, secondo `CORREZIONI.md`.

## Dopo la review: le correzioni sul branch della PR

Su richiesta dell'utente le correzioni di `CORREZIONI.md` sono state applicate
al branch della PR, in tre commit sopra `7e01a60` (T902, `log/T902.log`):

- kit: R04-R11, R16, R17, R19;
- `config.sh` e `Makefile`: R01-R03, R20;
- percorso e lezione 01: R02, R12, R14, R15, R18, R21-R23.

`banco/prova-correzioni-pr.sh` verifica sul simulatore il comportamento
corretto: 21 su 21. Restano aperti S-01 e S-02, da provare sul Mac.
Sul branch corretto le prove T3xx che controllavano un difetto ora falliscono:
è atteso, perché descrivono la testa `7e01a60`. `COLLAUDO_CORRETTO=1` aggiunge
al collaudo la prova delle correzioni.

## I reperti

| Reperto | Gravità | Dove | Livello |
|---|---|---|---|
| R04 | minore | `crea-banco.sh`: regole NAT su una scheda diversa dalla 1 | simulatore, sorgente |
| R05 | minore | `crea-banco.sh`: suggerisce Debian per Arch o Rocky mancanti | simulatore |
| R06 | minore | `rete.sh`: `rete-spegni` tace sulle VM che non spegne | simulatore |
| R07 | minore | `rete.sh`: `rete-avvia` riprende una VM salvata in silenzio | simulatore |
| R08 | minore | `rete.sh`: `rete-nat` su una VM in pausa | simulatore, sorgente |
| R09 | minore | `rete.sh`: `rete-distruggi` ignora `QUALI` | simulatore |
| R10 | minore | `guasti/01.sh`: nessun controllo prima di agire | simulatore |
| R11 | minore | tre file: nomi confrontati come espressioni regolari | simulatore |
| R16 | minore | `crea-banco.sh`: «spegnili» per un clone salvato | simulatore |
| R17 | minore | `rete.sh`: `rete-istantanea` fallita a metà, nessun rimedio | simulatore |
| R18 | minore | `lab-distruggi` su una VM di partenza con il banco in piedi | sorgente, simulatore |
| R19 | minore | `rete.sh`: VM in pausa in `rete-avvia` e `rete-spegni` | simulatore, sorgente |
| R20 | minore | `Makefile`: `VM=` vuota crea un clone `lab-test` | simulatore |
| R23 | minore | `01-un-cavo.md`: `enp0s9` non resta sempre in `connecting` | QEMU |
| R01 | documentazione | `config.sh`: `MAC_PREFISSO` contro il commento | lettura |
| R02 | documentazione | `config.sh`, `00-percorso.md`: il DHCP di `gestione` attribuito a VirtualBox | sorgente |
| R03 | documentazione | `config.sh`: il vincolo `/21` è degli host-only adapter | sorgente |
| R12 | documentazione | `00-percorso.md`: due comandi non documentati, nessuno smontaggio | lettura |
| R14 | documentazione | `01-un-cavo.md`: istantanea a nome fisso, al secondo giro il kit rifiuta | simulatore |
| R15 | documentazione | `01-un-cavo.md`: `ip-neighbour(8)` citata due volte | lettura |
| R21 | documentazione | `00-percorso.md`, `01-un-cavo.md`: link a dodici lezioni future | lettura |
| R22 | documentazione | `01-un-cavo.md`: `metric 102`, nello stato della lezione è 101 | QEMU |

Le prove sono in `REPERTI.md`, le correzioni in `CORREZIONI.md`, il giudizio
file per file in `PER-FILE.md`.

## Rispetto alla prima review

Le sue conclusioni non sono state prese per buone: ogni prova è stata rifatta
(T113).

- **Corretti dalla PR:** dei 10 reperti della prima review, 9 sono corretti
  del tutto nella testa `7e01a60` e uno in parte (T113, T311).
- **Riaperti:**
  - R06 della prima, corretto solo in parte: è R07.
  - R04 della prima, riaperto in parte da R20: `VM=` vuota.
  - A08 della prima: R21, i link alle lezioni future.
  - F06 della prima: R22. La prima review aveva misurato la metrica con il
    cavo NAT attaccato; la lezione parte a NAT staccato.
- **Ritirato:** R13 di questa review (la parola `Broadcast`). Sulla Rocky
  `tcpdump` la scrive, come la prima review aveva provato; confermato sulla
  9.8 (T603).

## Come è stato provato

| Livello | Strumento | Che cosa copre |
|---|---|---|
| 1 | lettura | tutti i 44 file |
| 2 | sorgente e manuale di VirtualBox 7.2.22 | ogni chiamata a `VBoxManage` del kit, i formati che il kit legge, le frasi dei testi sul manuale |
| 3 | simulatore di `VBoxManage` (`banco/sim/`) | ogni comando del kit, nel caso normale e ai bordi |
| 4 | namespace di rete | il banco creato dal kit, i passi 1-7 della lezione 01 e il guasto |
| 5 | QEMU senza KVM, Rocky 9.8 dalla ISO minimal | preparazione del percorso, passi 2-6, riavvio e attesa della rete |

## Limiti delle prove

- **Il simulatore** riproduce i formati e le regole di `VBoxManage` letti nel
  sorgente, non VirtualBox: niente tempi reali, niente file `.vbox`, niente
  lock dei processi. I messaggi di errore che il simulatore non conosce sono
  rimasti fuori dai reperti.
- **Il namespace di rete** ha schede `veth` e bridge Linux, non le schede
  emulate di VirtualBox. Vale per la tabella dei vicini, i tempi e le trame.
  Non vale per ciò che i programmi stampano su una macchina vera in alcuni
  casi (voce 13 della checklist).
- **QEMU** non è VirtualBox. Differenze note:
  - QEMU dà alle schede uno slot ACPI, VirtualBox no: senza correzione i nomi
    sarebbero `ens3`, `ens8`. Ho tolto gli slot (D-06 in `STATO.md`).
  - L'installazione della Rocky è stata fatta con gli slot ancora attivi. Il
    profilo della prima scheda è stato riscritto a mano, come l'installer lo
    scrive su VirtualBox.
  - `dnf` nella VM passa dal proxy del container, con il suo certificato.
  - Il kernel del container non ha IPv6: le righe IPv6 della lezione non sono
    provate.
  - La rete di gestione è un bridge con `dnsmasq`, non il `vmnet` di macOS.
- **Arch e Debian** non sono state avviate: il proxy rifiuta le loro immagini
  (T605, T606).
- **bash 3.2** e gli strumenti BSD di macOS non sono stati eseguiti:
  - bash 3.2: il proxy rifiuta il sorgente GNU (T401);
  - `make` è stato provato contro le novità di GNU Make 3.81 (T403a);
  - `awk` con `original-awk`, lo stesso di macOS (T403b);
  - `sed` e `grep` solo letti (T403c).
- **Obsidian** non è stato eseguito: per R21 il comportamento al clic è
  descritto, non provato. Provato è solo il conto dei link senza nota
  (`banco/prova-link.py`).

## Azioni rifiutate

Nessuna è stata ritentata in altri modi. I dettagli sono in `STATO.md`,
«Azioni rifiutate».

| Task | Azione | Rifiutata da | Conseguenza |
|---|---|---|---|
| T401 | scaricare il sorgente di bash 3.2 da `ftp.gnu.org` | proxy, 403 | il kit non è stato eseguito sotto bash 3.2: lettura (T402a) e checklist |
| T403c | leggere le pagine di manuale di `sed` e `grep` BSD su `man.freebsd.org` | proxy, 403 | `sed` e `grep` del kit in checklist |
| T506 | pubblicare nella review la prova del ritorno dopo il guasto | controllo automatico dei permessi, «Sensitive Information Leakage» | la prova non è nel repo; il ritorno con `rete-ripristina` è provato in T504-T505 |
| T605 | scaricare l'immagine di Arch da `geo.mirror.pkgbuild.com` | proxy, 403 | Arch non avviata; domande in checklist (voci 14-15) |
| T606 | scaricare la ISO di Debian da `cdimage.debian.org` | proxy, 403 | Debian non avviata; domande in checklist (voce 16) |

## Sospetti aperti

- **S-01:** `rete-distruggi` aspetta un secondo fisso fra lo spegnimento e la
  cancellazione (`rete.sh:303-305`). Dal sorgente non si capisce se il lock
  della VM possa durare di più. Se dura di più, il comando si ferma a metà e un
  rilancio finisce il lavoro. Checklist, voce 4.
- **S-02:** con `set -u`, bash 3.2 potrebbe rifiutare `${#a[@]}` su un array
  vuoto. Il kit lo usa nel caso normale (`crea-banco.sh:99`, `rete.sh:122`,
  `:256-257`). Se il sospetto è vero, `rete-crea` si ferma sempre con
  «unbound variable». Checklist, voce 1.

## I file di questa review

| File | Contenuto |
|---|---|
| `REVIEW.md` | questo riassunto |
| `REPERTI.md` | i reperti, con prova, effetto e proposta |
| `CORREZIONI.md` | le correzioni, file per file, con l'alternativa scartata |
| `PER-FILE.md` | i 44 file, con prove, reperti e giudizio |
| `CHECKLIST-MAC.md` | 18 controlli da fare sul Mac, dal più rischioso |
| `SPOILER-guasto-01.md` | tutto ciò che riguarda il guasto della lezione 01: da leggere solo dopo averla fatta |
| `STATO.md` | i task, le decisioni, le azioni rifiutate, come ricostruire gli strumenti |
| `banco/collaudo.sh` | rilancia tutte le prove ripetibili; `COLLAUDO_QEMU=0` salta quelle in QEMU |
| `log/<task>.log` | l'output delle prove, task per task |
