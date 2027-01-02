---
tags:
  - lezione
  - networking
aliases:
  - Networking — Il percorso
---
# Networking — Il percorso

Le reti si imparano costruendole: qui tre VM diventano un piccolo ufficio, con un client, un router e un server; nella lezione 05 si aggiunge un secondo client. Ogni lezione parte da un caso da sistemista. Prima di ogni comando dici cosa succederà: quale pacchetto vedrai, da quale scheda uscirà, chi risponderà. Poi lo osservi. Lo scarto fra previsione e osservazione è ciò che impari.

Ogni lezione ha due parti. Nei passi guidati vale la «Modalità lezione» di `CLAUDE.md`: una domanda, la correzione, la spiegazione, poi il comando. Nel guasto valgono «Indizi» e «Comandi e soluzioni» della «Modalità problema»: lo trovi tu, con un indizio alla volta.

## Il banco di lavoro

Tre VM, una per distribuzione, ognuna con il suo modo di configurare la rete, più una quarta che serve dalla lezione 05. Sono **cloni collegati** (*linked clone*): dischi che registrano solo le differenze da un'istantanea della VM di partenza. Si creano in pochi secondi, occupano poco disco, e `lab-rocky` resta intatta per le lezioni di scripting.

| VM | Ruolo | Clone di | Rete configurata da | RAM |
|---|---|---|---|---|
| `net-arch` | client | `lab-arch` | `systemd-networkd` | 512 MB |
| `net-debian` | router | `deb-base`, da installare | da verificare: `ifupdown` o `systemd-networkd` | 512 MB |
| `net-rocky` | server | `lab-rocky` | NetworkManager (`nmcli`) | 1 GB |
| `net-arch2` | secondo client, dalla lezione 05 | `lab-arch` | `systemd-networkd` | 512 MB |

Il Mac ha 8 GB di RAM e 2 core: si accendono al massimo tre VM insieme, tutte senza interfaccia (*headless*) e con una CPU ciascuna. `make rete-avvia` accende le prime tre della tabella. Per accendere `net-arch2` serve spegnerne una e dirlo: `QUALI=net-arch2 make rete-avvia`.

`net-arch2` nasce dalla stessa istantanea di `net-arch`: due macchine uguali in tutto, tranne che nelle schede di rete. È il caso della lezione 05, e per questo le altre lezioni la lasciano spenta.

```text
                                   internet
                                       ▲
                                       │ enp0s3 (NAT)
 ┌───────────┐       lan        ┌──────┴──────┐       srv        ┌────────────┐
 │ net-arch  │──────────────────│ net-debian  │──────────────────│ net-rocky  │
 │  client   │ .10           .1 │   router    │ .1           .20 │   server   │
 └─────┬─────┘  192.168.10.0/24 └──────┬──────┘  192.168.20.0/24 └─────┬──────┘
       │ .10                           │ .30                           │ .20
 ──────┴───────────────────────────────┴───────────────────────────────┴───────
            gestione 192.168.56.0/24 (schede enp0s8), Mac 192.168.56.1
```

`net-arch2` sta accanto a `net-arch`: `.40` su `gestione`, e sulla `lan` l'indirizzo che le darà il DHCP.

| Scheda | In Linux | `net-arch` | `net-debian` | `net-rocky` | `net-arch2` |
|---|---|---|---|---|---|
| 1 | `enp0s3` | NAT, cavo staccato | NAT: l'uscita su internet | NAT, cavo staccato | NAT, cavo staccato |
| 2 | `enp0s8` | `gestione`, `.10` | `gestione`, `.30` | `gestione`, `.20` | `gestione`, `.40` |
| 3 | `enp0s9` | `lan`, `192.168.10.10`: scritto a mano fino alla 04, dal DHCP dalla 05 | `lan`, `192.168.10.1` | `lan` (`.20`) nelle lezioni 01-02, poi `srv`, `192.168.20.20` | `lan`, dal DHCP |
| 4 | `enp0s10` | — | `srv`, `192.168.20.1` | — | — |

