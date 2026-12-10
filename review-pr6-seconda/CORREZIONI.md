# Correzioni proposte per la PR 6

Ogni voce rimanda al reperto in `REPERTI.md`, dove ci sono la prova e
l'effetto. Qui c'è solo cosa cambiare, il testo o il diff, e l'alternativa
scartata. Il codice della PR non è stato toccato: i diff collaudati stanno in
`banco/proposta-*`, applicati a una copia.

Nessun reperto è bloccante o importante. L'ordine dentro ogni file va dal
difetto che si incontra più facilmente a quello più raro.

## Ordine consigliato

1. **Prima della lezione 01:** R22, R23, R14 (testo della lezione che lo
   studente legge subito) e R21 (link che creano note vuote).
2. **Kit, comandi di tutti i giorni:** R19 con R06 e R07 (`rete-avvia` e
   `rete-spegni`), R08, R09.
3. **Kit, casi rari:** R04, R11, R16, R17, R20, R05, R10.
4. **Documentazione e commenti:** R12, R18, R01, R02, R03, R15.

---

## `lab/networking/rete.sh`

### R19, R06 — `paused` e VM non spente in `rete-avvia` e `rete-spegni`

Diff completo e collaudato: `banco/proposta-r19.diff`.

- In `cmd_avvia` (righe 116-139) una VM in pausa si riprende con
  `VBoxManage controlvm <vm> resume` e non entra fra quelle da accendere.
- In `cmd_spegni` (righe 144-153) si riprende e poi si preme il pulsante ACPI.

```bash
    case "$(stato_vm "$v")" in
      running)
        VBoxManage controlvm "$v" acpipowerbutton
        echo "$v: spegnimento chiesto" ;;
      paused)
        # In pausa il sistema della VM non vede il pulsante: prima riprenderla
        VBoxManage controlvm "$v" resume
        VBoxManage controlvm "$v" acpipowerbutton
        echo "$v: era in pausa, ripresa e spegnimento chiesto" ;;
    esac
```

Da R06 resta una parte: per gli altri stati, `cmd_spegni` aggiunge un ramo
`*)` che stampa lo stato (come `tutte_spente`, riga 80) o `avviso_salvata` per
una VM salvata, e la funzione esce con 1 se una VM è rimasta accesa o salvata.

**Scartato:** rifiutare la VM in pausa con un messaggio. È più semplice, ma
lascia allo studente un lavoro che il kit sa fare.

### R07 — `rete-avvia` riprende una VM salvata in silenzio

Nel `case` di R19, dentro il ciclo delle righe 119-121, un ramo in più prima
di `*)`:

```bash
      saved|aborted-saved)
        avviso_salvata "$v" ;;
```

Sono gli stati che la funzione `salvata` (riga 58) riconosce. La VM resta
spenta e l'avviso dice come scartare lo stato.

E il messaggio della riga 138 si stampa solo per le VM partite da `poweroff` o
`aborted`.

**Scartato:** riprenderla con un avviso. Il percorso (`00-percorso.md:132`)
insegna che il kit rifiuta una VM salvata; `rete-avvia` deve fare lo stesso.
Chi vuole riprenderla usa VirtualBox.

### R08 — `rete-nat` su una VM in pausa

Righe 173-178:

```diff
-  if [[ "$(stato_vm "$NODO")" == "running" ]]; then
+  stato="$(stato_vm "$NODO")"
+  if [[ "$stato" == "running" || "$stato" == "paused" ]]; then
```

`stato` va dichiarata `local` in testa alla funzione. Gli altri stati online
(`starting`, `stopping`, `saving`) sono passeggeri: per quelli basta il
messaggio di VirtualBox.

### R09 — `rete-distruggi` ignora `QUALI`

Righe 297-309 (`scegli` si chiama prima della domanda): far passare `cmd_distruggi` da `scegli` e lavorare su
`"${scelte[@]}"` invece che su `"${BANCO[@]}"`, anche nella domanda di
conferma:

```diff
 cmd_distruggi() {
   local v ans
-  read -r -p "Cancellare ${BANCO[*]} e i loro dischi? [y/N] " ans
+  scegli
+  read -r -p "Cancellare ${scelte[*]} e i loro dischi? [y/N] " ans
   [[ "$ans" == "y" || "$ans" == "Y" ]] || { echo "Annullato."; return 0; }
-  for v in "${BANCO[@]}"; do
+  for v in "${scelte[@]}"; do
```

