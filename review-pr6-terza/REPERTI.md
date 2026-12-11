# REPERTI — terza review della PR 6

Testa recensita: `6502079`. I numeri di riga sono quelli di `6502079`.
Livelli di prova: 1 lettura; 2 sorgente o manuale di VirtualBox 7.2.22;
3 simulatore; 4 network namespace; 5 QEMU.

## T01 — [minore] Con `main` attuale, il messaggio per `lab-arch` mancante rimanda a un laboratorio che non la usa più (riapre in parte R05)

- **Dove:** `lab/networking/crea-banco.sh:51-55`.
- **Livello:** 3 (simulatore) e 1 (lettura di `main`).
- **Prova:** `log/T101.log`, sez. D. Con `lab-arch` tolta, `make rete-crea` stampa:

  ```
  Manca la VM di partenza 'lab-arch'.
    è una VM del laboratorio port scanner (studio/lezioni/laboratorio-port-scanner.md)
  ```

  Alla base della PR (`ce0e565`) il laboratorio port scanner usava `lab-rocky` e
  `lab-arch`. Su `main` attuale (`a0395d5`, commit `205b482` e `181dc04`) usa
  `lab-rocky` e una Debian minimal, attraverso i cloni `rock_clone` e `deb_clone`
  («Il target è una Debian minimal su richiesta del tutor, al posto di `lab-arch`»).
  `lab-arch` nasce in `studio/lezioni/laboratorio-installazione-arch.md:56`,
  `lab-rocky` in `laboratorio-installazione-rocky.md`.
- **Smentita tentata:** il messaggio è giusto alla base della PR, e il merge di
  prova è pulito (`log/T002.log`). Ma il merge porta in `main` il testo nuovo
  del port scanner insieme al kit: dopo il merge il rimando è sbagliato.
- **Effetto:** chi ha perso `lab-arch` apre il port scanner e non trova come
  crearla. R05 è corretto nella sostanza (niente più Debian per Arch), ma il
  rimando va aggiornato.
- **Proposta:** rimandare al laboratorio d'installazione, per VM:

  ```diff
  -      echo "  è una VM del laboratorio port scanner (studio/lezioni/laboratorio-port-scanner.md)" >&2
  +      case "$base" in
  +        "$CLIENT_BASE") echo "  si crea con studio/lezioni/laboratorio-installazione-arch.md" >&2 ;;
  +        "$SERVER_BASE") echo "  si crea con studio/lezioni/laboratorio-installazione-rocky.md" >&2 ;;
  +      esac
  ```

  Alternativa: rimandare alla tabella del banco in `00-percorso.md` (righe 18-22),
  che dice da quale VM nasce ogni clone. Scelgo i laboratori: sono il punto in
  cui la VM si crea davvero.

## T02 — [importante] Regressione: con la correzione di R09, `rete-distruggi` cancella anche VM che non sono del banco

- **Dove:** `lab/networking/rete.sh:335-350` (`cmd_distruggi`), con `scegli`
  (`rete.sh:40-56`), che controlla solo che la VM esista. Riapre R09 della
  seconda review: la correzione è giusta per le VM del banco, non ai bordi.
- **Livello:** 3 (simulatore), più il sorgente per l'errore del disco con figli
  (R18 della seconda review).
- **Prova:** `banco/prova-terza.sh`, sez. A; uscite in `log/T102.log`, sez. C.
  Banco creato, più `rock_clone` (clone completo di `lab-rocky`, come nel
  laboratorio port scanner di `main`):

  ```
  $ echo y | QUALI=rock_clone make rete-distruggi
  rock_clone eliminata.                                  (6502079)
  $ echo y | QUALI=lab-arch make rete-distruggi
  VBoxManage: error: Cannot close medium '.../lab-arch-base.vdi' because it has 1 child media
  make: *** [Makefile:169: rete-distruggi] Error 1
  $ make rete-crea
  Manca la VM di partenza 'lab-arch'.
  ```

  Su `7e01a60` gli stessi comandi cancellano solo i cloni del banco: `QUALI` è
  ignorata, `rock_clone` e `lab-arch` restano (A1-A3 ok).
- **Smentita tentata:** la domanda `[y/N]` stampa i nomi, e con `n` non si
  cancella niente (A4 ok). Ma il nome sbagliato è quello che l'utente ha
  scritto: `lab-arch` per `net-arch` è un errore di una parola, e la domanda
  glielo ripete. `rete-nat` ha già il controllo che manca qui
  (`rete.sh:194-198`, «Solo le VM del banco: un nome sbagliato non deve
  toccare altre VM»), e il commento di testa di `cmd_distruggi` promette che
  le VM di partenza restano.