- **`gestione`**: una rete *host-only* di VirtualBox, che comprende anche il Mac. Serve solo per entrare con SSH e non ha gateway: un guasto sulle reti di lavoro non ti chiude fuori.
- **`lan`** e **`srv`**: reti interne (*intnet*), che esistono solo fra le VM. Sono le reti delle lezioni: i loro indirizzi li configuri tu.
- **NAT**: i client e il server hanno la scheda 1 come le VM di partenza, ma con il cavo virtuale staccato. Si riattacca solo per installare pacchetti, così l'unica strada verso internet passa dal router: `NODO=net-arch CAVO=on make rete-nat` lo riattacca, `CAVO=off` lo stacca; a VM accesa il cambio è immediato.

### Preparare le macchine

I passi da 1 a 4 si fanno una volta sola, prima della lezione 01; il passo 5 prima della lezione 05. Un clone porta con sé nome, chiavi SSH e `machine-id` della VM di partenza: vedi [[clonazione-vm-cloud-init|Clonazione VM e cloud-init]]. Il nome qui si cambia; il resto conta nella lezione 05.

**1. Debian.** `deb-base` si installa dalla ISO netinst, con la finestra.

> [!example]- Sul Mac
> ```sh
> VM=deb-base make lab-crea
> ```

Durante l'installazione: nome della macchina `deb-base`, dominio vuoto. **Lascia vuota la password di root**: così l'installer mette `sudo` e ci aggiunge il primo utente, che chiami `remoto` come nelle altre VM. Fra i programmi scegli solo «SSH server» e «standard system utilities». A installazione finita spegni la VM e togli la ISO, come al passo 1 del [[laboratorio-vm-headless-ssh|laboratorio headless]].

**2. I cloni.** Le VM di partenza devono essere spente.

> [!example]- Sul Mac
> ```sh
> make rete-crea
> make rete-stato
> make rete-avvia
> ```
>
> `rete-crea` fa un'istantanea `base-rete` di `lab-arch`, `lab-rocky` e `deb-base`, crea la rete `gestione` e i quattro cloni, e collega le schede come nella tabella. Si può rilanciare: ciò che c'è già non si ricrea, e le schede dei cloni spenti tornano come nella tabella. Un clone che ha già un'istantanea, come `pronto` del passo 4, non viene più toccato. Il cavo NAT, per ora, è attaccato a tutti.
>
> `rete-avvia` accende le prime tre VM. `net-arch2` resta spenta e com'è nata fino alla lezione 05.
>
> Prima di creare `gestione`, `rete-crea` guarda le reti host-only che ci sono già. Si ferma se un'altra rete copre `192.168.56.0`, anche con una maschera più larga, o se `gestione` esiste con un intervallo diverso: con due reti sovrapposte il Mac non sa da quale interfaccia raggiungere le VM, e con un intervallo più ampio il DHCP può dare a un'altra VM un indirizzo del banco. Gli indirizzi del banco sono scritti nelle lezioni, quindi a spostarsi è l'altra rete: togli quella che non usi più con `VBoxManage hostonlynet remove --name=<nome>`, oppure correggi `gestione` con il comando che `rete-crea` stampa.

> [!warning] I cloni dipendono dalle VM di partenza
> I cloni sono collegati: dipendono dall'istantanea `base-rete` delle VM di partenza. Finché il banco esiste non distruggere `lab-arch`, `lab-rocky` e `deb-base`, e non toglierne `base-rete`: prima `make rete-distruggi`.

**3. Dentro ogni clone.** Entri dal NAT, ognuno sulla sua porta del Mac. Dai alla macchina il suo nome, installi gli strumenti delle lezioni e un indirizzo fisso sulla scheda di gestione.

> [!example]- Sulla Arch: `ssh -p 2210 remoto@127.0.0.1`, poi come root
> ```sh
> hostnamectl hostname net-arch
> pacman -Syu --needed tcpdump traceroute bind nmap nftables
> rm -f /etc/systemd/network/10-labnet.network
> printf '[Match]\nName=enp0s8\n\n[Network]\nAddress=192.168.56.10/24\n' \
>     > /etc/systemd/network/10-gestione.network
> networkctl reload
> ip -br addr show enp0s8
> ```
>
> `dig` sta nel pacchetto `bind`, `ncat` in `nmap`. `10-labnet.network`, se c'è, viene da una versione precedente del [[laboratorio-port-scanner|port scanner]]: nel clone metterebbe su `enp0s8` un indirizzo di `labnet`. Il file nuovo inizia con `10` perché `20-wired.network`, che vale per tutte le schede `en*`, viene dopo in ordine alfabetico.

