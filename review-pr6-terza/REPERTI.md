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
  cancella niente (A4 ok, provato su `net-arch`: con la
  proposta `rock_clone` è rifiutata prima della domanda). Ma il nome sbagliato è quello che l'utente ha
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

## T05 — [documentazione] Con `main` attuale, il percorso descrive il port scanner di prima

- **Dove:** `studio/lezioni/networking/00-percorso.md:175` (riga 8 della mappa),
  e in forma più lieve `:92` e `:106`.
- **Livello:** 1 (lettura del merge di prova).
- **Prova:** `log/T105a.log`, sez. F. La riga 175 dà al port scanner la
  topologia «la sua: `lab-rocky` e `lab-arch` su `labnet`». Su `main` il
  laboratorio usa i cloni `rock_clone` e `deb_clone`, di `lab-rocky` e
  `lab-debian`, su una NAT Network `labnet` (`laboratorio-port-scanner.md:88`,
  `:96-97`, `:314`). Le righe 92 e 106 spiegano che `10-labnet.network` e il
  profilo `labnet` «vengono dal port scanner»: con i cloni, le VM di partenza
  non li hanno più.
- **Smentita tentata:** i comandi della preparazione reggono lo stesso:
  `rm -f` non fallisce, e la riga 106 dice già che un `nmcli` senza profilo va
  bene. Il merge è pulito. Il difetto è solo nel testo, e nasce da `main`, non
  dai commit della PR.
- **Effetto:** la mappa presenta come parte del percorso una topologia che lo
  studente non ha. Chi segue il rimando cerca `lab-arch` nel port scanner (si
  somma a T01).
- **Proposta:** riga 175: «la sua: `rock_clone` e `deb_clone` su `labnet`»;
  righe 92 e 106: «se c'è, viene da una versione precedente del port scanner».
  Alternativa: lasciare il testo e aggiornarlo dopo il merge, con T01. Scelgo
  di correggere prima del merge: sono tre righe.

## T06 — [documentazione] Il secondo giro della lezione 01 non torna allo stato di partenza (R14 incompleto)

- **Dove:** `studio/lezioni/networking/01-un-cavo.md:44`, con lo «Stato di
  partenza» di `:33` (l'istantanea `pronto`).
- **Livello:** 3 (simulatore).
- **Prova:** `banco/prova-testi.sh`, `log/T105a.log` sez. B e D. Dopo un primo
  giro (qui: cavo NAT di `net-arch` riattaccato), la riga «Prima di
  cominciare» rifiuta e stampa i `delete`. Seguendo «toglila e rilancia», la
  nuova `inizio-01` nasce dallo stato attuale: cavo NAT `on`, mentre in `pronto`
  è `off`. «Salta la riga e riparti da quella vecchia» non dice con quale
  comando. Con `make rete-ripristina` prima (torna a `pronto`) lo stato è
  quello giusto.
- **Smentita tentata:** al primo giro lo stato attuale è `pronto` (lo lascia
  `rete-pronto`), e il problema non c'è. Al secondo giro la lezione 01 è già
  stata fatta, quindi lo stato attuale contiene almeno gli indirizzi del passo
  4 (`01-un-cavo.md:375`, «restano: la lezione 02 parte da qui»).
- **Effetto:** chi rifà la lezione e sceglie «toglila e rilancia» parte con gli
  indirizzi di `lan` già messi: il passo 4 e la previsione del passo 5 non
  mostrano più ciò che la lezione descrive.
- **Proposta:** «Se `inizio-01` c'è già da un giro precedente, `rete-istantanea`
  la rifiuta: salta la riga e torna a quella con
  `QUALI="net-arch net-rocky" NOME=inizio-01 make rete-ripristina`, a VM
  spente.» Alternativa: `make rete-ripristina` (torna a `pronto`) prima della
  riga, poi togliere e rifare `inizio-01`. Più comandi per lo stesso stato:
  scelgo la prima.

## T07 — [minore] `rete-distruggi` si affida a un secondo fisso fra lo spegnimento e la cancellazione, ma VirtualBox sblocca la VM in modo asincrono (chiude il sospetto S-01)

- **Dove:** `lab/networking/rete.sh:344-346`.
- **Livello:** 2 (sorgente) per la corsa; 3 (simulatore) per l'effetto e la proposta.
- **Prova:** `log/T302.log`.
  - `controlvm poweroff` aspetta solo il progress di `Console::PowerDown`
    (`VBoxManageControlVM.cpp:598-605`). Il progress si completa in
    `EndPoweringDown`, alla fine del thread di spegnimento (`ConsoleImpl.cpp`,
    `i_powerDownThreadTask`).
  - Lo sblocco lo fa il processo della VM: `VBoxHeadless` riceve l'evento di
    stato (`VBoxHeadless.cpp:222-228`), esce dal ciclo, toglie tre listener e
    solo dopo chiama `UnlockMachine` (`:1607-1651`). Lo stato `Unlocked` arriva
    in `SessionMachine::uninit` (`MachineImpl.cpp:12917`).
  - `Machine::unregister` rifiuta finché lo stato non è `Unlocked`
    (`MachineImpl.cpp:4695-4698`).

  Sul simulatore, con lo sblocco 3 secondi dopo lo spegnimento
  (`banco/prova-s01.sh`):

  ```
  VBoxManage: error: Cannot unregister the machine 'net-debian' while it is locked
  make: *** [Makefile:169: rete-distruggi] Error 1
  ```
- **Smentita tentata:** di solito lo sblocco segue di poco lo spegnimento, e un
  secondo basta. Ma nessuna riga del sorgente lo garantisce, e la durata sul
  Mac (8 GB, tre VM) non si misura qui: resta in `CHECKLIST-MAC.md`. Se il
  secondo non basta, il banco resta a metà e un rilancio finisce il lavoro
  (lo dice già la seconda review, T309): il danno è piccolo.
- **Effetto:** `make rete-distruggi` può fermarsi a metà con l'errore di
  VirtualBox, senza dire che basta rilanciare.
- **Proposta:** aspettare lo sblocco invece di un tempo fisso.
  `showvminfo --machinereadable` stampa `SessionName` solo finché la sessione
  è aperta (`VBoxManageInfo.cpp:2461-2468`):

  ```bash
  attendi_sblocco() {
    local secondi=0 info
    while (( secondi < 10 )); do
      info="$(VBoxManage showvminfo "$1" --machinereadable)"
      grep -q '^SessionName=' <<< "$info" || return 0
      sleep 1
      secondi=$(( secondi + 1 ))
    done
    echo "'$1' è ancora in uso dopo 10 secondi: rilancia make rete-distruggi" >&2
    return 1
  }
  ```

  e `attendi_sblocco "$v"` al posto di `sleep 1`. Collaudata sul simulatore
  (sblocco dopo 0, 3 e 12 secondi: `log/T302.log`, sez. D). Alternativa:
  ritentare `unregistervm` più volte. La scarto: un `unregistervm --delete`
  fallito per un altro motivo (R18) lascerebbe la VM deregistrata, e il
  tentativo dopo fallirebbe con un errore diverso.
