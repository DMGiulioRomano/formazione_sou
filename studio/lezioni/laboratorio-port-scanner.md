---
tags:
  - lezione
  - laboratorio
  - scripting
aliases:
  - Laboratorio — Port scanner con nc
---
# Laboratorio — Port scanner con `nc`

Preparazione all'esercizio PORTSCANNER del tutor: due VM che si vedono in rete e uno script Bash che dice quali porte TCP dell'altra sono in ascolto. Riferimenti: [[ss-porte|Leggere ss]], [[ip-addr|Leggere ip addr]], [[nat-port-forwarding|NAT e port forwarding]], [[condizioni-modelli|Condizioni, modelli e trappole]], `man nc`.

**Come si lavora.** I passi da 0 a 2 sono laboratorio e seguono la Modalità lezione: prima la domanda, poi i comandi nel riquadro chiuso. Dal passo 3 lo script è un esercizio da consegnare: qui ci sono solo esperimenti, indizi e prove, non la soluzione. Lo script e il resoconto vanno in `esercizi/track-extra/bash/9/`, partendo da `esercizi/TEMPLATE.md`.

## La consegna

> PORTSCANNER: Supponiamo di avere 2 VM sul vostro laptop che riescano a "vedersi" lato rete. Scrivere uno script Bash che si comporti come un "port scanner" per capire quali porte TCP sono in ascolto sull'altra VM. E' richiesto di farlo tramite un ciclo che invochi il comando nc (NetCat) e non usando l'apposita feature di tale comando. E' inoltre gradita la customizzazione dell'ip/host target e del range di porte da linea di comando tramite argomenti e relativa sanificazione dell'input.

> [!info] Il contesto
> **Lo scenario.** Un sistemista prende in carico un server, o ha appena chiuso un servizio che non serviva. Vuole sapere cosa è raggiungibile dalla rete, guardando da un'altra macchina: ciò che il server dice di sé non basta.
> - **Port scanner** (inglese *to scan*, «passare in rassegna»): un programma che prova le porte di una macchina una per una e annota quali rispondono. Il più noto è `nmap` (*network mapper*).
> - **In ascolto** (*listening*): un programma ha chiesto al kernel di ricevere le connessioni dirette a una certa porta.
> - **Target** (inglese, «bersaglio»): la macchina esaminata.
> - **Sanificazione dell'input**: controllare ciò che arriva dall'esterno prima di usarlo.
>
> **Perché conta.** Una porta aperta per dimenticanza è una via d'ingresso. Per lo stesso motivo una scansione può essere presa per un attacco: si fa solo su macchine proprie o con un'autorizzazione.

## La mappa

| # | Passo | Stato |
|---|---|---|
| 0 | La Debian minimal | ✅ |
| 1 | Due VM che si vedono | ✅ |
| 2 | La verità di riferimento: cosa ascolta il target | ✅ |
| 3 | Una porta alla volta, a mano | ✅ |
| 4 | Una porta, in uno script che torna sempre | ✅ |
| 5 | Il ciclo | ✅ |
| 6 | Gli argomenti e la sanificazione | ✅ |
| 7 | Chi non risponde | ✅ |
| 8 | Le prove e la consegna | ⏳ |
| 9 | Extra: il firewall in mezzo | ✅ |

---

## 0. La Debian minimal

Il tutor chiede come target una Debian minimal: `lab-rocky` farà la scansione, `lab-debian` sarà il target. *Minimal* vuol dire senza ambiente grafico e con il minimo di servizi: il solo server SSH, per entrarci dal Mac.

**Domanda.** Perché per un target di scansione conviene una macchina con meno servizi possibile?

> [!example]- Sul Mac: ISO, verifica e VM
> La ISO *netinst* (amd64) e i file `SHA512SUMS` e `SHA512SUMS.sign` si scaricano da `https://www.debian.org/CD/netinst/`, in `~/Downloads`.
>
> ```sh
> cd ~/Downloads
> grep netinst SHA512SUMS
> shasum -a 512 debian-13.*-amd64-netinst.iso
> ```
>
> Le due somme devono coincidere. La firma di `SHA512SUMS` si verifica come per Arch, con `gpg --verify` e le chiavi da `https://www.debian.org/CD/verify`.
>
> ```sh
> cd ~/github/DMGiulioRomano/formazione_sou
> make doctor ISO=<nome della ISO scaricata>
> make lab-crea VM=lab-debian ISO=<nome della ISO scaricata>
> VM=lab-debian make start
> ```
>
> `ISO` serve solo se il nome è diverso dal default in `lab/vm/config.sh`.