> [!example]- Sulla Rocky: `ssh -p 2220 remoto@127.0.0.1`
> ```sh
> sudo hostnamectl hostname net-rocky
> sudo dnf install -y tcpdump traceroute bind-utils nmap-ncat nftables
> sudo nmcli connection delete labnet
> sudo nmcli connection add type ethernet ifname enp0s8 con-name gestione \
>     ipv4.method manual ipv4.addresses 192.168.56.20/24 \
>     connection.autoconnect-priority 10
> sudo nmcli connection up gestione
> ip -br addr show enp0s8
> ```
>
> Il profilo `labnet`, se c'è, viene da una versione precedente del port scanner e userebbe la stessa scheda: se `nmcli` risponde che non esiste, va bene così. NetworkManager può anche aver creato da solo un profilo «Wired connection» per la scheda nuova. La priorità fa vincere `gestione` anche dopo un riavvio.
>
> Fino al passo 4 della lezione 01, `enp0s9` non ha un indirizzo: NetworkManager lo chiede in DHCP su `lan`, dove nessuno lo distribuisce. All'avvio, quindi, la Rocky aspetta la rete per circa un minuto e `systemctl is-system-running` risponde `degraded`, per `NetworkManager-wait-online.service`. È atteso, e SSH entra lo stesso; sparisce quando la lezione 01 dà alla scheda il suo profilo.

> [!example]- Sulla Debian: `ssh -p 2230 remoto@127.0.0.1`
> ```sh
> sudo sh -c 'hostnamectl hostname net-debian; sed -i "s/deb-base/net-debian/g" /etc/hosts'
> sudo apt update && sudo apt install -y tcpdump traceroute bind9-dnsutils ncat nftables
> printf '\nauto enp0s8\niface enp0s8 inet static\n    address 192.168.56.30/24\n' \
>     | sudo tee -a /etc/network/interfaces
> sudo ifup enp0s8
> ip -br addr show enp0s8
> ```
>
> Debian scrive il proprio nome anche in `/etc/hosts`, sulla riga `127.0.1.1`: se cambia solo il nome, `sudo` avvisa che non lo trova. Per questo nome e file cambiano nello stesso comando. Se `/etc/network/interfaces` non esiste, la rete la gestisce un altro servizio: fermati e chiedi.

**4. Il punto di partenza.**

> [!example]- Sul Mac
> ```sh
> make rete-spegni
> make rete-pronto
> make rete-avvia
> ping -c 2 192.168.56.10
> ssh remoto@192.168.56.10
> ```
>
> `rete-pronto` vuole le VM spente: `rete-spegni` chiede lo spegnimento e torna subito, quindi controlla con `make rete-stato`. Poi stacca il cavo NAT del client e del server e fa l'istantanea `pronto` delle tre VM. Da qui in avanti si entra dalla rete di gestione.
>
> Una VM chiusa con «Salva lo stato» non è spenta: ripartirebbe con la memoria di quel momento, e l'istantanea la conserverebbe. `rete-pronto`, `rete-istantanea`, `rete-crea` e `rete-avvia` la rifiutano e stampano il comando che butta via lo stato salvato, `VBoxManage discardstate <vm>`.

**Verifica.** Dal Mac rispondono `192.168.56.10`, `.20` e `.30`. Nel client e nel server `ip route` non mostra una rotta `default`: né il NAT, staccato, né la rete di gestione danno un'uscita.

**Da verificare al primo giro.** Che il DHCP della rete `gestione` (lo fa il framework `vmnet` di macOS, non VirtualBox) non consegni un gateway. Che la quarta scheda si chiami `enp0s10` (`ip -br link`). Quale servizio gestisce la rete su Debian. I nomi dei pacchetti di Arch e Debian, se uno non si trova. Sulla Arch, se `systemd-networkd-wait-online` fa aspettare l'avvio come sulla Rocky, per via di `20-wired.network` su `enp0s9`.

