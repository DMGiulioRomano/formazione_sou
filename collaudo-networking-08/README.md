# Collaudo della lezione 08, «Il firewall»

> [!WARNING]
> I file con `SPOILER` nel nome contengono la causa del guasto e le riparazioni.

Script e log delle prove della lezione `studio/lezioni/networking/08-firewall.md`, dal branch `feat/networking-08`. Qui non c'è niente da unire a `main`.

## Il banco

È quello del branch `review/networking-07`, portato fino alla fine della lezione 07: tre VM con i sistemi veri accese da QEMU senza accelerazione hardware, un `VBoxManage` simulato, internet finto. `LAV` sceglie la cartella di lavoro, `KIT` la copia del repo da provare.

| Script | Cosa fa |
|---|---|
| `installa-deb.sh`, `prep-*.sh`, `dal-nulla.sh`, `prepara-banco.sh` | dalle immagini ufficiali alla fine della lezione 07, con i comandi delle lezioni |
| `lez08.sh`, `giro08.sh` | la lezione, con i comandi letti dal testo da `blocchi.py` e le righe dell'editor da `nft-blocco.py` |
| `flussi.sh <fase>` | **ogni flusso dell'inventario, permesso e vietato, da ogni macchina**, contro l'esito atteso in quella fase; rinnovo del DHCP compreso |
| `affermazioni08.sh` | ciò che il testo dice e che i passi non provano |
| `secondo-banco.sh`, `banco2.sh`, `coda.sh`, `B` | un secondo banco in parallelo, da una copia dei dischi, che resta acceso e prende i comandi da una coda |
| `udp-limite.sh` | perché le prove UDP di `flussi.sh` vanno prima delle altre |
| `guasto.exp`, `interrompi.exp` | lanciano `make rete-guasto` da un terminale, con le password e le interruzioni |
| `SPOILER-riparazioni08.sh` | le riparazioni del guasto, giuste e sbagliate, prima e dopo un riavvio delle tre VM |
| `SPOILER-casi08.sh` | password sbagliata o al posto della chiave, interruzioni, doppio lancio, lezione a metà di un passo, VM non pronte, che cosa resta leggibile |

## Versioni

Debian 13.8 (kernel 6.12.122, nftables 1.1.3-1, conntrack 1.4.8-2, dnsmasq 2.91-1+deb13u2, dhcpcd 10.1.0-11+deb13u5, systemd 257.13), Arch (kernel 7.3.11, systemd 263, nmap e ncat 7.993, curl 8.24.0, bind 9.20.32), Rocky 9.8 (kernel 5.14.0-687, firewalld 1.3.4-20, NetworkManager 1.54.3-2, ncat 7.92). QEMU 8.2.2 senza KVM, una CPU per VM. Il kit con bash 5 e con bash 3.2.57, quella di macOS.

## La lezione

| Giro | Log | Che cosa | Esito |
|---|---|---|---|
| 1 | `log/giro1` | la lezione intera, passi 1-10, dal testo | 49 flussi su 49 dopo i passi 5, 6, 7 (due volte), 9 e dopo il riavvio; 48 su 49 dopo il passo 4 |
| 2 | `log/giro2` | ripristino di `inizio-08`, passi 1-5 | output uguali al giro 1; trovato l'errore del passo 4 |
| 3 | `log/giro3` | ripristino di `inizio-08`, la lezione intera con il testo corretto, poi il guasto; il passo 6 rifatto (vedi sotto) | 49 su 49 dopo i passi 4, 5, 6, 7 (due volte), 9 e dopo il riavvio; guasto con il sintomo della lezione; «Tornare allo stato di partenza» con gli output del testo |
| — | `log/ogni-passo` | i flussi dopo i passi che non cambiano le regole: 1, 2, 3 e 8 | 49 su 49 dopo ognuno |
| — | `log/solo-stato-finale.log` | lo «Stato finale» da solo, su un banco fermo alla lezione 07, poi il riavvio delle tre VM | 49 su 49, prima e dopo |

**Che cosa hanno trovato i giri**, e che cosa è cambiato:

