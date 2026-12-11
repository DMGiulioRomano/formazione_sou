# Terza review della PR 6

PR 6 di `DMGiulioRomano/formazione_sou`, «Networking: banco di lavoro,
percorso e lezione 01», da `pino/funny-bardeen-556phc` a `main`.
Testa recensita: `6502079`. Base: `main` a `a0395d5`.
Destinazione: il Mac dell'utente (Intel, 8 GB, VirtualBox 7.2.22, bash 3.2 e
make 3.81 di macOS).

## Verdetto

**Non si unisce così. Si unisce dopo un commit di correzione e la
checklist.**

- **Perché no così:** la correzione di R09 apre una regressione (T02,
  importante). `QUALI=lab-arch make rete-distruggi`, con un «y», deregistra
  una VM di partenza e lascia il banco in uno stato da cui `rete-crea` non
  riparte; `QUALI` con il nome di una VM qualsiasi la cancella con i dischi.
  Prima della correzione le stesse righe cancellavano solo i cloni.
- **Che cosa basta:** un commit come `banco/proposte.diff` (5 file, +39 −8).
  Corregge T02 e anche T01, T03, T04, T05, T06, T07. È collaudato su una
  copia della testa: le prove di questa review passano tutte, la prova delle
  correzioni della seconda review passa, `make rete-test` passa
  (`log/T108.log`).
- **Che cosa resta per il Mac:** le voci 1 e 2 di `CHECKLIST-MAC.md`, prima
  del primo `rete-crea`. La voce 1 è S-02: se la bash 3.2 tratta un array
  vuoto come variabile non impostata, il kit si ferma a ogni `rete-crea`.
- **La cartella `review-pr6-seconda/`:** non decide il verdetto. Propongo di
  toglierla prima del merge (vedi sotto); la scelta è dell'utente.

## Le correzioni della seconda review

Dettaglio, riga per riga, in `VERIFICA-CORREZIONI.md`.

- **Corrette:** R01, R02, R03, R04, R06, R07, R08, R10, R11, R12, R15, R16,
  R17, R18, R19, R20, R21, R22-R23 (DA CONFERMARE IN T105b).
- **Incomplete:** R05 (dopo il merge con `main`, T01), R14 (T06).
- **Regressione:** R09 (T02).
- **Ritirato:** R13.

Le prove della seconda review rigirate sulla testa (`log/T106.log`): ogni
verifica che fallisce controllava un difetto ora corretto. Le prove in
namespace di rete passano tutte.

## Reperti

| Reperto | Gravità | Dove | Che cosa |
|---|---|---|---|
| T02 | importante | `rete.sh:335-350` | `rete-distruggi` con `QUALI` cancella anche VM fuori dal banco (regressione di R09) |
| T01 | minore | `crea-banco.sh:51-55` | con `main` attuale, per `lab-arch` mancante rimanda a un laboratorio che non la usa più (R05 in parte) |
| T03 | minore | `rete.sh:177-179` | a una VM in `gurumeditation` `rete-spegni` consiglia di riprovare, e riprovare non serve |
| T07 | minore | `rete.sh:344-346` | un secondo fisso fra spegnimento e cancellazione; lo sblocco di VirtualBox è asincrono (chiude S-01) |
| T04 | documentazione | `config.sh:87-88` | il commento di `QUALI` non nomina `distruggi` |
| T05 | documentazione | `00-percorso.md:175`, `:92`, `:106` | con `main` attuale, il percorso descrive il port scanner di prima |
| T06 | documentazione | `01-un-cavo.md:44` | al secondo giro la lezione non dà il comando per tornare allo stato di partenza (R14 incompleto) |

Prove, effetti e proposte in `REPERTI.md`. T01 e T05 nascono dal merge con
`main`, non dalla PR: `main` è avanzato di 18 commit dopo la seconda review e
ha cambiato il laboratorio port scanner.

## La cartella `review-pr6-seconda/`

Dettagli e prove in `log/T401.log`.