**Scelte nell'installer.** Nome host `lab-debian`; utente `remoto`; partizionamento guidato, disco intero. In *Selezione del software* (`tasksel`) lascia solo **SSH server**: togli l'ambiente desktop e le *utilità di sistema standard*.

> [!example]- Dopo il primo avvio: SSH dal Mac
> `lab-rocky` usa la 2222 del Mac e `lab-arch` la 2223: per la Debian la 2224. A VM accesa:
>
> ```sh
> VBoxManage controlvm lab-debian natpf1 "ssh,tcp,127.0.0.1,2224,,22"
> ssh-copy-id -p 2224 remoto@127.0.0.1
> ssh -p 2224 remoto@127.0.0.1
> ```

**Verifica.** Entri dal Mac con la chiave; nella VM, `systemctl list-units --type=service --state=running` mostra pochi servizi.

---

## 1. Due VM che si vedono

`rock_clone` farà la scansione, `deb_clone` sarà il target: sono i cloni di `lab-rocky` e `lab-debian` (passo 0), così gli originali restano puliti. Oggi hanno una sola scheda ciascuna, in NAT, e tutte e due hanno l'indirizzo `10.0.2.15`.

**Domanda.** Dalla Rocky, a chi arriva una connessione verso `10.0.2.15`? Perché l'inoltro di porta che usi dal Mac non basta per far parlare le due VM fra loro?

**Cosa serve.** Una rete comune. Scelta: una **NAT Network** `labnet` al posto della NAT privata sulla scheda 1. Le VM si vedono, hanno internet e ricevono l'indirizzo dal DHCP; gli inoltri per `ssh` stanno sulla rete, non sulla VM. L'alternativa scartata era una seconda scheda in rete interna (`intnet`), con gli indirizzi scritti a mano.

| VM | Scheda 1 | Indirizzo (DHCP) | `ssh` dal Mac |
|---|---|---|---|
| `rock_clone` | NAT Network `labnet` | `192.168.77.3` | porta 2225 |
| `deb_clone` | NAT Network `labnet` | `192.168.77.4` | porta 2226 |

> [!example]- Comandi sul Mac
> ```sh
> VBoxManage natnetwork add --netname labnet --network "192.168.77.0/24" --enable --dhcp on
> for v in rock_clone deb_clone; do          # a VM spente
>     VBoxManage modifyvm "$v" --natpf1 delete ssh
>     VBoxManage modifyvm "$v" --nic1=natnetwork --nat-network1=labnet
> done
> VM=rock_clone VMSTART=headless make start
> VM=deb_clone  VMSTART=headless make start
> grep -A1 'Lease mac' ~/Library/VirtualBox/labnet-Dhcpd.leases
> VBoxManage natnetwork modify --netname labnet --port-forward-4 "rock-ssh:tcp:[127.0.0.1]:2225:[192.168.77.3]:22"
> VBoxManage natnetwork modify --netname labnet --port-forward-4 "deb-ssh:tcp:[127.0.0.1]:2226:[192.168.77.4]:22"
> ```
>
> - **`natnetwork`**: un router NAT condiviso da più VM. VirtualBox prende `.1` per il router e `.3` per il DHCP, poi dà gli indirizzi alle VM.
> - Gli indirizzi dati dal DHCP stanno nel file `labnet-Dhcpd.leases`, legati al MAC di ogni scheda (`macaddress1` in `showvminfo`).
> - **`--port-forward-4`**: inoltro IPv4 sulla rete. A differenza di `natpf1` serve l'IP della VM, perché la rete ne ha più d'una.

> [!warning] Trappole incontrate
> - Rete creata come `labnet` e VM collegate a `labnat`: un cavo verso una rete inesistente. Si ricollega a caldo con `controlvm <vm> nic1 natnetwork labnet`.
> - Una NAT Network è costruita come una rete interna con lo stesso nome: una seconda scheda `intnet` chiamata `labnet` finisce nella stessa rete e prende un indirizzo dal DHCP. Tolta con `modifyvm <vm> --nic2=none`.

