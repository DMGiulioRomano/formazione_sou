# La PR 6 file per file

Per ogni file: che cosa è stato provato (task e livello), i reperti, le note
che non sono reperti, il giudizio. I livelli sono quelli del prompt:
1 lettura, 2 sorgente o manuale di VirtualBox 7.2.22, 3 simulatore,
4 namespace di rete, 5 QEMU.

Giudizi: **ok** (nessun reperto), **ok con correzioni** (reperti minori o di
documentazione), **da correggere** (almeno un reperto importante). Nessun file
è «da correggere».

## Il kit

### `lab/networking/rete.sh` (352 righe nuove)

- **Provato:**
  - lettura e shellcheck (T103, T104);
  - ogni chiamata a `VBoxManage` confrontata con il sorgente (T201-T205);
  - ogni comando sul simulatore (T303-T313);
  - stato, avvio, cavo, istantanee e ripristino del banco in namespace
    (T501-T505);
  - i comandi usati dal percorso sulla Rocky 9.8 in QEMU (T602-T604b).
- **Reperti:**

  | Reperto | Comando | Gravità |
  |---|---|---|
  | R06 | `rete-spegni` tace sulle VM che non spegne | minore |
  | R07 | `rete-avvia` riprende una VM salvata senza avvisare | minore |
  | R08 | `rete-nat` su una VM in pausa | minore |
  | R09 | `rete-distruggi` ignora `QUALI` | minore |
  | R11 | `istantanea_esiste` e `vm_esiste` confrontano nomi come regex | minore |
  | R17 | `rete-istantanea` fallita a metà, nessun rimedio stampato | minore |
  | R19 | VM in pausa in `rete-avvia` e `rete-spegni` | minore |

- **Funziona come promesso:**
  - `MAX_ACCESE`, `QUALI` e i guardiani di `rete-nat`;
  - `rete-pronto` con il rimedio stampato quando fallisce a metà;
  - il percorso dei file di `rete-guasto`;
  - le VM di partenza dopo `rete-distruggi`.
- **Note:**
  - `help` (riga 326) e il Makefile non dicono che `ripristina` legge `QUALI`.
  - Il messaggio d'uso della riga 210 dà come esempio `NOME=prima-di-01`, la
    lezione usa `inizio-01`.
  - Il `sleep 1` fisso in `cmd_distruggi` (riga 304) è il sospetto S-01: sul
    Mac, dopo `poweroff`, il lock della VM potrebbe durare di più (voce della
    checklist).
- **Giudizio:** ok con correzioni. R19 e R07 sono le prime da fare: toccano i
  due comandi che si usano a ogni sessione.

### `lab/networking/crea-banco.sh` (261 righe nuove)

- **Provato:**
  - lettura e shellcheck (T102);
  - le chiavi di `showvminfo` sul sorgente (T202);
  - `rete-crea` in 7 casi sul simulatore, 52/52 (T303);
  - il programma awk con `original-awk`, l'awk di macOS, 12/12 (T403b);
  - il banco creato in namespace coincide con la tabella del percorso (T501).
- **Reperti:**

  | Reperto | Che cosa | Gravità |
  |---|---|---|
  | R04 | regole NAT su una scheda diversa dalla 1: `rete-crea` muore e il rilancio pure | minore |
  | R05 | per Arch o Rocky mancanti suggerisce di installare Debian | minore |
  | R11 | `istantanea_esiste` e `vm_esiste` come regex | minore |
  | R16 | con un clone salvato la riga finale dice «spegnili» | minore |

- **Funziona come promesso:**
  - `svuota_dvd` corretto alla fonte;
  - il comando `hostonlynet modify` stampato funziona.
- **Giudizio:** ok con correzioni.

### `lab/networking/config.sh` (92 righe nuove)

- **Provato:**
  - lettura e shellcheck (T101);
  - il manuale per la rete di gestione e il suo DHCP (T205);
  - i valori usati dal banco in namespace (T501).
