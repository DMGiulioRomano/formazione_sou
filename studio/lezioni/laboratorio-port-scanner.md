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

**Come si lavora.** I passi 1 e 2 sono laboratorio e seguono la Modalità lezione: prima la domanda, poi i comandi nel riquadro chiuso. Dal passo 3 lo script è un esercizio da consegnare: qui ci sono solo esperimenti, indizi e prove, non la soluzione. Lo script e il resoconto vanno in `esercizi/track-extra/6/` (il numero è da confermare), partendo da `esercizi/TEMPLATE.md`.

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

## 1. Due VM che si vedono

`lab-rocky` farà la scansione, `lab-arch` sarà il target. Oggi hanno una sola scheda ciascuna, in NAT, e tutte e due hanno l'indirizzo `10.0.2.15`.

**Domanda.** Dalla Rocky, a chi arriva una connessione verso `10.0.2.15`? Perché l'inoltro di porta che usi dal Mac non basta per far parlare le due VM fra loro?

**Cosa serve.** Una seconda scheda per ogni VM, collegata alla stessa rete, con un indirizzo diverso ciascuna. La prima resta in NAT, per internet e per entrare dal Mac.

| VM | Scheda 2 | Indirizzo |
|---|---|---|
| `lab-rocky` | rete interna `labnet` | `192.168.77.10/24` |
| `lab-arch` | rete interna `labnet` | `192.168.77.20/24` |