**Verifica.** `ping -c 2 192.168.77.4` dalla Rocky e `ping -c 2 192.168.77.3` dalla Debian.

**Domanda.** Il ping riesce. Cosa sai adesso delle porte della Debian?

---

## 2. La verità di riferimento

Uno scanner si giudica confrontandolo con una risposta sicura, e quella la dà il target stesso.

Una Debian minimal ascolta su pochissime porte. Per avere anche un servizio che risponde solo in locale, sulla Debian, come root, da lasciare acceso in un terminale:

```sh
systemd-socket-activate -l 127.0.0.1:5300 --accept cat
```

```sh
ss -tln      # sulla Debian, in un altro terminale
```

**Domanda.** Prima di scansionare, completa la tabella con ciò che ti aspetti. Quali righe di `ss` la Rocky non potrà mai vedere, e cosa te lo dice? L'appunto [[ss-porte|Leggere ss]] ha un esempio.

| Porta | Indirizzo su cui ascolta | Visibile dalla Rocky? |
|---|---|---|
| | | |

---

## 3. Una porta alla volta, a mano

Prima di ripetere un'azione mille volte conviene sapere cosa fa una volta sola. Dalla Rocky:

```sh
nc 192.168.77.4 22
nc 192.168.77.4 23
nc 192.168.77.4 5300
```

Se un comando non torna, `Ctrl+C`.

**Da osservare.** Per ogni porta: cosa stampa, dove lo stampa (stdout o stderr), se torna da solo, come finisce.

**Domande.**