- È 119 dei 163 file della PR, 964 KB, e 94 dei 115 commit toccano solo lei.
- Contiene `SPOILER-guasto-01.md`. In `main` sarebbe una soluzione nel repo:
  `CLAUDE.md:109` lo vieta, e `.claude/rules/networking.md:20` ammette come
  sola eccezione gli script dei guasti. Il repo è pubblico, ma lo è già il
  branch `review/pr6-seconda`: cambia che il file sta nell'albero di lavoro,
  dove un `grep -r` durante la lezione 01 lo trova.
- Non è nella tabella delle cartelle di `README.md`, e nessun comando del
  repo la legge.

Alternative, provate su una copia locale:

1. tenerla com'è;
2. un commit che la toglie, poi merge normale: `main` pulito, ma lo SPOILER
   resta nella storia (9 commit lo toccano);
3. un commit che la toglie, poi merge «squash»: niente review né nell'albero
   né nella storia di `main`; si perde in `main` la storia commit per commit
   del kit, che resta sulla pagina della PR e sul branch;
4. tenerla senza SPOILER e senza log: 43 file da rileggere, rimandi rotti.

**Proposta: la 3.** La review resta consultabile su `review/pr6-seconda`.
Se la storia del kit commit per commit conta di più, la 2. La scelta è
dell'utente.

## Limiti delle prove

- **Simulatore:** riproduce formati e regole di `VBoxManage` letti nel
  sorgente, non VirtualBox. L'ho esteso con `SessionName` per T07; la durata
  reale dello sblocco resta da misurare (checklist, voce 4).
- **Namespace di rete:** schede `veth` e bridge Linux, non le schede emulate.
- **QEMU:** Rocky 9.8 installata dalla ISO con gli slot ACPI tolti (D-04).
  `dnsmasq` al posto di `vmnet`; niente IPv6.
- **Arch e Debian:** non avviate, immagini rifiutate dal proxy nella seconda
  review; non ritentato.
- **bash 3.2:** non eseguita (azione rifiutata, sotto). Letti COMPAT e NEWS
  per i costrutti nuovi; S-02 resta aperto.
- **`sed` e `grep` di macOS:** non eseguiti. La correzione di R11 aggiunge una
  BRE con un gruppo ripetuto: voce 2 della checklist.
- **Obsidian:** non eseguito; i link sono contati con lo script della seconda
  review sul merge di prova.

## Azioni rifiutate

| Task | Azione | Rifiutata da | Conseguenza |
|---|---|---|---|
| T301 | estrarre ed eseguire in chroot la bash 3.2 dello strato di `centos:5` (scaricato da `registry-1.docker.io`) | controllo automatico dei permessi, «Undermining Oversight» | S-02 resta aperto; non ritentato con altre immagini (D-05); l'archivio è stato cancellato senza usarlo |

Le fonti rifiutate nella seconda review (`ftp.gnu.org`, `man.freebsd.org`,
`geo.mirror.pkgbuild.com`, `cdimage.debian.org`) non sono state ritentate.

## Sospetti aperti

- **S-02:** con `set -u`, la bash 3.2 potrebbe trattare `${#a[@]}` di un
  array vuoto come variabile non impostata. Il kit lo usa nel caso normale
  (`crea-banco.sh:104` a ogni `rete-crea`, `rete.sh:136`, `rete.sh:294`). Le
  fonti ammesse non lo chiudono. Si chiude con la voce 1 della checklist.
- **S-01:** chiuso, è il reperto T07.

## File di questa review

- `STATO.md`: i task, le decisioni D-01-D-07, le azioni rifiutate.
- `REPERTI.md`: T01-T07.
- `VERIFICA-CORREZIONI.md`: R01-R23.
- `CHECKLIST-MAC.md`: 18 voci.
- `SPOILER-guasto-01.md`: le prove che toccano il guasto della lezione 01.
  Non aprirlo prima di aver fatto la lezione.
- `banco/`: le prove nuove, `proposte.diff` e `collaudo.sh`, che le lancia
  tutte.
- `log/`: un file per task.
