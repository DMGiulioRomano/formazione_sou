# Collaudo della lezione 06 (DNS)

Script di prova e log. Non vanno in `main`. I file con `SPOILER` nel nome dicono causa e riparazione del guasto.

## Il banco

`banco/` viene da `review/networking-05` (`review-networking-05/banco/`), con percorsi e «internet» cambiati. Un `VBoxManage` simulato in Python accende con QEMU, senza KVM, le VM vere: Debian 13.8 installata dalla ISO netinst ufficiale, Arch dall'immagine cloud ufficiale, Rocky 9.8 dalla GenericCloud ufficiale, con schede, MAC e reti di `lab/networking/`.

- `internet.sh`: `1.1.1.1` è un risolutore ricorsivo vero (unbound) con sotto una radice, `com` ed `example.com` finti (nsd, zone in `dns/`). `internet_dns spento|acceso` imita la rete che blocca il DNS verso `1.1.1.1`.
- `installa-deb.sh`, `deb-preseed.cfg`, `avvia-rocky.sh`, `prep-*.sh`: dalle immagini ufficiali alle VM di partenza.
- `prepara-banco.sh`: dalle VM di partenza alla fine della lezione 05, con il kit e i comandi delle lezioni.
- `blocchi.py`, `lez05.sh`, `lez06.sh`: la lezione rifatta da studente, con i comandi letti dal testo. `lez06.sh` cattura la porta 53 sul router durante ogni passo.
- `guasto.exp`, `interrompi.exp`: `make rete-guasto` con la password digitata, o interrotto con Ctrl+C.
- `istantanee.sh`: il ritorno a `inizio-06` e lo stato finale ripreso da un'istantanea.
- `SPOILER-guasto06.sh`: riparazioni giuste e sbagliate, casi storti.


## I giri

| Log | Che cosa |
|---|---|
| `log/giro1-a.log` … `giro1-h.log` | la lezione da capo, dall'istantanea `inizio-06`, passo per passo, con il riavvio di tutte le VM al passo 7 e il sintomo del guasto |
| `log/giro2.log` | «Per rifare la lezione da capo senza spegnere niente», poi i passi 1-8, senza riavviare |
| `log/giro3-bloccato.log` | di nuovo da capo subito dopo, senza riavviare, con `1.1.1.1` bloccato in silenzio e `server=` cambiato come dice il testo |
| `log/SPOILER-guasto-*.log` | riparazioni giuste e sbagliate, casi storti dello script |
| `log/rifare-finale.log` | «Per rifare la lezione» nella forma finale del testo, lanciato due volte, poi i passi 1 e 2 |
| `log/fine.log` | `rete-ripristina` a `inizio-06`, e lo stato finale ripreso da un'istantanea |

Lo script lancia un riquadro alla volta con `bash -c` via `ssh`: le conferme interattive e il Ctrl+C dello studente le imita chi lo guida. Nel terzo giro il `getent` della Arch ai passi 1 e 2 è stato interrotto a mano, come dice il testo.

## Che cosa ha corretto nella lezione

- Passo 1: la Arch manda una domanda sola, `AAAA?`, e poi risponde dalla memoria. Il testo ne prometteva altre.
- Passo 5: senza un DNS nel profilo NetworkManager non riscrive `/etc/resolv.conf`. La prova «scritto a mano, poi sparisce» ora si fa sulla Debian, e sulla Rocky dopo aver messo il DNS nel profilo.
- Passo 7: la Debian installata dal netinst non ha `curl`. Il sito si apre dalle altre due.
- «Se rifai un passo»: anche `dnsmasq` ha una cache, per i nomi di internet.
- «Per rifare la lezione»: il riquadro della Debian, lanciato due volte, raddoppiava `port=0` e `dnsmasq` non partiva; quello della Rocky lasciava `/etc/resolv.conf` senza `nameserver`.
- Con `1.1.1.1` bloccato, `getent` sulla Arch resta fermo per minuti anche al passo 2.

## Nello script del guasto

- Interrotto con Ctrl+C in un momento preciso, diceva di rifare un passo della lezione invece di «interrotto»: il segnale adesso si gestisce dalla prima riga del programma.

## Limiti del banco

- Senza KVM una VM ci mette da due a quattro minuti ad accendersi. In un avvio su sei, dopo uno spegnimento forzato, `firewalld` sulla Rocky ha superato i 90 secondi che systemd gli concede ed è rimasto `failed`; all'avvio dopo era attivo (`log/stato-prima.log`, `log/fine.log`).
- Il Ctrl+C alla password va mandato mezzo secondo dopo il prompt: prima, `sudo` lo butta via.
- I log `SPOILER-guasto-casi*.log` sono più d'uno perché le prove sono state fermate e riprese.
