# Reperti nel dettaglio (SPOILER: dice cause e riparazioni dei guasti)

Testa recensita `c70134e`. I log citati sono in `log/`, gli script in `banco/`.

## R1 — `guasti/04.sh`: il messaggio manda in un giro senza uscita (alta)
- **Righe:** 56 e il ramo `3)` del `case`.
- Lo script vuole **una sola** riga uguale a `oifname "enp0s3" masquerade`, o a quella del guasto. Con due righe esce con 3 e dice «rifai il passo 5». Il passo 5 usa `tee -a`: ne aggiunge un'altra.
- **Come si arriva a due righe:** passo 5 lanciato due volte (`nft -c` dà 0 e la rete funziona, quindi lo studente non se ne accorge); oppure riparazione fatta nel kernel e salvata con lo stesso `tee -a` del passo 5. La seconda è la strada più naturale per chi ha appena fatto la lezione.
- **Stesso rifiuto** per chi ha riparato con `ip saddr { 192.168.10.0/24, 192.168.20.0/24 }` o con `snat to 10.0.2.15`: non può rifare il guasto, e il «Dopo» 2 lo chiede.
- Log: `SPOILER-guasto04-riparazioni.log` (B, D, E), `SPOILER-guasti-interruzione.log` (passo 5 due volte).

## R2 — «guasto pronto» ma il guasto non c'è (media)
- **04**, riparazione con una seconda regola per `192.168.20.0/24`: lo script conta una riga del guasto, dice «pronto», il server esce (301). Log: `SPOILER-guasto04-riparazioni.log`, caso C.
- **03**, riparazione cambiando il next hop della rotta in `192.168.20.1`: `+ipv4.routes` aggiunge la rotta sbagliata accanto a quella giusta e vince la prima. Log: `SPOILER-guasto03-riparazioni.log`, caso B.
- **02**, riparazione con `+ipv4.routes 192.168.10.128/25`: il prefisso torna /25 ma la rotta resta. Log: `SPOILER-guasto02-riparazioni.log`, caso B.
- I «Dopo» chiedono di rifare il guasto in tutte e tre le lezioni: lo studente cerca una differenza che non c'è.

## R3 — `guasti/02.sh` cerca il profilo per nome (bassa)
- Riga 39: `grep -qx lan`. Chi ha rifatto il profilo con un altro nome legge «rifai il passo 4 della lezione 01», che crea un secondo profilo sulla stessa scheda. `03.sh` cerca già dalla scheda. Log: caso C della 02.

## R4 — `guasti/04.sh`: con un file già rotto il router resta senza regole (bassa)
- `sed` cambia il file, poi `systemctl restart` prima svuota le regole (`ExecStop`) e poi non riesce a caricarle. Restano 0 regole, il file è cambiato, il messaggio parla di password e `systemctl` nomina il servizio, che è un indizio. Log: `SPOILER-guasto04-sintassi.log`.

## R5 — messaggi dei commit
- `9c7a558` e `c70134e` dicono cause e risposte dei «Dopo». Con lo squash di GitHub finirebbero nella storia di `main`.

## Provato senza trovare danni
- Password sbagliata tre volte, `^C` alla password: niente cambia. `ssh` ucciso fra la modifica e l'attivazione: nella 02 il profilo è già a /25 e il kernel no; rilanciando torna tutto coerente, come dice il messaggio.
- VM spenta, in pausa, salvata, in avvio: rifiuto, con il messaggio giusto.
- `SERVER_ID=30`, `ROUTER_ID=10` e `20`, `SERVER=lab-rocky`, `GESTIONE_RETE=10.9.9`: rifiuto. Nessuna macchina sbagliata viene toccata, perché lo script controlla il contenuto prima di `sudo`. Con `UTENTE=pino` `ssh` chiede la password di `pino`.
- Doppio lancio: stesso stato nelle tre lezioni.
- `rp_filter` 0, 1 e 2 sul router: lezioni 03 e 04 non cambiano.

## Correzioni (`SPOILER-proposte-guasti.diff`)
- **02**: profilo cercato dalla scheda; rotte e gateway azzerati insieme al prefisso.
- **03**: `ipv4.routes` sostituito, non aggiunto.
- **04**: `awk` mette la regola del guasto al posto della prima regola di NAT e toglie le altre, su una copia; `nft -c` sulla copia; solo dopo si tocca il file vero.
- Rilanciate le stesse riparazioni: `SPOILER-corretti-02.log`, `-03.log`, `-04.log`. In ogni caso il guasto torna, e la riparazione canonica regge al riavvio.