Già provato in emulazione, con una Rocky 9.9 da immagine cloud e le schede negli slot di VirtualBox: le schede si chiamano `enp0s3`, `enp0s8` ed `enp0s9`; i pacchetti della Rocky si trovano tutti; partendo da una 9.9 `dnf` installa solo i pacchetti nuovi e le loro dipendenze; `nmcli connection delete labnet` senza il profilo esce con un errore e non cambia niente; dopo un riavvio vince `gestione`, e nessuna rotta `default` arriva da `enp0s8`. Da confermare sul Mac.

**5. Il secondo client, prima della lezione 05.** `net-arch2` riceve solo ciò che serve per entrarci dalla rete di gestione: il nome e un indirizzo fisso su `enp0s8`. Il resto rimane come nel clone, perché è l'argomento della lezione. Si fa da soli con lei, a VM spente.

> [!example]- Sul Mac: crearla, se manca, e accenderla
> ```sh
> make rete-spegni
> make rete-stato
> ```
>
> Quando `rete-stato` dà tutte `poweroff`:
>
> ```sh
> make rete-crea
> QUALI=net-arch2 make rete-avvia
> ssh -p 2240 remoto@127.0.0.1
> ```
>
> Se il banco è nato quando le VM erano tre, `rete-crea` aggiunge la quarta e lascia le altre com'erano, istantanee comprese. Se `net-arch2` c'è già non cambia niente.
>
> SSH non ha mai visto `[127.0.0.1]:2240` e chiede conferma. Leggi il messaggio per intero prima di rispondere `yes`: dice qualcosa che nella lezione 05 torna.

> [!example]- Sulla `net-arch2`, come root
> ```sh
> hostnamectl hostname net-arch2
> rm -f /etc/systemd/network/10-labnet.network
> printf '[Match]\nName=enp0s8\n\n[Network]\nAddress=192.168.56.40/24\n' \
>     > /etc/systemd/network/10-gestione.network
> networkctl reload
> ip -br addr show enp0s8
> poweroff
> ```

> [!example]- Sul Mac, quando `make rete-stato` la dà spenta
> ```sh
> QUALI=net-arch2 make rete-pronto
> make rete-stato
> ```
>
> `rete-pronto` stacca il suo cavo NAT e fa la sua istantanea `pronto`, da cui può ripartire anche da sola: `QUALI=net-arch2 make rete-ripristina`.

### Tornare allo stato di partenza

Ogni lezione dice in testa da quale stato parte e, in fondo, come tornarci. Il guasto si toglie con i comandi della lezione, così impari anche la riparazione. Le configurazioni rese permanenti restano per la lezione dopo. Se qualcosa resta storto, si riparte dall'istantanea fatta all'inizio della lezione.

### Smontare il banco

Quando il banco non serve più, nell'ordine:

> [!example]- Sul Mac
> ```sh
> make rete-distruggi
> VBoxManage snapshot lab-arch delete base-rete
> VBoxManage snapshot lab-rocky delete base-rete
> VBoxManage snapshot deb-base delete base-rete
> VBoxManage hostonlynet remove --name=gestione
> ```
>
> `rete-distruggi` elenca le VM del banco che trova, `net-arch2` compresa se l'hai creata, e chiede conferma. Con `QUALI=net-arch2` cancella solo lei; un nome che non è del banco lo rifiuta.
>
> Prima i cloni, poi l'istantanea da cui nascono: finché esiste un clone collegato, l'istantanea della sua VM di partenza non si tocca. `base-rete` di `lab-arch` regge due cloni, `net-arch` e `net-arch2`.

## La mappa

**Base** è la topologia completa del disegno: `arch` ─ `lan` ─ `debian` ─ `srv` ─ `rocky`, con l'uscita NAT sul router.