- **Reperti:**

  | Reperto | Che cosa | Gravità |
  |---|---|---|
  | R01 | `MAC_PREFISSO` non si sovrascrive, contro il commento della riga 7 | documentazione |
  | R02 | il DHCP di `gestione` attribuito a VirtualBox | documentazione |
  | R03 | il vincolo `/21` è degli host-only adapter, non delle network | documentazione |

- **Giudizio:** ok con correzioni, solo commenti. I valori sono giusti.

### `lab/networking/guasti/01.sh` (24 righe nuove)

- **Provato:**
  - lettura e shellcheck (T105);
  - eseguito sul simulatore (T308) e sul banco in namespace, nei due casi della
    lezione (T504, T505).
- **Reperti:** R10 (minore). Dettagli solo in `SPOILER-guasto-01.md`.
- **Funziona come promesso:** è idempotente, resta dopo lo spegnimento e
  `rete-ripristina` lo annulla.
- **Giudizio:** ok con correzioni.

### `lab/vm/lab.sh` (48 righe nuove)

- **Provato:**
  - lettura e shellcheck (T106);
  - le opzioni di `clonevm` e `snapshot take` sul sorgente (T205);
  - `lab-clona` sul simulatore, 11/11 (T310).
- **Reperti:**
  - R11, riga 137 (minore).
  - R18 (minore) riguarda `lab-distruggi`, che sta in `distruggi-lab.sh`,
    fuori dalla PR. Nasce dai cloni collegati che `cmd_clona` introduce.
- **Funziona come promesso:**
  - i messaggi d'errore di `cmd_clona`;
  - il rilancio;
  - la sorgente accesa, con e senza istantanea;
  - `ISTANTANEA` esplicita.
- **Giudizio:** ok con correzioni.

### `lab/vm/config.sh` (15 righe nuove)

- **Provato:** lettura (T106) e i tre casi di `VM_INDICATA` (T106, T404).
- **Reperti:** nessuno proprio. La riga 16 (`${VM:+si}`) è corretta; il buco di
  R20 sta nel Makefile, che passa `VM_INDICATA=si` anche con `VM` vuota.
- **Giudizio:** ok.

### `Makefile` (65 righe cambiate)

- **Provato:**
  - 11 target e help confrontati con `rete.sh help` (T107, T705);
  - `make rete-test` passa;
  - funzioni e ricette contro GNU Make 3.81, 17/17 (T403a);
  - cartella con spazi e variabili vuote, 15/15 (T404).
- **Reperti:** R20 (minore): `make lab-clona VM= SORGENTE=…` crea un clone
  `lab-test`. In T107 il Makefile era passato senza rilievi; il caso è emerso
  in T404.
- **Note:**
  - `MAX_ACCESE` arriva a `rete.sh` anche senza `export`.
  - L'help di `rete-ripristina` (riga 162) non dice che legge `QUALI`.
- **Giudizio:** ok con correzioni.

## I testi

### `studio/lezioni/networking/01-un-cavo.md` (421 righe nuove)

- **Provato:**
  - lettura passo per passo, termini, previsioni e fonti (T110-T112b);
  - passi 1-7 e i due casi del guasto sul banco del kit in namespace
    (T502-T505, T507);
  - passi 2-6, riavvio e attesa della rete sulla Rocky 9.8 in QEMU
    (T603-T604b);
  - link Obsidian (T701).
- **Reperti:**

  | Reperto | Che cosa | Gravità |
  |---|---|---|
  | R23 | righe 123 e 170: `enp0s9` non resta sempre in `connecting` | minore |
  | R22 | riga 210: `metric 102`, nello stato della lezione è 101 | documentazione |
  | R14 | riga 40: istantanea a nome fisso, al secondo giro il kit rifiuta | documentazione |
  | R21 | riga 421: link alla lezione 02, che non esiste | documentazione |
  | R15 | riga 403: `ip-neighbour(8)` due volte | documentazione |

  R13 è ritirato: la parola `Broadcast` della riga 260 compare davvero sulla
  Rocky.
