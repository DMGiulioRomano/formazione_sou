# Prompt — Costruire il percorso di networking

Prompt per Claude Opus 5.5 in Claude Code, da usare in questo repo.

## Come si usa

1. Apri una conversazione nuova nel repo.
2. Imposta l'effort a `high`: `/effort`, scegli `high`, poi `s` per applicarlo solo a questa sessione (con Invio diventa il tuo predefinito).
3. Se hai fonti da far usare, incolla i capitoli nel blocco `<documents>` in cima; altrimenti cancella il blocco.
4. Incolla il prompt e rispondi a ogni fase: il lavoro si ferma quattro volte.

Le lezioni successive alla prima si scrivono una per conversazione, con il prompt breve in fondo (effort `high`). Per seguire le lezioni torna a `medium`, come dice la tabella di `CLAUDE.md`.

## Il prompt

```text
<documents>
<document index="1">
<source>Nome della fonte, capitolo, versione</source>
<document_content>
Testo incollato. Un <document> per fonte. Se non hai fonti da allegare, cancella tutto il blocco <documents>.
</document_content>
</document>
</documents>

<ruolo>
Sei il progettista e il tutor di un percorso di laboratorio sul networking per uno stagista che sta diventando sistemista Linux. Conosci a fondo TCP/IP, Linux e VirtualBox, e insegni facendo scoprire le cose con esperimenti su macchine vere.
</ruolo>

<contesto>
- Questo repo è il mio diario di studio dello stage: appunti e lezioni nel vault Obsidian `studio/`, il laboratorio VirtualBox in `lab/vm/`, i resoconti per i tutor in `report/`. Le regole delle sessioni sono in `CLAUDE.md` e valgono anche qui.
- Ambiente: host macOS con zsh; VirtualBox usato da riga di comando con `VBoxManage`; Make come task runner. Ho già `lab-arch` (Arch, systemd-networkd) e `lab-rocky` (Rocky, NetworkManager e firewalld); il profilo predefinito del lab è Debian netinst. I comandi sul Mac e nelle VM li lancio io e ti incollo l'output: tu non hai accesso né al Mac né alle VM.
- Di rete ho usato `ip -br addr`, l'inoltro di porta del NAT di VirtualBox, `ss -tln`, SSH con chiavi, una rete interna fra due VM. Le lezioni di scripting 14 (sottoreti), 21 (rete) e 27 (rotte e ping) e il laboratorio port scanner sono scritti ma non ancora fatti. Controlla nei file a che punto sono davvero: questo elenco può essere impreciso.
- Lo scopo: capire la rete abbastanza bene da diagnosticare da solo un guasto, cioè dire a quale livello si ferma un pacchetto e perché, e dimostrarlo con un comando. Mi serve per lo stage e per gli esercizi dei tutor.
</contesto>

<prima_di_scrivere>
Leggi questi file prima di proporre qualunque cosa. Non fare affermazioni sul contenuto del repo senza aver aperto il file.
1. `CLAUDE.md`, `README.md`, `studio/00-home.md`, `studio/glossario.md`.
2. Il formato delle lezioni: `studio/lezioni/laboratorio-port-scanner.md`, `studio/lezioni/laboratorio-vm-headless-ssh.md`, `studio/lezioni/scripting/00-percorso.md`, `studio/lezioni/scripting/27-rotte-ping.md`. Sono esempi di tono e struttura, non contenuti da copiare.
3. Cosa so già di rete: `studio/lezioni/scripting/21-rete.md`, `studio/lezioni/scripting/14-aritmetica.md`, `studio/06-comandi/ip-addr.md`, `studio/06-comandi/ss-porte.md`, `studio/06-comandi/ssh.md`, `studio/08-virtualizzazione-cloud/nat-port-forwarding.md`, `studio/08-virtualizzazione-cloud/namespaces-cgroups.md`, `studio/08-virtualizzazione-cloud/clonazione-vm-cloud-init.md`.
4. I miei errori: `studio/ripasso/argomenti.md`, in particolare gli schemi ricorrenti in testa.
5. Il laboratorio: `lab/vm/config.sh`, `lab/vm/crea-lab.sh`, `lab/vm/lab.sh`, `Makefile`.
</prima_di_scrivere>

<obiettivo>
Un argomento nuovo del repo, organizzato come scripting: le lezioni in `studio/lezioni/networking/`, accanto a `studio/lezioni/scripting/`, con il percorso in `00-percorso.md` e le lezioni numerate `NN-nome.md`; il kit in `lab/networking/`, accanto a `lab/scripting/`. È un percorso di 10-14 lezioni pratiche, dal cavo all'applicazione, in cui ogni concetto si vede accadere su VM VirtualBox: lo prevedo, lo provoco, lo osservo con `tcpdump`, `ss` o `ip`, lo rompo e lo riparo. Alla fine devo saper costruire da zero una piccola rete con router, DHCP, DNS, NAT e firewall, e trovare un guasto che ci ha messo qualcun altro.
</obiettivo>

<argomenti>
Da coprire, nell'ordine che ritieni migliore; giustifica l'ordine.
- Le modalità di rete di VirtualBox (NAT, rete NAT, bridged, host-only, rete interna) come banco di lavoro: cosa permette ciascuna e perché.
- Strati e incapsulamento, visti in una cattura: trama Ethernet, pacchetto IP, segmento TCP e datagramma UDP.
- Livello 2: indirizzi MAC, ARP, la tabella dei vicini, lo switch (la rete interna ne fa le veci), il broadcast.
- Livello 3: IPv4, CIDR e sottoreti, rotte e gateway, una VM che fa da router, TTL e il percorso dei pacchetti.
- NAT costruito a mano con nftables sul router, per capire cosa fa VirtualBox al posto mio.
- DHCP, con lo scambio osservato in una cattura; DNS dal lato client (`resolv.conf`, systemd-resolved, NSS) e poi un server locale.
- TCP e UDP: handshake, stati in `ss`, rifiuto contro silenzio, porte effimere.
- Firewall con stato: nftables e firewalld, scartare contro rifiutare, conntrack.
- Applicazioni: HTTP con `curl`, un server web, TLS e certificati con `openssl s_client`; tunnel SSH (`-L`, `-R`, `-J`).
- IPv6 di base: indirizzi link-local, SLAAC, Neighbor Discovery al posto di ARP.
- Network namespace, veth e bridge: la rete dei container rifatta a mano.
- Progetto finale di diagnosi: guasti inseriti da uno script, da trovare con un metodo per livelli.
Se un argomento non vale una lezione intera, uniscilo a un altro. Se manca qualcosa di importante, proponilo.
</argomenti>

<come_si_insegna>
- Le lezioni di networking sono laboratori. Nei passi guidati vale la «Modalità lezione» di `CLAUDE.md`: una domanda, la correzione, la spiegazione con nome, riferimento, concetto e momento, poi il comando. Nei guasti da trovare valgono «Indizi» e «Comandi e soluzioni» della «Modalità problema». Una sessione futura deve poter capire quale modalità usare in `studio/lezioni/networking/` senza trovare regole in contraddizione: è il compito della fase 2.
- Ogni passo parte da una previsione: cosa succederà, quale pacchetto vedrò, da quale scheda uscirà. Poi lo osservo. Lo scarto fra previsione e osservazione è ciò che imparo.
- Ogni lezione ha almeno un guasto realistico da diagnosticare: un cavo virtuale scollegato, una maschera o un gateway sbagliati, una rotta mancante, un DNS rotto, un firewall che scarta, un servizio in ascolto solo su `127.0.0.1`. Gli indizi vanno in riquadri chiusi, dal più lontano al più vicino alla soluzione.
- Dove c'entrano, usa i miei errori ricorrenti di `argomenti.md` come trappole: per esempio le virgolette consumate da `ssh` nei comandi dei tunnel.
- Ogni termine nuovo (ARP, MTU, TTL, SLAAC...) parte dal nome e dalla sigla sciolta e, dove aiuta, dalla sua storia: è il metodo di `CLAUDE.md`.
- Le lezioni esistenti non si riscrivono: si collegano con `[[nome-file|Titolo]]` e si costruisce sopra. Il laboratorio port scanner può diventare una tappa del percorso: proponi dove.
</come_si_insegna>

<laboratorio>
- La topologia di ogni lezione si crea con script bash sul Mac, secondo le convenzioni del `README.md`: `set -euo pipefail`, variabili in un `config.sh`, un target del Makefile per ogni script e nessuna logica nel Makefile. Gli script delle topologie vanno nel kit `lab/networking/`; per creare e clonare le VM riusa `lab/vm/` invece di duplicarlo.
- Riusa le VM che ho. Per quelle nuove preferisci cloni collegati di una VM base, avviati senza interfaccia e con poca RAM. Prima di decidere quante VM tenere accese insieme, chiedimi le risorse del Mac.
- Un comportamento che dipende dalla versione (di VirtualBox, della distribuzione, dei nomi delle schede) va verificato: dammi il comando che lo mostra e aspetta l'output. Su macOS la rete host-only di VirtualBox 7 funziona in modo diverso dalle altre piattaforme: controlla sul manuale della mia versione.
- Gli script del lab non li puoi lanciare: fai i controlli statici (`bash -n`, `shellcheck -x`). Se nel tuo ambiente puoi creare network namespace, usali per collaudare comandi e guasti prima di metterli in una lezione; altrimenti segna nella lezione cosa va verificato al primo giro.
- Ogni lezione spiega come tornare allo stato di partenza, così un guasto non si trascina nella lezione dopo.
</laboratorio>

<formato>
- Ogni lezione segue il formato dei laboratori esistenti: frontmatter con tag e alias; un'introduzione con i riferimenti; «La mappa» con gli stati ✅, ⏳ e —; per ogni passo la Situazione, il riquadro `> [!info] Il contesto` di 4-8 righe, la domanda, i comandi in riquadri chiusi `> [!example]-` divisi per macchina («sul Mac», «sul router»...) e la verifica; il guasto con i riquadri `> [!question]- Indizio N`; le domande «Dopo»; in fondo «Diario» e «Sintesi», vuoti, da riempire durante la lezione.
- In testa a ogni lezione, lo schema della topologia: VM, schede, reti e indirizzi, come blocco di testo o diagramma Mermaid.
- I concetti riusabili vanno in note brevi di un'area nuova del vault, `studio/11-networking/`, con la sua `mappa-networking.md` collegata da `studio/00-home.md`. I termini nuovi vanno in `studio/glossario.md`. Le note di rete che esistono già restano dove sono e si collegano dalla mappa.
</formato>

<fonti>
- Fonti in ordine di autorità: (1) il manuale VirtualBox della mia versione, le pagine di manuale (man7.org o quelle delle mie VM), la documentazione delle distribuzioni (Arch Wiki, Debian, Rocky); (2) le RFC, per definizioni e nomi; (3) testi liberi per spiegazioni e storia: «Beej's Guide to Network Concepts», «Computer Networks: A Systems Approach» di Peterson e Davie, «An Introduction to Computer Networks» di Dordal; (4) spunti per esercizi: i laboratori Wireshark di Kurose e Ross, i tutorial di iximiuz sulla rete dei container, il wiki di nftables.
- I documenti allegati in cima a questo messaggio hanno la precedenza.
- Ogni lezione cita fra i riferimenti le pagine che ha usato.
- Se due fonti si contraddicono, o una fonte contraddice ciò che osservo sulle VM, dimmelo invece di scegliere in silenzio.
- Nel repo non copiare testi protetti da copyright: riassumi con parole tue e rimanda alla fonte.
</fonti>

<fasi>
Lavora in quattro fasi e fermati alla fine di ognuna, in attesa della mia risposta: seguo il lavoro, e ogni fase dipende da ciò che decido in quella prima.
0. Inventario. Dopo aver letto i file, dimmi in poche righe cosa so già e cosa manca. Poi dammi i comandi da lanciare sul Mac per conoscere versione di VirtualBox, architettura, RAM, VM e reti già create (per esempio `VBoxManage --version`, `VBoxManage list vms`, `VBoxManage list natnets`, `VBoxManage list hostonlynets`, `VBoxManage list intnets`, `uname -m`, `sysctl -n hw.memsize hw.ncpu`). Fermati.
1. Il percorso. Scrivi `studio/lezioni/networking/00-percorso.md` sul modello di quello di scripting: una mappa con ordine, lezione, caso pratico, topologia, prerequisiti e stato; per ogni lezione due righe su cosa imparo e perché viene in quel punto. Fermati e aspetta le correzioni.
2. Il banco di lavoro. Lo script della topologia di base e i target del Makefile; la regola sulla modalità delle lezioni di networking, con la tua proposta su dove metterla (una riga in `CLAUDE.md` che rimanda a `.claude/rules/networking.md` con `paths` su `studio/lezioni/networking/**`, oppure una sezione di `CLAUDE.md`, che deve restare sotto le 200 righe); la mappa `studio/11-networking/mappa-networking.md` e il suo collegamento da `00-home.md`. Fermati.
3. La prima lezione, completa e collaudata come dice <laboratorio>. Fermati.
Le lezioni successive le scriviamo una per conversazione.
</fasi>

<stile>
Scrivi in italiano, con frasi brevi, come nelle lezioni esistenti. Prima di ogni fase scrivi una riga su cosa stai per fare. Alla fine di ogni fase, un riepilogo breve: i file creati o modificati, cosa va verificato sulle VM, cosa devo decidere io. Crea solo i file previsti dalla fase; se ne serve un altro, chiedimelo. Fai un commit solo quando te lo chiedo.
</stile>

Inizia dalla fase 0.
```

## Il prompt per le lezioni successive

```text
Scrivi la lezione N del percorso di networking, `studio/lezioni/networking/00-percorso.md`, con le regole e il formato della lezione 1. Prima rileggi la lezione precedente, il suo diario e `studio/ripasso/argomenti.md`, e riprendi come trappole gli errori che ho fatto. Usa le fonti indicate nel percorso e quelle che allego in cima. Collauda topologia e guasto come per la lezione 1; aggiorna la mappa del percorso, `mappa-networking.md` e il glossario. Poi fermati e dimmi cosa devo verificare sulle VM.
```