**Scartato:** rifiutare un `QUALI` non vuoto. È più sicuro da leggere, ma
contraddice l'help, che promette `QUALI` per tutti i comandi.

### R11 — nomi di istantanee e di VM confrontati come espressioni regolari

Una funzione al posto dei tre `grep -q` sulle istantanee:

```bash
istantanea_esiste() {
  local nomi
  nomi="$(VBoxManage snapshot "$1" list --machinereadable 2>/dev/null \
          | sed -n 's/^SnapshotName\(-[0-9]*\)*="\(.*\)"$/\2/p' || true)"
  grep -Fqx -- "$2" <<< "$nomi"
}
```

La lista va prima in una variabile: un `grep -q` in fondo alla pipe la
chiuderebbe presto e, con `pipefail`, farebbe fallire `VBoxManage` (il
commento di `cmd_clona`, righe 131-133, lo spiega già).

Lo stesso per i nomi delle VM, in `vm_esiste` (`rete.sh:12-16`,
`crea-banco.sh:17-21`): estrarre i nomi con `cut -d'"' -f2` e confrontarli
con `grep -Fqx --`.

**Scartato:** scrivere nel percorso quali caratteri non usare. Costa meno, ma
il kit continuerebbe a dire cose false.

### R17 — `rete-istantanea` fallita a metà

`nome_libero` stampa i comandi per rimediare, come fa `cmd_pronto`. Testo
completo in `banco/proposta-r17.sh`:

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

`${#con[@]}` su un array vuoto con `set -u` è il sospetto S-02: va provato
sul bash 3.2 del Mac (voce della checklist) prima di adottare la funzione.

**Scartato:** disfare da sé, in `fai_istantanea`, le istantanee già fatte.
Cancella senza chiedere e allunga il codice più delicato del kit.

---

## `lab/networking/crea-banco.sh`

### R04 — regole NAT su una scheda diversa dalla 1

Righe 188-193:

```diff
-    VBoxManage modifyvm "$vm" --natpf1 delete "$regola" < /dev/null
+    VBoxManage modifyvm "$vm" --natpf1 delete "$regola" < /dev/null || true
```

Se la regola non era sulla scheda 1, non c'era niente da cancellare lì.

**Scartato:** leggere `nic1` e cancellare le regole scheda per scheda.
Più preciso, ma più codice per un caso ancora più raro.

### R16 — riga finale con un clone salvato

Riga 257:

```bash
echo "Alcuni cloni non sono stati toccati: fai quello che è scritto sopra per ciascuno e rilancia." >&2
```

**Scartato:** due messaggi distinti per accesi e salvati. Ripeterebbero ciò
che `spento` ha già detto per ogni clone.

### R05 — suggerimento Debian per una VM Arch o Rocky mancante

Righe 45-54: il suggerimento va dentro il ciclo, per la VM che manca davvero.
Per `deb-base`: `echo "  si installa con: VM=$base make lab-crea" >&2`. Per
`lab-arch` e `lab-rocky`: rimandare al passo di `00-percorso.md` che dice da
dove vengono.

### R11 — `vm_esiste`

Vedi R11 sopra: righe 17-21, stessa correzione.

---

## `lab/networking/config.sh`

### R01 — `MAC_PREFISSO`

Riga 77:

```diff
-MAC_PREFISSO="080027"
+MAC_PREFISSO="${MAC_PREFISSO:-080027}"
```

**Alternativa equivalente:** lasciare la riga e correggere il commento della
riga 7, dicendo che il prefisso è fisso perché è il blocco OUI di VirtualBox.

### R02 — chi dà il DHCP sulla rete di gestione

Righe 56-62: «il servizio DHCP del framework `vmnet` di macOS dà gli altri,
fino al più alto compreso; l'intervallo si cambia solo con
`hostonlynet modify`, non con `VBoxManage dhcpserver`».

### R03 — il vincolo `192.168.56.0/21`

Righe 61-62: attribuire il vincolo agli host-only *adapter*. Il banco resta
nel `/21` per abitudine, non perché `hostonlynet` lo imponga. Il modo più
breve è rimandare a «Da verificare» di `00-percorso.md`.

---

## `lab/networking/guasti/01.sh`

### R10 — controlli prima di agire

I dettagli stanno solo in `SPOILER-guasto-01.md`, sezione 5, perché
descriverli rivelerebbe il guasto. In sintesi neutra: un controllo con il
messaggio del kit, che parli del «banco», e lo stesso trattamento di `paused`
di R08.

---

## `Makefile`

### R20 — `VM` vuota in `lab-clona`

