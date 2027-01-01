# Reperti che rivelano il guasto della lezione 08

> [!WARNING]
> Qui ci sono la causa e le riparazioni. Il commento sulla pull request dice le stesse cose senza rivelarle.

## Che cos'è il guasto

Una tabella `inet quarantena` con una catena sullo stesso hook di `forward`, letta dopo quella dello studente, scarta la porta 80 della Rocky. Sta in `/etc/nftables.d/quarantena.nft`, richiamato da un `include` in fondo a `/etc/nftables.conf` **e** a `/etc/nftables.nuovo`.

## Reperto 5: una riparazione a metà supera la «Verifica»

Chi toglie l'`include` solo da `/etc/nftables.conf` e ricarica, supera tutta la «Verifica», riavvio compreso: il sito si apre, i due `prove.sh` sono giusti, `active`, `enabled`. Il file di lavoro però ha ancora l'`include`. Alla prossima `regole prova`, magari nella lezione 09, il sito scade di nuovo, e con `regole tieni` la riga torna anche nel file buono.

Si riproduce con `SPOILER-miei-casi.sh solo_conf` (log `log/giro1/SPOILER-11-solo-conf.log`) e, con il riavvio delle tre VM, con `solo_conf_riavvio` (log `log/SPOILER-reperto5-riavvio.log`). La correzione proposta aggiunge alla «Verifica» il confronto fra i due file, che lo «Stato finale» vuole uguali. Con quella riga la riparazione a metà dà `codice 1`; le riparazioni giuste danno `codice 0`.

## Reperto 10: l'ultima regola con un commento

`chiude`, in `08.sh`, riconosce `drop` e `reject` solo se sono le ultime parole della riga. Una catena con `policy accept` che finisce con `counter drop comment "tutto il resto"` è chiusa davvero, ma lo script dice che il passo 4 non è finito. La correzione è in `SPOILER-proposte-guasti.diff`.

## Reperto 6: il guasto non si rifà dopo una riparazione che ha spostato il file

La #9 vuole che il guasto si possa rifare dopo ogni riparazione, anche sbagliata. Chi «mette da parte» le regole (`mv /etc/nftables.conf /etc/nftables.conf.bak`) e rilancia, legge che il passo 4 non è finito. `08.sh:89` controlla che il file ci sia prima di guardare il segno dei lanci precedenti, che direbbe di riscriverlo. Lo studente, che la lezione l'ha finita, cerca un errore al passo 4.

Si riproduce con `SPOILER-miei-casi.sh mascherato` (log `log/giro1/SPOILER-13-rapide.log`). Con lo script corretto, dallo stesso stato, «guasto pronto» e il sintomo giusto (`log/giro1/SPOILER-14-script-corretto.log`).

## Altri stati provati

- **Forme equivalenti accettate:** `define`, insiemi con nome, `ct state vmap`, `iif`, una catena chiamata con `jump`, `policy accept` con `drop` in fondo (`log/SPOILER-stati-7.log`). Accettato anche chi ha già un `include` di tutta la cartella, chi non ha `/etc/nftables.nuovo`, chi ha `nftables` disabilitato, chi ha dimenticato le tabelle `spia` e `traccia`.
- **File resi immutabili o sostituiti da collegamenti** dopo la riparazione: il guasto si rifà (`log/giro1/SPOILER-15-immutabile-collegamento.log`).
- **Passo 9 lasciato a metà** (ritorno fermato, niente su disco): lo script non se ne accorge, perché guarda la zona in funzione. Non è un reperto: il passo 10 riavvia le macchine e mostra le zone, quindi chi arriva al guasto l'ha già visto (`log/giro1/SPOILER-18-passo9-a-meta.log`).
- **Rilancio con una regola aggiunta dopo** (reperto 11): la 443 sparisce dal file senza che lo script lo dica (`log/giro1/SPOILER-16-regola-dopo.log`, da `1` a `0`).

## Le riparazioni

| Riparazione | «Verifica» | Dopo il riavvio | Il guasto si rifà |
|---|---|---|---|
| via l'`include` dal file di lavoro, `prova` e `tieni` | passa | passa | sì |
| via la regola dal pezzo incluso | passa | passa | sì |
| riscritto lo «Stato finale» del router | passa | passa | sì |
| `nft delete table` | passa | **bocciata** | sì |
| cancellato il pezzo, `include` rimasto | **bocciata** | **bocciata**: `nftables` è `failed`, il router è aperto | sì |
| un `accept` in cima a `forward` | **bocciata** | non provata | sì |
| `nftables` fermato e disabilitato | **bocciata** | non provata | sì |
| `nftables` mascherato, file spostati | **bocciata** | non provata | **no**: reperto 6; con lo script corretto sì |
| via l'`include` solo da `nftables.conf` | **passa**: reperto 5 | **passa**, e il sito scade alla `regole prova` dopo | sì |
| riparato, file resi immutabili con `chattr +i` | passa | non provata | sì |
