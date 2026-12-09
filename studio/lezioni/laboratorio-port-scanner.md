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

**Come si lavora.** I passi da 0 a 2 sono laboratorio e seguono la Modalità lezione: prima la domanda, poi i comandi nel riquadro chiuso. Dal passo 3 lo script è un esercizio da consegnare: qui ci sono solo esperimenti, indizi e prove, non la soluzione. Lo script e il resoconto vanno in `esercizi/track-extra/6/` (il numero è da confermare), partendo da `esercizi/TEMPLATE.md`.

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
| 0 | La Debian minimal | ⏳ |
| 1 | Due VM che si vedono | — |
| 2 | La verità di riferimento: cosa ascolta il target | — |
| 3 | Una porta alla volta, a mano | — |
| 4 | Una porta, in uno script che torna sempre | — |
| 5 | Il ciclo | — |
| 6 | Gli argomenti e la sanificazione | — |
| 7 | Chi non risponde | — |
| 8 | Le prove e la consegna | — |
| 9 | Extra: il firewall in mezzo | — |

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

**Cosa serve.** Una seconda scheda per ogni VM, collegata alla stessa rete, con un indirizzo diverso ciascuna. La prima resta in NAT, per internet e per entrare dal Mac.

| VM | Scheda 2 | Indirizzo |
|---|---|---|
| `rock_clone` | rete interna `labnet` | `192.168.77.10/24` |
| `deb_clone` | rete interna `labnet` | `192.168.77.20/24` |

> [!example]- Comandi sul Mac, a VM spente
> Si spengono da dentro, con `poweroff`.
>
> ```sh
> VBoxManage modifyvm rock_clone --nic2=intnet --intnet2=labnet
> VBoxManage modifyvm deb_clone  --nic2=intnet --intnet2=labnet
> VBoxManage showvminfo rock_clone --machinereadable | grep -E '^(nic|intnet)[12]='
> VM=rock_clone VMSTART=headless make start
> VM=deb_clone  VMSTART=headless make start
> ```
>
> - **`nic2`**: *network interface card*, la scheda di rete numero 2.
> - **`intnet`**: *internal network*, una rete che esiste solo fra le VM che ne usano il nome. Il Mac non ne fa parte.

> [!example]- Comandi sulla Rocky
> Prima `ip -br addr`: la scheda nuova dovrebbe chiamarsi `enp0s8`. Se ha un altro nome, usa quello.
>
> ```sh
> sudo nmcli connection add type ethernet ifname enp0s8 con-name labnet \
>     ipv4.method manual ipv4.addresses 192.168.77.10/24
> sudo nmcli connection up labnet
> ip -br addr
> ```
>
> - **`nmcli`**: *NetworkManager command line interface*. NetworkManager è il servizio che gestisce la rete su Rocky.
> - **`manual`**: l'indirizzo lo scrivi tu. Su `labnet` nessuno lo distribuisce, perché non c'è un server DHCP.

> [!example]- Comandi sulla Debian, come root
> Prima `ip -br addr`, come sulla Rocky.
>
> ```sh
> printf 'auto enp0s8\niface enp0s8 inet static\n    address 192.168.77.20/24\n' \
>     > /etc/network/interfaces.d/labnet
> ifup enp0s8
> ip -br addr
> ```
>
> - **`ifupdown`**: il sistema di rete classico di Debian. Legge `/etc/network/interfaces`, che con `source /etc/network/interfaces.d/*` include i file di quella cartella.
> - **`auto`**: la scheda si accende all'avvio. **`inet static`**: indirizzo IPv4 scritto a mano, come `manual` su Rocky.
> - **`ifup`**: *interface up*, accende la scheda secondo il file.

**Verifica.** `ping -c 2 192.168.77.20` dalla Rocky e `ping -c 2 192.168.77.10` dalla Debian.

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
nc 192.168.77.20 22
nc 192.168.77.20 23
nc 192.168.77.20 5300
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

**Esperimento.** Sulla rete `labnet` nessuno ha l'indirizzo `192.168.77.99`:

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

- Cloni per il laboratorio, `rock_clone` e `deb_clone` (`VBoxManage clonevm … --register`). Ereditano disco, `authorized_keys`, la regola `ssh` (errore `A NAT rule of this name already exists`: si cancella e si ricrea, 2225 e 2226), le chiavi del server (`known by the following other names: [127.0.0.1]:2222`) e il nome host. Il MAC invece viene rigenerato. Da dentro si distinguono con l'hostname, da cambiare con `hostnamectl set-hostname` (su Debian anche la riga `127.0.1.1` di `/etc/hosts`).

## Sintesi

Da scrivere a lezione finita, con le tue parole.

---

↑ [[00-home|Home]] · [[mappa-comandi|Comandi]] · [[00-percorso|Scripting — Il percorso]]