| Ordine | # | Lezione | Il caso pratico | Topologia | Prerequisiti | Stato |
|---|---|---|---|---|---|---|
| 1 | 01 | [[01-un-cavo\|Due macchine, un cavo]] | Due server nuovi nello stesso armadio non si vedono | `arch` ─ `lan` ─ `rocky` | [[laboratorio-vm-headless-ssh\|VM senza interfaccia]], [[ip-addr\|Leggere ip addr]] | — |
| 2 | 02 | [[02-indirizzi-maschere\|Indirizzi e maschere]] | Il server nuovo risponde a tutti, tranne a uno | come la 01 | 01; consigliato [[14-aritmetica\|Scripting 14]], problema 1 | — |
| 3 | 03 | [[03-il-router\|Il router]] | Due reti in filiale: i pacchetti partono e non tornano | base, senza NAT | 02; [[27-rotte-ping\|Scripting 27]], problema 0 | — |
| 4 | 04 | [[04-il-nat\|Il NAT fatto da te]] | L'ufficio esce su internet con un solo indirizzo | base | 03; [[nat-port-forwarding\|NAT e inoltro di porta]] | — |
| 5 | 05 | [[05-dhcp\|DHCP]] | Il portatile clonato prende l'indirizzo di un altro | base più `arch2`; `rocky` spenta | 04 | — |
| 6 | 06 | [[06-dns\|DNS]] | Con l'indirizzo il sito si apre, con il nome no | base | 05; [[nss-utenti\|Le fonti degli utenti]] | — |
| 7 | 07 | [[07-porte-tcp-udp\|Porte, TCP e UDP]] | Il servizio è acceso, ma da fuori non risponde | base | 06; [[ss-porte\|Leggere ss]] | — |
| 8 | — | [[laboratorio-port-scanner\|Port scanner con nc]] | L'esercizio del tutor: cosa è raggiungibile? | la sua: `rock_clone` e `deb_clone` su `labnet` | 07 | — |
| 9 | 08 | [[08-firewall\|Il firewall]] | Chiudere tutto tranne web e SSH, senza chiudersi fuori | base | 07, port scanner | — |
| 10 | 09 | [[09-mtu\|MTU]] | SSH entra, ma la copia di un file grande si blocca | base, `srv` con MTU più piccola | 08 | — |
| 11 | 10 | IPv6 | Il server ha un indirizzo che nessuno ha configurato | base, anche in IPv6 | 08 | — |
| 12 | 11 | SSH: salti e tunnel | Il database ascolta solo in locale e il firewall non si tocca | Mac ─ `debian` ─ `rocky` | 08; [[ssh\|Come funziona SSH]] | — |
| 13 | 12 | La rete dei container | Il container parte, ma non esce su internet | solo `debian`, con namespace | 04; [[namespaces-cgroups\|Namespaces e cgroups]] | — |
| 14 | 13 | Lunedì mattina: non va niente | Più guasti insieme, e nessuno sa quali | base | tutte; [[27-rotte-ping\|Scripting 27]], problema 3 | — |

## Le lezioni

**01 — Due macchine, un cavo.** Ethernet e indirizzi MAC, ARP che trova il MAC di un indirizzo IP, `ip link`, `ip neigh` e `tcpdump -e`. Le reti di VirtualBox (NAT, interna, host-only) e chi vede chi, Mac compreso.
*Perché qui:* è la rete più piccola possibile. Tutto il resto poggia su questo livello, e un cavo staccato è il primo guasto da escludere.

**02 — Indirizzi e maschere.** Indirizzo, prefisso e maschera, rete e broadcast. Come il kernel decide se una destinazione è sul cavo o va consegnata a un gateway (`ip route get`), e da quale indirizzo parte un pacchetto quando una scheda ne ha più d'uno.
*Perché qui:* con due macchine sullo stesso cavo l'effetto di una maschera sbagliata si vede da solo, senza router di mezzo.

**03 — Il router.** L'inoltro dei pacchetti (`ip_forward`), le rotte statiche e il gateway predefinito, il TTL e `traceroute`. Un pacchetto deve anche tornare.
*Perché qui:* servono due reti con le maschere giuste (02) per avere qualcosa da instradare. Debian entra in scena come router.

**04 — Il NAT fatto da te.** Il `masquerade` di nftables, la tabella delle connessioni (*conntrack*), le porte effimere. È ciò che VirtualBox fa per te in modalità NAT.
*Perché qui:* il router c'è (03), e le reti private devono uscire su internet con un solo indirizzo.

**05 — DHCP.** Il dialogo fra client e server visto con `tcpdump`, il *lease*, chi consegna indirizzo, gateway e DNS. Il `machine-id`, che i cloni si portano dietro.
*Perché qui:* finora gli indirizzi li hai scritti a mano. Ora il router fa uscire tutti (04) e può anche distribuirli.