- *Passo 4, DHCP.* Con la domanda di rinnovo già partita e scartata, un secondo `networkctl renew` non manda niente. Il testo diceva di rilanciarlo. Ora usa `networkctl reconfigure`, e mostra lo stato del client. Nel giro 1 non si era visto per un difetto di `lez08.sh`: i riquadri «da root» del passo 4 non partivano.
- *Passo 4, il lato internet.* Il testo diceva che la risposta del DHCP rientra sempre con `established`. Vale per il rinnovo, non per la domanda in broadcast: quella risposta la scarta la policy, e `dhcpcd` la legge dalla scheda (`affermazioni2.log`, `ss -0lnp`).
- *Passo 3.* Il terminale bloccato si riprende più tardi del timer, per le ritrasmissioni di TCP.
- *Passo 6.* I contatori si guardavano prima di premere il tasto.
- *Passo 7.* `traceroute` dalla Arch alla Rocky non finisce più come nella lezione 03: c'è una nota.
- *Passo 10.* Il contatore in fondo a `input` non parte da zero: sono annunci IPv6 del NAT.

**Il passo 6 nel giro 3.** La prima volta i flussi hanno dato 48 su 49: SSH dalla Arch alla Rocky chiuso. Il testo era giusto, sbagliava `lez08.sh`. Prende i riquadri per numero d'ordine, e un riquadro spostato aveva cambiato i numeri: saltava quello che rimette la regola e salvava senza. Ho corretto il numero, rimesso a mano le regole di fine passo 5 (controllate con i 49 flussi, `giro3/p5-ingresso.log`) e rifatto la lezione dal passo 6. I log della prova non valida sono in `giro3-non-valido`.

I 48 su 49 del giro 1 vengono dallo script, non dalle regole. Il kernel limita gli errori ICMP verso uno stesso indirizzo, e con tante prove insieme una risposta UDP si perdeva: adesso le prove UDP vanno per prime, e «muta» vale solo dopo due tentativi. `udp-limite.sh` lo mostra.

**Un esito intermittente.** In fondo a `SPOILER-riparazioni-a.log` c'è un 46 su 49. Due differenze erano previste: avevo confrontato lo stato finale con gli esiti della fase 7. La terza no, e il comando teneva solo il totale. Dal registro del sito, che in quel giro non ha nessuna richiesta dalla Arch, era quasi di sicuro `sito-per-nome`, che ha un limite di 5 secondi. In quel minuto la Rocky era ferma: ha impiegato 24 secondi ad accettare un SSH, mentre le altre due rispondevano subito. Ho rifatto due volte la stessa sequenza, poi otto giri di fila sullo stato finale: sempre 49 su 49 (`ritorno-allo-stato-finale.log`).

## Il guasto

Tutto con la versione dello script che sta nella pull request.

- **Riparazioni giuste** (`SPOILER-riparazioni-*.log`): cinque, diverse fra loro. Ognuna provata con i 49 flussi, poi con un riavvio delle tre VM, poi di nuovo con i 49 flussi. Tutte accettate.
- **Riparazioni sbagliate** (stessi log): sei, tutte bocciate dai flussi. Quattro subito, `s2` e `s5` solo dopo il riavvio. Le quattro non le ho riavviate: nel log «dopo il riavvio 0» vuol dire che la seconda prova non c'è stata.
- **Rilancio:** ogni caso parte da come lo lascia quello prima, riparato bene o male. Lo script rimette sempre lo stesso guasto e lo stesso sintomo, e SSH dalla rete di gestione entra sempre.
- **Casi difficili** (`SPOILER-casi-*.log`): password sbagliata, accesso senza chiave SSH, Ctrl+C in cinque momenti e connessione uccisa in due, doppio lancio, VM spente, in pausa, salvate, in avvio. Ogni volta che lo script non arriva alla fine, i file e le regole del router sono quelli di prima.
- **Che cosa resta leggibile** (`SPOILER-casi-*.log`, «che cosa resta leggibile»): nel registro del router il comando compare in base64, con lo stesso passaggio di `07.sh`; in `/run` e `/tmp` resta solo il lucchetto vuoto.

**Lezione a metà di un passo.** Qui lo script aveva un difetto. Guardava il sito e SSH, ma non le altre righe di `prove.sh`. Con il DNS chiuso il nome usciva dalla cache della Arch, e lo script diceva «guasto pronto» con un sintomo che non era quello della lezione. Ora prova dalla Arch tutte le righe, più la porta del DHCP e la zona della Rocky. Fermato ai passi 3, 4, 5, 6, 7 e 9, si ferma e dice quale finire.

## Che cosa il banco non prova

Niente di VirtualBox e di macOS: sta in «Da verificare al primo giro», nella lezione. Fra le VM del banco l'IPv6 non funziona nemmeno senza regole. Che lo «Stato finale» ferma la scoperta dei vicini l'ho provato fra due namespace dentro la Debian.