- **Funziona come promesso:** topologia, MAC della «Verifica», stati dei vicini,
  ordine delle trame, i tre esiti del passo 7, sintomo e «Verifica» del guasto.
- **Note:**
  - Riga 170: il kernel scrive `e1000: enp0s9 NIC Link is Up 1000 Mbps Full
    Duplex, Flow Control: RX`. La lezione cita la riga senza la coda; un
    `grep` la trova lo stesso.
  - Se la Rocky è installata in italiano, `Wired connection 1` si chiama
    «Connessione via cavo 1» (`log/T601.log`, sezione D). Voce della
    checklist.
- **Giudizio:** ok con correzioni. R23 e R22 sono le prime: lo studente le
  incontra nella prima lezione e la lezione gli dice il contrario di ciò che
  vede.

### `studio/lezioni/networking/00-percorso.md` (249 righe nuove)

- **Provato:**
  - tabella delle schede sul sorgente (slot PCI 3/8/9/10), porte e indirizzi
    contro il kit (T108);
  - riferimenti al manuale 7.2.22 e RFC (T109, T206);
  - il banco creato dal kit in namespace (T501);
  - il riquadro di preparazione della Rocky su una 9.8 in QEMU (T602);
  - Arch e Debian non provati: il proxy rifiuta le immagini (T605, T606).
- **Reperti:**

  | Reperto | Che cosa | Gravità |
  |---|---|---|
  | R12 | `rete-nat` e `rete-distruggi` non documentati, nessuno smontaggio | documentazione |
  | R18 | nessun avviso di non distruggere le VM di partenza | minore |
  | R21 | righe 151-163: dodici link a lezioni che non esistono | documentazione |
  | R02 | riga 136: il DHCP di `gestione` attribuito a VirtualBox | documentazione |

- **Note:**
  - Riga 155: il link a `nss-utenti` ha l'alias «Le fonti degli utenti»,
    diverso dal titolo della nota.
  - Riga 138: «partendo da una 9.9 `dnf` installa solo i pacchetti nuovi». Da
    una 9.8 aggiorna anche `nftables` e `python3-nftables`
    (`log/T602.log`, riga 27). Il resto della riga è confermato sulla 9.8,
    compreso «dopo un riavvio vince `gestione`» (T604a).
- **Giudizio:** ok con correzioni.

### `.claude/rules/networking.md` (43 righe nuove)

- **Provato:** lettura contro `CLAUDE.md` e contro la lezione 01 (T703).
- **Reperti:** nessuno. Non contraddice `CLAUDE.md`, e la lezione 01 la
  rispetta: niente riparazione del guasto nel testo.
- **Giudizio:** ok.

### `CLAUDE.md` (1 riga cambiata)

- **Provato:** lettura (T703). La riga aggiunta rimanda a
  `.claude/rules/networking.md` per le lezioni di networking.
- **Giudizio:** ok.

### `README.md` (1 riga aggiunta)

- **Provato:** lettura (T703).
- **Nota:** la riga di `lab/networking/` parla di «comandi `make rete-*`» ma
  non nomina `make rete-test`, che esiste (`Makefile:59`).
- **Giudizio:** ok.

### `studio/11-networking/mappa-networking.md`, `studio/00-home.md`, `studio/glossario.md`

- **Provato:** link e alias (T701, T702); voci del glossario contro i riquadri
  della lezione 01 (T702).
- **Reperti:** nessuno. Area 11 coerente; le voci del glossario dicono le
  stesse cose della lezione.
- **Giudizio:** ok.

### 28 lezioni di `studio/lezioni/scripting/` e `laboratorio-port-scanner.md`

- **Provato:** il diff riga per riga (T704) e la risoluzione dei link (T701).
- **Reperti:** nessuno. Le 29 righe cambiate sono tutte e sole
  `[[00-percorso` → `[[scripting/00-percorso`; nessun link nudo rimasto.
- **Giudizio:** ok.