**06 — DNS.** Il risolutore, `/etc/resolv.conf`, `systemd-resolved`, `dig` e `getent hosts`, i record A e PTR, `nsswitch.conf`. Due TTL con lo stesso nome che misurano cose diverse.
*Perché qui:* il DHCP consegna anche il server DNS (05). I nomi sono l'ultimo pezzo che manca per «andare su internet».

**07 — Porte, TCP e UDP.** Socket e porte, la stretta di mano a tre vie, il `RST`, UDP senza connessione. Un servizio in ascolto su `127.0.0.1` o su `0.0.0.0`.
*Perché qui:* rete, rotte e nomi funzionano: resta il servizio. Subito dopo viene il port scanner, che si regge proprio su questa lezione.

**Il port scanner.** L'esercizio del tutor, così com'è: lo script che prova le porte una per una.
*Perché qui:* dopo la 07 sai cosa succede su una porta aperta, chiusa o filtrata, e il suo passo 9 apre la lezione sul firewall. Dopo questa tappa si può fare anche [[21-rete|Scripting 21]].

**08 — Il firewall.** Netfilter e nftables: tabelle, catene, *hook*, policy e stato delle connessioni. Provare una regola da lontano con il ritorno automatico. `firewalld` e le zone su Rocky. `DROP` contro `REJECT`.
*Perché qui:* dal port scanner sai riconoscere una porta filtrata. Ora il filtro lo scrivi tu, sul router e sul server.

**09 — MTU.** La dimensione massima di un pacchetto, trovata a mano e con `tracepath`, la frammentazione, il bit DF, la *Path MTU Discovery* e l'MSS. Perché bloccare tutto l'ICMP rompe le connessioni. Tre rimedi, e come si sceglie.
*Perché qui:* il guasto nasce dall'incontro di un collegamento più stretto con un firewall (08) troppo zelante.

**10 — IPv6.** Gli indirizzi IPv6, il *link-local*, SLAAC, NDP al posto di ARP, gli annunci del router. Un firewall scritto solo per IPv4.
*Perché qui:* rifà in IPv6 la strada delle lezioni 01-08, quindi si capisce per confronto.

**11 — SSH: salti e tunnel.** `ProxyJump` e il bastione, i tunnel locali, remoti e dinamici (`-L`, `-R`, `-D`), `~/.ssh/config`. Di nuovo le virgolette lette da due shell.
*Perché qui:* firewall (08) e servizi solo locali (07) creano proprio i casi in cui serve un tunnel.

**12 — La rete dei container.** Namespace di rete, coppie `veth`, bridge e NAT: ciò che fanno Docker e Podman, costruito a mano.
*Perché qui:* rimette insieme cavo (01), router (03) e NAT (04) dentro una sola macchina, e prepara ai container.

**13 — Lunedì mattina: non va niente.** Il progetto finale: più guasti insieme, da trovare dal basso verso l'alto, con un rapporto d'incidente scritto.
*Perché qui:* tutti i guasti delle lezioni, senza sapere quali sono né quanti.

## Come funziona una lezione

1. **La topologia:** in testa, lo schema di VM, schede, reti e indirizzi, e lo stato da cui si parte.
2. **Ogni passo:** la Situazione e il riquadro **Il contesto**, che racconta dove si incontra il caso nel lavoro vero e scioglie le parole del mestiere. Poi la previsione, la domanda e i comandi, chiusi in riquadri divisi per macchina («sul Mac», «sul router»...). Infine la verifica.
3. **Il guasto:** lo prepara il kit con `LEZIONE=NN make rete-guasto`, senza mostrarti cosa cambia. Gli script in `lab/networking/guasti/` sono le soluzioni: non aprirli prima. Gli indizi sono domande chiuse in riquadri, dal più lontano al più vicino alla soluzione.
4. **Dopo:** le domande finali ti fanno spiegare ciò che hai visto.
5. **Il ritorno:** come togliere il guasto e tornare allo stato di partenza.
6. **Diario e Sintesi:** si riempiono durante la lezione.

I concetti riusabili vanno nelle note di [[mappa-networking|Networking]], i termini nuovi nel [[glossario|Glossario]].

## Le fonti

