# Reperti che rivelano il guasto della lezione 08

> [!WARNING]
> Qui ci sono la causa e le riparazioni. Il commento sulla pull request dice le stesse cose senza rivelarle.

## Che cos'è il guasto

Una tabella `inet quarantena` con una catena sullo stesso hook di `forward`, letta dopo quella dello studente, scarta la porta 80 della Rocky. Sta in `/etc/nftables.d/quarantena.nft`, richiamato da un `include` in fondo a `/etc/nftables.conf` **e** a `/etc/nftables.nuovo`.

## Reperto 5: una riparazione a metà supera la «Verifica»

Chi toglie l'`include` solo da `/etc/nftables.conf` e ricarica, supera tutta la «Verifica», riavvio compreso: il sito si apre, i due `prove.sh` sono giusti, `active`, `enabled`. Il file di lavoro però ha ancora l'`include`. Alla prossima `regole prova`, magari nella lezione 09, il sito scade di nuovo, e con `regole tieni` la riga torna anche nel file buono.

Si riproduce con `SPOILER-miei-casi.sh solo_conf` (log `log/giro1/SPOILER-11-solo-conf.log`). La correzione proposta aggiunge alla «Verifica» il confronto fra i due file, che lo «Stato finale» vuole uguali. Con quella riga la riparazione a metà dà `codice 1`; le riparazioni giuste danno `codice 0`.

## Reperto 9: l'ultima regola con un commento

`chiude`, in `08.sh`, riconosce `drop` e `reject` solo se sono le ultime parole della riga. Una catena con `policy accept` che finisce con `counter drop comment "tutto il resto"` è chiusa davvero, ma lo script dice che il passo 4 non è finito. La correzione è in `SPOILER-proposte-guasti.diff`.