1. Uno script non legge i messaggi come te. Cosa lascia `nc` quando finisce, che uno script possa usare? Cerca in fondo a `man nc`.
2. La 5300 è in ascolto sulla Debian. Perché dalla Rocky risponde come la 23?
3. Qual è la «feature apposita» vietata dal tutor? Confronta `man nc` sulla Rocky, dove `nc` è `ncat` del progetto Nmap, con il [manuale della versione OpenBSD](https://man.openbsd.org/nc.1), alla voce *PORT SCANNING*.

> [!warning] Da chiedere al tutor
> La consegna vieta di far fare la scansione a `nc`. Se trovi un'opzione che riguarda la prova di una porta sola, non è chiaro se rientra nel divieto: chiedilo prima di usarla, oppure fanne a meno.

---

## 4. Una porta, in uno script che torna sempre

**Compito.** Uno script con host e porta scritti dentro, per ora: dice se quella porta è aperta o no. Deve finire da solo in entrambi i casi, senza che tu tocchi la tastiera.

**Prove.** La 22 e la 23 del target. Poi il servizio muto, che accetta la connessione, non dice niente e non la chiude mai. Sulla Debian, da lasciare acceso in un terminale:

```sh
systemd-socket-activate -l 7000 --accept sleep 1000
```

La 7000 è in ascolto, quindi per il tuo script è aperta.

> [!question]- Indizio 1
> Al passo 3 `nc` sulla 22 è rimasto fermo. Cosa stava aspettando, e da chi? Rifallo, e invece di `Ctrl+C` premi `Ctrl+D`. Cosa cambia?

> [!question]- Indizio 2
> In uno script nessuno preme `Ctrl+D`. Da dove legge `nc` quando lo lancia uno script, e come può scoprire subito che non c'è niente da leggere? L'appunto è [[file-descriptor]].

> [!question]- Indizio 3
> La 22 torna e la 7000 no. Chi dei due dovrebbe chiudere la connessione, e cosa succede se non lo fa? Le opzioni di `nc` che parlano di tempo misurano tutte la stessa cosa? Leggi bene cosa limita ciascuna.

> [!question]- Indizio 4
> Se a un certo punto sei tu a interrompere `nc`, il codice che ottieni cosa dice della porta? In quali due situazioni diverse può capitare, e come le distingui?

---

## 5. Il ciclo

**Compito.** La stessa prova, ripetuta su un intervallo di porte ancora scritto nello script, per esempio da 20 a 25. Lo script stampa solo le porte aperte.

**Prima di scrivere.** Nell'esercizio ODD/EVEN hai già un ciclo che conta fino a un numero. Cosa cambia se non parte da 1?

> [!question]- Indizio 1
> Se vuoi usare le graffe, prova prima `a=1 b=3; echo {$a..$b}` su una riga sua. Perché non stampa `1 2 3`? L'ordine delle espansioni l'hai visto nella [[13-espansioni|lezione 13]].

> [!question]- Indizio 2
> Se in mezzo alle porte aperte compaiono scritte non tue, chi le produce e su quale canale? Vuoi davvero buttarle tutte?

---

## 6. Gli argomenti e la sanificazione

**Compito.** Host e intervallo arrivano dalla riga di comando. Prima di scrivere il codice decidi l'interfaccia e completa la tabella: finirà nel README.

| Cosa | La mia scelta |
|---|---|
| Come si scrive l'uso (sinossi alla `man`) | |
| Cosa succede se manca l'intervallo | |
| Codice quando trova porte aperte | |
| Codice quando non ne trova | |
| Codice quando l'uso è sbagliato | |
| Cosa va su stdout e cosa su stderr | |

**Domande.**

1. Quali numeri sono porte TCP valide? Quali controlli di `od-ev.sh` riusi, e quale limite in più serve?
2. I controlli vanno prima o dentro il ciclo?
3. Come riconosci un host valido, se può essere un indirizzo o un nome? Devi deciderlo tu dalla forma del testo, o puoi chiederlo a qualcuno?

> [!question]- Indizio 1
> Prevedi e poi lancia: `echo $((18446744073709551617))`. Se una porta scritta così arriva al tuo confronto numerico, cosa succede? Cosa potresti guardare prima del valore?

> [!question]- Indizio 2
> Lancia `nc -h 80` e guarda il codice di uscita. Se l'utente passa `-h` come host, cosa dirà il tuo script di ogni porta?

> [!question]- Indizio 3
> Prova un host che non esiste, come `nonesiste.invalid`. Il codice di `nc` è lo stesso di una porta chiusa? Cosa dice il manuale di quella differenza?

---

## 7. Chi non risponde

**Esperimento.** Sulla rete `labnet` nessuno ha l'indirizzo `192.168.77.99` (controlla il file dei lease):

```sh
time nc 192.168.77.99 80
```

**Domande.**

1. In cosa differisce da una porta chiusa? Nel caso della porta chiusa, chi ha risposto?
2. Quanto durerebbe la scansione di 1000 porte se ognuna costasse così? Quanto tempo concedi a ogni porta, e cosa rischi se è troppo poco?
3. Per un host spento il tuo script dice «nessuna porta aperta». È vero? Chi lo legge può distinguerlo da una macchina sana senza servizi?

---

## 8. Le prove e la consegna

Da lanciare sulla versione finale, annotando esito e codice. Il servizio muto del passo 4 deve essere acceso.

| Caso | Cosa deve succedere | Esito |
|---|---|---|
| Da 20 a 25 sulla Debian | Solo la 22 | |
| Una porta sola (da 22 a 22) | La 22 | |
| Da 5295 a 5305 sulla Debian | Niente: la 5300 ascolta solo in locale | |
| Da 6998 a 7002, con il servizio muto | La 7000, e lo script finisce | |
| `0`, `65536`, `70000` | Errore d'uso | |
| `abc`, `-5`, `22x`, argomento vuoto | Errore d'uso | |
| Intervallo rovesciato, da 25 a 20 | Errore, oppure lo raddrizzi: decidilo e scrivilo | |
| `022` | La 22 o un errore, mai la 18 | |
| `18446744073709551617` | Errore d'uso | |
| Argomenti mancanti o in più | Errore d'uso | |
| Host vuoto, `-h`, `nonesiste.invalid` | Errore, mai porte «aperte» | |
| `192.168.77.99` | Finisce in un tempo ragionevole | |

**La prova finale.** Scansiona la Debian da 1 a 10000 (qualche minuto) e confronta con la tabella del passo 2. Se c'è una differenza, sai spiegarla?

**Consegna.** `README.md` dal template: la consegna copiata, come si lancia, la rete fra le due VM, le prove, il resoconto scritto da te. Prima, `shellcheck` sullo script.

**Dopo.**

1. Cosa si scambiano le due macchine quando la porta è aperta, e cosa quando è chiusa? Cerca *three-way handshake* e `RST`.
2. Il servizio sulla Debian si accorge della scansione? Guarda `journalctl -u ssh` sulla Debian.
3. Perché con UDP lo stesso metodo non funzionerebbe?
4. Le porte si provano una dopo l'altra. Cosa servirebbe per provarne cinquanta insieme? È il tema della [[20-processi-avanzati|lezione 20]].

---

## 9. Extra: il firewall in mezzo

La Rocky ha `firewalld` attivo, la Debian minimal nessun firewall. Invertendo i ruoli, il target ha un guardiano.

1. Sulla Debian, come root: `apt install netcat-openbsd`. È un altro `nc`, con opzioni in parte diverse: rileggi il suo `man` prima di portarci lo script.
2. Sulla Rocky, da lasciare acceso: `nc -lk 8080`. In un altro terminale, `ss -tln`.
3. Dalla Debian, a mano: la 22, la 8080 e la 8081 della Rocky.

**Domande.**

1. `ss` dice che la 8080 è in ascolto. Cosa dice la Debian? Chi dei due ha ragione, e su quale domanda?
2. Il messaggio è lo stesso di una porta chiusa su una macchina senza firewall?
3. Scansiona venti porte di fila misurando il tempo di ciascuna. Le prime e le ultime ci mettono uguale? Guarda `sysctl net.ipv4.icmp_ratelimit` sulla Rocky.

---

## Diario

Domande numerate, risposte, errori e cosa me li ha fatti capire.

### Passo 0 — La Debian minimal (2026-12-09)

Il target è una Debian minimal su richiesta del tutor, al posto di `lab-arch`.

> **D1.** Perché per un target di scansione conviene una macchina con meno servizi possibile?
> **R.** Prima «non so cosa sia uno scanner»: spiegati port scanner (passare in rassegna le porte), porta e programma in ascolto. Poi, ridotta a «più facile controllare 3 porte o 40?»: «non cambia, è un ciclo», giusto sul tempo ma fuori domanda; «non so cosa faccia `ss -tln`»: spiegato (*socket statistics*, TCP, in ascolto, numerico). Arrivato a: con 3 righe, e il confronto si può fare anche con un programma. Aggiunto: ogni differenza va spiegata, meno servizi meno casi; e meno servizi vuol dire meno superficie d'attacco. ◐

- ISO `debian-13.8.0` verificata con `SHA512SUMS`: integrità sì, autenticità solo con la firma (`SHA512SUMS.sign`), perché le somme vengono dallo stesso server.
- Nell'installer non era stato scelto SSH server: installato dopo con `apt install openssh-server`.

> **D2.** Perché dal Mac non basta `ssh remoto@10.0.2.15`?
> **R.** `10.0.2.15` esiste solo dentro la rete NAT della VM. Serve l'inoltro: `controlvm lab-debian natpf1 "ssh,tcp,127.0.0.1,2224,,22"`. ✅

> **D3.** Al primo `ssh`, di chi è l'impronta e dove va?
> **R.** Del server, in `known_hosts` del Mac. Rispondere `yes` è fidarsi al primo uso (TOFU). ✅

- Cloni per il laboratorio, `rock_clone` e `deb_clone` (`VBoxManage clonevm … --register`). Ereditano disco, `authorized_keys`, la regola `ssh` (errore `A NAT rule of this name already exists`: si cancella e si ricrea, 2225 e 2226), le chiavi del server (`known by the following other names: [127.0.0.1]:2222`) e il nome host. Il MAC invece viene rigenerato. Da dentro si distinguono con l'hostname, da cambiare con `hostnamectl set-hostname` (su Debian anche la riga `127.0.1.1` di `/etc/hosts`): ora `rock-clone` e `deb-clone`.

### Passo 1 — Due VM che si vedono (2026-12-09)

> **D4.** Dalla `rock_clone`, a chi arriva una connessione verso `10.0.2.15`?
> **R.** A se stessa: ogni VM in NAT ha la sua rete privata. Neanche l'inoltro basta: va dal Mac alla VM, una porta alla volta. ✅

> **D5.** Collegate le schede alla stessa rete interna, si pingano?
> **R.** Non ancora: senza DHCP le schede non hanno indirizzo. ✅

- Scelta mia: NAT Network al posto della seconda scheda `intnet`. Compromesso: niente indirizzi a mano, ma inoltri da rifare sulla rete e indirizzi dal DHCP (`.3` e `.4`, letti nel file dei lease). Trappole: `labnet`/`labnat`, e la scheda 2 `intnet` finita nella stessa rete. `ssh` su 2225 e 2226 senza password. Ping riuscito fra `.3` e `.4` in tutte e due le direzioni.

> **D6.** Il ping riesce: cosa sai delle porte della Debian?
> **R.** Niente. `ping` usa ICMP, che non ha porte: risponde il kernel, senza programmi in ascolto. ✅

### Passo 2 — La verità di riferimento (2026-12-09)

> **D7.** Solo il server SSH installato: su quali porte e indirizzi ascolta la Debian?
> **R.** La 22 (*well-known port*, `/etc/services`) su `192.168.77.4`, perché arrivo da lì. `ss -tln` mostra `0.0.0.0:22`: tutti gli indirizzi IPv4, previsione giusta ma più stretta del vero. ◐

```
LISTEN  0  128     0.0.0.0:22     0.0.0.0:*
LISTEN  0  4096  127.0.0.1:5300   0.0.0.0:*
LISTEN  0  128        [::]:22        [::]:*
```

> **D8.** Quali righe vedrà la Rocky?
> **R.** Prima «nessuna». Indizio: quale riga ha accettato il mio `ssh` dal Mac? Arrivato a: `0.0.0.0:22` sì; `127.0.0.1:5300` no, solo loopback; `[::]:22` no, è IPv6 e la Rocky bussa a un indirizzo IPv4 (sulla rete anche IPv6 è spento). Lo scanner deve trovare solo la 22. ◐

| Porta | Indirizzo | Visibile dalla Rocky? |
|---|---|---|
| 22 | `0.0.0.0` | sì |
| 5300 | `127.0.0.1` | no, solo loopback |
| 22 | `[::]` | non da questa riga: IPv6 |

Prima del passo 3: lezione [[laboratorio-port-scanner-basi-rete|Basi di rete per il port scanner]] (2026-12-10).

### Passo 3 — Una porta alla volta, a mano (2026-12-10)

- **22:** stampa `SSH-2.0-OpenSSH_10.0p2 Debian-7+deb13u4`, non torna da solo, finisce con `Ctrl+C`.
- Su quale canale? Esperimento con `2>/dev/null` e `1>/dev/null`: il banner resta col primo e sparisce col secondo. Prima conclusione «è stderr», letta al contrario; rileggendo quale canale avevo buttato: è stdout. ◐
- **23:** `Ncat: Connection refused.` su stderr (sparisce con `2>/dev/null`), torna da solo. Canali diversi perché il banner della 22 lo scrive `sshd` della Debian e `nc` lo copia su stdout, mentre il rifiuto lo scrive `nc` stesso, come messaggio suo, su stderr. ✅
- **5300:** prevista rifiutata, perché ascolta solo su `127.0.0.1`; confermato. Risponde come la 23 (domanda 2): per un pacchetto diretto a `192.168.77.4` nessun socket corrisponde, il kernel manda `RST`. ✅
- Domanda 1: quello che uno script può usare è il codice di uscita (`man nc`, *EXIT CODE*): 0 connessione riuscita, 1 errore di rete (rifiutata, reset), 2 altri errori (opzione sbagliata). Verificato: 23 e 5300 escono con 1. ✅
- Domanda 3: la feature vietata è la scansione fatta da `nc`: nella versione OpenBSD `-z` (*zero I/O*, connette senza mandare dati) con un intervallo di porte, `nc -z host 20-30` (voce *PORT SCANNING*). `ncat` della Rocky non accetta intervalli: per scansionare il progetto Nmap rimanda a `nmap`. Se la sua versione ha `-z` per una porta sola, è il caso dubbio del riquadro: da chiedere al tutor. ❌ risposta chiesta.

### Passo 4 — Una porta, in uno script che torna sempre (2026-12-10)

- Scomposizione mia: provare la porta, leggere il codice di uscita, evitare che resti appeso. ✅
- Le idee: stdin da `/dev/null` (niente tastiera da aspettare), `timeout` per il servizio muto (codice 124 = connessione rimasta aperta), `-w` di `ncat` per il tempo di connessione, così 124 non si confonde con chi non risponde; output di `nc` buttato, il codice salvato subito.
- Script `port-scanner.sh` scritto sulla Debian, copiato sulla Rocky (il target non deve scansionare se stesso, e lì `nc` è `nc.traditional`); tolti gli spazi iniziali, che spostavano il `#!` dal primo byte.
- Prove dalla Rocky: 22 → codice 0, `aperta`, 0,05 s; 23 → codice 1, `chiusa`, 0,03 s; 7000 (servizio muto) → codice 124, `aperta`, 3,0 s. ✅

### Passo 5 — Il ciclo (2026-12-10)

- Rispetto al ciclo di ODD/EVEN cambiano solo gli estremi. ✅
- Ciclo aritmetico `for (( PORT = INIZIO; PORT <= FINE; PORT++ ))`, che legge le variabili (le graffe `{$a..$b}` no: l'espansione delle graffe viene prima di quella delle variabili). Il ramo `else` sparisce: si stampano solo le aperte, e i messaggi di `nc` sono già buttati.
- Prova 20-25 dalla Rocky: solo `22 aperta`, in 0,13 s. ✅ Il passo 4 è salvato in `/tmp/port-scanner.sh.passo4` sulla Rocky.

### Passo 6 — Gli argomenti e la sanificazione (2026-12-10)

| Cosa | La mia scelta |
|---|---|
| Come si scrive l'uso | `port-scanner.sh HOST [INIZIO FINE]` (nome del file da allineare) |
| Se manca l'intervallo | da 1 a 1024, le porte privilegiate |
| Codice con porte aperte | 0 |
| Codice senza porte aperte | 1 |
| Codice con uso sbagliato | 2, come `grep` |
| stdout e stderr | porte aperte su stdout; errori e uso su stderr |

- Due argomenti invece di `20-25`: più semplici da controllare. 1-1024 costa poco con le porte chiuse, molto con chi non risponde (passo 7); `nmap` di default prova le 1000 porte più usate.
- Domanda 1: porte valide da 1 a 65535 (16 bit; la 0 vuol dire «scegline una»). Riuso i controlli di `od-ev.sh` sul numero, più il massimo; con due numeri anche INIZIO ≤ FINE, altrimenti il ciclo non gira e lo script direbbe «nessuna aperta». ✅
- Domanda 2: i controlli prima del ciclo: con l'input sbagliato non parte nessuna prova, e gli argomenti non cambiano fra un giro e l'altro. ✅
- Domanda 3: l'host non si giudica dalla forma: si chiede al sistema se il nome si risolve. ✅
- Script sulla Rocky (backup del passo 5 in `/tmp/port-scanner.sh.passo5`). Controlli prima del ciclo: numero di argomenti (1 o 3), host non vuoto e che non comincia con `-` (altrimenti `nc` lo legge come opzione), host risolto dal sistema, porte con sole cifre, al massimo 5 cifre (contro l'overflow di `$(( ))`), 1-65535 in base 10, INIZIO ≤ FINE. Errori su stderr con codice 2.
- Trappola trovata: `getent hosts 192.168.77.4` esce con 2, perché con un indirizzo fa la ricerca inversa (indirizzo → nome) e `.4` non ha nome. `getent ahosts` usa `getaddrinfo`, come `nc`: un indirizzo valido torna 0, `999.1.1.1` e `nonesiste.invalid` 2.
- Prove dalla Rocky: `20 25` → `22 aperta`, 0; `23 23` → 1; `020 025` → 22, 0; un solo estremo, `25 20`, `0`, `70000`, `abc`, `18446744073709551617`, `-h`, host vuoto, `nonesiste.invalid`, nessun argomento → stderr e 2; senza intervallo 1-1024 → `22 aperta` in 19 s; `| wc -l` → 1. ✅

### Passo 7 — Chi non risponde (2026-12-10)

- `time nc 192.168.77.99 80` dalla Rocky: `Ncat: No route to host.`, codice 1, dopo 3,1 s. Stessa rete, quindi niente router: il kernel della Rocky chiede con ARP chi ha `.99`, nessuno risponde, dopo tre tentativi rinuncia (`EHOSTUNREACH`). Con la porta chiusa rispondeva il kernel della Debian con `RST`; qui non risponde nessuno, e il codice è lo stesso, 1.
- Lo script su `192.168.77.99 20 25`: 9,2 s, nessuna riga, codice 1, cioè «nessuna porta aperta», come una macchina sana senza servizi.
- Costo: circa 1,5 s per porta, 25 minuti per 1-1024; dietro un router o un firewall che scarta, fino al `-w 2` per porta. Troppo poco tempo fa sembrare chiusa una porta lenta, troppo moltiplica l'attesa.
- Scelta: per ogni porta si guarda il motivo nello stderr di `nc` (`msg=$(LC_ALL=C … 2>&1 > /dev/null)`, l'ordine delle redirezioni conta). `Connection refused` vuol dire che la macchina c'è. Se nessuna porta ha risposto, né aperta né rifiutata: messaggio su stderr e codice **3**. Scartati il `ping` prima del ciclo (un firewall può bloccare ICMP) e lo stop al primo «No route to host» (una perdita di pacchetti scarterebbe un host vero).
- Prove dalla Rocky: `.4 20 25` → 22, 0; `.4 23 23` e `.4 5300 5300` → 1; `.99 20 25` → «host non raggiungibile», 3, 9,3 s; uso sbagliato e host sconosciuto → 2; `| wc -l` → 1. ✅ Backup del passo 6 in `/tmp/port-scanner.sh.passo6`.

### Passo 8 — Le prove e la consegna (2026-12-10)

- Tabella delle prove tutta superata, con il servizio muto acceso: `20 25` → 22 (0); `22 22` → 22 (0); `5295 5305` → niente (1); `6998 7002` → 7000 in 3 s (0); `0`, `65536`, `70000`, `abc`, `-5`, `22x`, vuoto, `25 20`, `18446744073709551617`, argomenti mancanti o in più, host vuoto, `-h`, `nonesiste.invalid` → 2; `022` → 22 (0); `192.168.77.99` → 3 in 9 s. Intervallo rovesciato: scelto l'errore, non lo raddrizzo.
- Prova finale 1-10000: `22 aperta` e `7000 aperta`, 196 s. Rispetto al passo 2: la 22 c'è, la 5300 non si vede da fuori (e ora non è più in ascolto), la 7000 è il servizio di prova.
- `shellcheck` 0.10.0: nessun avviso.
- Consegna in `esercizi/track-extra/bash/9/`: `port-scanner.sh` e `README.md` con consegna, rete, uso, funzionamento e prove. Il resoconto è da scrivere.
- Da fare: il resoconto; le domande «Dopo». `journalctl -u ssh` sulla Debian va letto da root (o dai gruppi `adm`, `systemd-journal`).

### Passo 9 — Extra: il firewall in mezzo (2026-12-10)

- `netcat-openbsd` non installato (serve root): prove a mano con `nc.traditional -v -w 2` dalla Debian verso la Rocky, dove `nc -lk 8080` ascoltava su `0.0.0.0` e `[::]`.
- 22 → `open`, codice 0 (4,3 s, ma per la ricerca inversa del nome: con `-n` è istantaneo); 8080 e 8081 → `No route to host`, codice 1, subito.
- Domanda 1: `ss` dice che sulla Rocky un programma ascolta sulla 8080; la Debian dice che non ci arriva. Hanno ragione tutti e due, su due domande diverse: «c'è un socket in ascolto?» e «si raggiunge dalla rete?». In mezzo c'è `firewalld`, zona `public`: passano solo `ssh`, `dhcpv6-client`, `cockpit`.
- Domanda 2: no. Senza firewall la porta chiusa risponde `RST` («Connection refused»); qui il firewall rifiuta con un messaggio ICMP di divieto, e `nc` scrive «No route to host», come per un host assente. Per il mio script una porta filtrata conta come «nessuna risposta»: una macchina con tutte le porte filtrate risulterebbe «non raggiungibile» (codice 3) anche se accesa.
- Domanda 3: venti porte filtrate di fila (9001-9020): le prime 6 rifiutate subito, poi circa una al secondo (1,0-1,7 s). `net.ipv4.icmp_ratelimit = 1000` ms: il kernel della Rocky manda al massimo un messaggio ICMP di errore al secondo per destinazione, dopo una piccola raffica; gli altri `SYN` restano senza risposta finché il cliente non li rimanda. Scansionare una macchina con firewall è lento per costruzione.

## Sintesi

Da scrivere a lezione finita, con le tue parole.

---

↑ [[00-home|Home]] · [[mappa-comandi|Comandi]] · [[scripting/00-percorso|Scripting — Il percorso]]