- **Effetto:** `make rete-distruggi` diventa il comando più distruttivo del
  kit verso VM che non gli appartengono. Con una VM qualsiasi la cancella con
  i dischi. Con una VM di partenza la deregistra e si ferma sul disco con
  figli: è lo stato di R18, da cui `rete-crea` non riparte.
- **Proposta:** in `cmd_distruggi`, dopo `scegli`, lo stesso controllo di
  `cmd_nat` per ogni VM scelta:

  ```diff
  -  if [[ -n "$QUALI" ]]; then scegli; else scelte=("${BANCO[@]}"); fi
  +  if [[ -n "$QUALI" ]]; then
  +    scegli
  +    for v in "${scelte[@]}"; do
  +      if [[ " ${BANCO[*]} " != *" $v "* ]]; then
  +        echo "'$v' non è una VM del banco: ${BANCO[*]}" >&2
  +        return 1
  +      fi
  +    done
  +  else
  +    scelte=("${BANCO[@]}")
  +  fi
  ```

  Collaudata su una copia: `banco/proposte.diff`, `log/T108.log`.
  Alternativa: togliere `QUALI` da `distruggi` e tornare a «tutto il banco».
  R09 resterebbe aperto. Scelgo il controllo: tiene la correzione e chiude il
  bordo.

## T03 — [minore] `rete-spegni` dice «riprova fra qualche secondo» a una VM in `gurumeditation`, che non si spegne da sola né con il pulsante ACPI

- **Dove:** `lab/networking/rete.sh:177-179` (ramo `*` di `cmd_spegni`, nuovo
  in `da9f32e`), con `tutte_spente` (`rete.sh:82-83`), che rimanda a
  `rete-spegni`.
- **Livello:** 2 (sorgente) e 3 (simulatore).
- **Prova:** `banco/prova-stuck.sh`, `log/T102.log` sez. D. Con `net-arch` in
  `gurumeditation`:

  ```
  $ QUALI=net-arch make rete-spegni
  'net-arch' è 'gurumeditation': riprova fra qualche secondo, poi controlla con make rete-stato
  $ QUALI=net-arch make rete-ripristina
  'net-arch' è 'gurumeditation': prima make rete-spegni, poi controlla con make rete-stato
  ```

  Nel sorgente `Console::powerButton` vuole `Running`, `Teleporting` o
  `LiveSnapshotting` (`src-client/ConsoleImpl.cpp`, `powerButton`), mentre
  `Console::powerDown` accetta anche `Stuck` (`ConsoleImpl.cpp:2333-2335` del
  sorgente estratto). `gurumeditation` è il nome breve di `Stuck`.
- **Smentita tentata:** su `7e01a60` `rete-spegni` taceva (R06): il messaggio è
  un passo avanti. Ma il consiglio non cambia lo stato, e i due comandi si
  rimandano l'uno all'altro.
- **Effetto:** dopo un crash della VM (raro), lo studente gira fra
  `rete-spegni` e `rete-ripristina` senza uscita.
- **Proposta:** un ramo apposta in `cmd_spegni`:

  ```diff
  +      gurumeditation)
  +        echo "'$v' è bloccata (gurumeditation): spegnila con VBoxManage controlvm $v poweroff" >&2
  +        rc=1 ;;
  ```

  Alternativa: fare direttamente `controlvm poweroff`. La scarto: `rete-spegni`
  promette uno spegnimento ordinato, e lo studente deve sapere che quella VM è
  stata spenta di colpo.

## T04 — [documentazione] Il commento di `QUALI` in `config.sh` non nomina `distruggi`, che ora la legge

- **Dove:** `lab/networking/config.sh:87-88`.
- **Livello:** 1 (lettura).
- **Prova:** `log/T104.log`, sez. F. Il commit `9254a06` aggiunge «(QUALI come
  sopra)» all'help di `rete-ripristina` e `rete-distruggi` (`Makefile:162`,
  `:168`; `rete.sh:367`, `:369`), ma il commento resta «vuoto = tutte quelle
  del banco (avvia, spegni, istantanea, ripristina)».
- **Effetto:** chi legge `config.sh` per sapere quali comandi agiscono su
  `QUALI` non trova il più distruttivo. Si somma a T02.
- **Proposta:** `# VM su cui agire; vuoto = tutte quelle del banco (avvia,
  spegni, istantanea, ripristina, distruggi). Solo VM del banco.` La seconda
  frase vale se si accetta la proposta di T02.