| Fonte | Versione | Per cosa |
|---|---|---|
| [VirtualBox User Guide](https://download.virtualbox.org/virtualbox/7.2.22/UserManual.pdf) | 7.2.22, ottobre 2026 | Modalità di rete (cap. 9), `clonevm` (15.8), `hostonlynet` (15.27), limiti su macOS (13.7.9) |
| Pagine di manuale, [man7.org](https://man7.org/linux/man-pages/) e quelle delle VM | quelle installate | `ip`, `ip-route`, `ip-neighbour`, `ss`, `nft`, `tcpdump`, `nmcli`, `systemd.network`, `dnsmasq` |
| Arch Wiki: *Network configuration*, *Ethernet*, *systemd-networkd*, *nftables* | dicembre 2026 | Il client Arch e nftables |
| Rocky Documentation: *Network Configuration*; *Rocky Linux Admin Guide*, cap. 13 | Rocky 10; esempi di Rocky 8 | NetworkManager e `nmcli` sul server |
| [Debian Reference, cap. 5](https://www.debian.org/doc/manuals/debian-reference/ch05.en.html) | — | La rete di Debian, il router |
| RFC 826, 791, 792, 1918, 4632, 2131, 1034, 1035, 768, 9293, 3022, 1191, 8200, 4861, 4862 | — | Definizioni e nomi: ARP, IPv4, ICMP, indirizzi privati, CIDR, DHCP, DNS, UDP, TCP, NAT, PMTUD, IPv6, NDP, SLAAC |
| [Beej's Guide to Network Concepts](https://beej.us/guide/bgnet0/), [Computer Networks: A Systems Approach](https://book.systemsapproach.org/), [An Introduction to Computer Networks](https://intronetworks.cs.luc.edu/) | — | Spiegazioni e storia |
| [Laboratori Wireshark di Kurose e Ross](https://gaia.cs.umass.edu/kurose_ross/wireshark.php), [iximiuz](https://iximiuz.com/en/posts/container-networking-is-simple/), [wiki di nftables](https://wiki.nftables.org/) | — | Spunti per esercizi e per la lezione 12 |

Ogni lezione cita fra i riferimenti le pagine che ha usato. I testi non sono copiati: sono riassunti con parole mie, con il rimando alla fonte.

### Da sapere sulle fonti

| Cosa | Come stanno le cose |
|---|---|
| Versione di VirtualBox | Il percorso segue la 7.2.22, l'ultima, che ha un pacchetto per Mac Intel. La 7.2 su Intel richiede macOS 13 (Ventura) o successivo: lo dice `sw_vers`. Con un macOS più vecchio serve la 7.1, il cui manuale dice le stesse cose nelle parti sulla rete |
| Host-only su macOS | Il manuale dice di usare le *host-only network* al posto delle *host-only adapter*, che restano solo per compatibilità. L'esempio da riga di comando, però, è quello vecchio (`--nicN=hostonly`). Per le reti nuove l'opzione è `--nicN=hostonlynet --host-only-netN=<nome>`, dalla sinossi di `modifyvm` |
| Indirizzi host-only | Il manuale limita le *host-only adapter* a `192.168.56.0/21`, salvo `/etc/vbox/networks.conf`, e non dice se il limite vale anche per le *host-only network*. La rete `gestione` resta dentro quell'intervallo, così la domanda non si pone |
| Rocky | La VM è una 9.8. La guida *Network Configuration* parla di Rocky 10, dove i file `ifcfg` non esistono più. L'*Admin Guide*, al capitolo 13, mostra esempi di Rocky 8 con `ifcfg` in `network-scripts`. Su Rocky 9 si verifica sulla VM |
| Debian | Quale servizio configura la rete dopo un'installazione netinst senza desktop si verifica su `deb-base` |
| Nomi delle schede | `enp0s3`, `enp0s8`, `enp0s9` ed `enp0s10` per le schede da 1 a 4 sono i nomi attesi: si verificano con `ip -br link` |
| Rete interna su macOS | Non funziona fra VM avviate da utenti diversi del Mac: le VM vanno accese tutte dallo stesso utente |

---

↑ [[00-home|Home]] · [[mappa-networking|Networking]] · [[scripting/00-percorso|Scripting — Il percorso]]