> [!example]- Comandi sul Mac, a VM spente
> Si spengono da dentro, con `poweroff`.
>
> ```sh
> VBoxManage modifyvm lab-rocky --nic2=intnet --intnet2=labnet
> VBoxManage modifyvm lab-arch  --nic2=intnet --intnet2=labnet
> VBoxManage showvminfo lab-rocky --machinereadable | grep -E '^(nic|intnet)[12]='
> VM=lab-rocky VMSTART=headless make start
> VM=lab-arch  VMSTART=headless make start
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

> [!example]- Comandi sulla Arch, come root
> ```sh
> printf '[Match]\nName=enp0s8\n\n[Network]\nAddress=192.168.77.20/24\n' \
>     > /etc/systemd/network/10-labnet.network
> networkctl reload
> ip -br addr
> ```
>
> `20-wired.network`, creato durante l'installazione, vale per tutte le schede `en*`. `systemd-networkd` usa il primo file che corrisponde, in ordine alfabetico: per questo il nome nuovo inizia con `10`.

**Verifica.** `ping -c 2 192.168.77.20` dalla Rocky e `ping -c 2 192.168.77.10` dalla Arch.

**Domanda.** Il ping riesce. Cosa sai adesso delle porte della Arch?

---

## 2. La verità di riferimento

Uno scanner si giudica confrontandolo con una risposta sicura, e quella la dà il target stesso.

```sh
ss -tln      # sulla Arch
```

**Domanda.** Prima di scansionare, completa la tabella con ciò che ti aspetti. Quali righe di `ss` la Rocky non potrà mai vedere, e cosa te lo dice? L'appunto [[ss-porte|Leggere ss]] ha un esempio della stessa macchina.

| Porta | Indirizzo su cui ascolta | Visibile dalla Rocky? |
|---|---|---|
| | | |

---

## 3. Una porta alla volta, a mano

Prima di ripetere un'azione mille volte conviene sapere cosa fa una volta sola. Dalla Rocky:

```sh
nc 192.168.77.20 22
nc 192.168.77.20 23
nc 192.168.77.20 53
```

Se un comando non torna, `Ctrl+C`.

**Da osservare.** Per ogni porta: cosa stampa, dove lo stampa (stdout o stderr), se torna da solo, come finisce.

**Domande.**

1. Uno script non legge i messaggi come te. Cosa lascia `nc` quando finisce, che uno script possa usare? Cerca in fondo a `man nc`.
2. La 53 è in ascolto sulla Arch. Perché dalla Rocky risponde come la 23?
3. Qual è la «feature apposita» vietata dal tutor? Confronta `man nc` sulla Rocky, dove `nc` è `ncat` del progetto Nmap, con il [manuale della versione OpenBSD](https://man.openbsd.org/nc.1), alla voce *PORT SCANNING*.

> [!warning] Da chiedere al tutor
> La consegna vieta di far fare la scansione a `nc`. Se trovi un'opzione che riguarda la prova di una porta sola, non è chiaro se rientra nel divieto: chiedilo prima di usarla, oppure fanne a meno.

---

## 4. Una porta, in uno script che torna sempre

**Compito.** Uno script con host e porta scritti dentro, per ora: dice se quella porta è aperta o no. Deve finire da solo in entrambi i casi, senza che tu tocchi la tastiera.

**Prove.** La 22 e la 23 del target. Poi il servizio muto, che accetta la connessione, non dice niente e non la chiude mai. Sulla Arch, da lasciare acceso in un terminale:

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
| Da 20 a 25 sulla Arch | Solo la 22 | |
| Una porta sola (da 22 a 22) | La 22 | |
| Da 50 a 60 sulla Arch | Niente: la 53 ascolta solo in locale | |
| Da 6998 a 7002, con il servizio muto | La 7000, e lo script finisce | |
| `0`, `65536`, `70000` | Errore d'uso | |
| `abc`, `-5`, `22x`, argomento vuoto | Errore d'uso | |
| Intervallo rovesciato, da 25 a 20 | Errore, oppure lo raddrizzi: decidilo e scrivilo | |
| `022` | La 22 o un errore, mai la 18 | |
| `18446744073709551617` | Errore d'uso | |
| Argomenti mancanti o in più | Errore d'uso | |
| Host vuoto, `-h`, `nonesiste.invalid` | Errore, mai porte «aperte» | |
| `192.168.77.99` | Finisce in un tempo ragionevole | |

**La prova finale.** Scansiona la Arch da 1 a 10000 (qualche minuto) e confronta con la tabella del passo 2. Se c'è una differenza, sai spiegarla?

**Consegna.** `README.md` dal template: la consegna copiata, come si lancia, la rete fra le due VM, le prove, il resoconto scritto da te. Prima, `shellcheck` sullo script.

**Dopo.**

1. Cosa si scambiano le due macchine quando la porta è aperta, e cosa quando è chiusa? Cerca *three-way handshake* e `RST`.
2. Il servizio sulla Arch si accorge della scansione? Guarda `journalctl -u sshd` sulla Arch.
3. Perché con UDP lo stesso metodo non funzionerebbe?
4. Le porte si provano una dopo l'altra. Cosa servirebbe per provarne cinquanta insieme? È il tema della [[20-processi-avanzati|lezione 20]].

---

## 9. Extra: il firewall in mezzo

La Rocky ha `firewalld` attivo, la Arch no. Invertendo i ruoli, il target ha un guardiano.

1. Sulla Arch, come root: `pacman -Syu openbsd-netcat`. È un altro `nc`, con opzioni in parte diverse: rileggi il suo `man` prima di portarci lo script.
2. Sulla Rocky, da lasciare acceso: `nc -lk 8080`. In un altro terminale, `ss -tln`.
3. Dalla Arch, a mano: la 22, la 8080 e la 8081 della Rocky.

**Domande.**

1. `ss` dice che la 8080 è in ascolto. Cosa dice la Arch? Chi dei due ha ragione, e su quale domanda?
2. Il messaggio è lo stesso di una porta chiusa su una macchina senza firewall?
3. Scansiona venti porte di fila misurando il tempo di ciascuna. Le prime e le ultime ci mettono uguale? Guarda `sysctl net.ipv4.icmp_ratelimit` sulla Rocky.

---

## Diario

Domande numerate, risposte, errori e cosa me li ha fatti capire.

## Sintesi

Da scrivere a lezione finita, con le tue parole.

---

↑ [[00-home|Home]] · [[mappa-comandi|Comandi]] · [[scripting/00-percorso|Scripting — Il percorso]]