Riga 92. Diff collaudato: `banco/proposta-r20.diff`.

```make
lab-clona:  ## Clone collegato: VM=<nuova> SORGENTE=<vm> [ISTANTANEA=<nome>]
	@VM_INDICATA=$(if $(and $(filter command% environment%,$(origin VM)),$(strip $(VM))),si,no) $(SCRIPTS)/lab.sh clona
```

`$(and …)` esiste da GNU Make 3.81, la versione del Mac.

**Scartato:** rifiutare `VM=lab-test` in `cmd_clona`. Vieterebbe un clone
chiamato così di proposito e lascerebbe `VM_INDICATA` a dire una cosa falsa.

---

## `studio/lezioni/networking/01-un-cavo.md`

### R22 — `metric 102` (riga 210)

> Sulla Rocky la riga di `192.168.10.0/24` finisce con `metric` e un numero,
> 101 se hai seguito il percorso: NetworkManager dà a ogni scheda Ethernet
> attiva un numero diverso, da 100 in su.

**Scartato:** solo «finisce con `metric` e un numero». Non spiega la
differenza con la Arch, che è ciò che la previsione chiede.

### R23 — lo stato di `enp0s9` (righe 123 e 170)

> Sulla Rocky, `nmcli device` mostra `enp0s9` in
> `connecting (getting IP configuration)` con il profilo `Wired connection 1`,
> oppure `disconnected` senza profilo: NetworkManager chiede un indirizzo in
> DHCP su `lan`, dove nessuno lo dà; dopo quattro tentativi di circa 45
> secondi smette per cinque minuti, poi riprova. Il passo 4 cambia le cose.

Se la Rocky è in italiano, il profilo si chiama «Connessione via cavo 1»
(`log/T601.log`, sezione D): vale la pena dirlo, o dare il comando con
`LC_ALL=C`.

**Scartato:** disattivare il profilo automatico nella preparazione. Toglierebbe
il «degraded» che il percorso spiega e ciò che il passo 3 fa osservare.

### R14 — l'istantanea `inizio-01` al secondo giro (riga 40)

Nel riquadro «Prima di cominciare»:

> Se `inizio-01` c'è già da un giro precedente, salta questo comando: va bene
> quella. Per rifarla da zero, prima
> `VBoxManage snapshot net-arch delete inizio-01` e lo stesso su `net-rocky`.

**Scartato:** un comando `rete-cancella-istantanea` nel kit. Allarga il kit
mentre due comandi non sono ancora documentati (R12).

### R21 — link alla lezione 02 (riga 421)

«Lezione 02 — Indirizzi e maschere» come testo semplice, senza `[[ ]]`.

### R15 — `ip-neighbour(8)` due volte (riga 403)

Togliere la prima occorrenza, o mettere al suo posto la pagina che doveva
esserci.

---

## `studio/lezioni/networking/00-percorso.md`

### R21 — mappa con dodici lezioni future (righe 151-163)

I titoli delle lezioni 02-13 come testo semplice; il link si aggiunge quando la
lezione nasce.

**Scartato:** link con il percorso completo
(`[[networking/02-indirizzi-maschere|…]]`). Non è ambiguo, ma un clic crea
comunque una nota vuota.

### R12 — `rete-nat`, `rete-distruggi` e lo smontaggio

1. Vicino alla riga 48: `NODO=net-arch CAVO=on make rete-nat` per riattaccare
   il cavo NAT e `CAVO=off` per staccarlo; a VM accesa il cambio è immediato.
2. Una sezione «Smontare il banco» in fondo:
   `make rete-distruggi`, poi `VBoxManage snapshot <vm> delete base-rete`
   sulle tre VM di partenza, poi
   `VBoxManage hostonlynet remove --name=gestione`. Con il perché dell'ordine:
   finché esiste un clone collegato, l'istantanea da cui nasce non si tocca.

### R18 — non distruggere le VM di partenza (passo 2 di «Preparare le macchine»)

> I cloni sono collegati: dipendono dall'istantanea `base-rete` delle VM di
> partenza. Finché il banco esiste non distruggere `lab-arch`, `lab-rocky` e
> `deb-base`, e non toglierne `base-rete`: prima `make rete-distruggi`.

**Scartato per ora:** un controllo in `distruggi-lab.sh`. Il file è fuori dalla
PR, e trovare i cloni di una VM con `VBoxManage` non è banale.

### R02 — riga 136

«il DHCP della rete `gestione`», senza attribuirlo a VirtualBox.
