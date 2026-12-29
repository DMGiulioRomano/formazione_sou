---
paths:
  - "studio/lezioni/networking/**"
  - "lab/networking/**"
---
# Lezioni di networking

Valgono per le lezioni in `studio/lezioni/networking/` e, nella parte «Scrivere una lezione nuova», per il kit `lab/networking/`. In caso di conflitto con `CLAUDE.md` prevalgono queste. Il percorso è in `studio/lezioni/networking/00-percorso.md`.

## Quale modalità

Una lezione di networking è un laboratorio con due parti, e ogni passo dice in quale si trova.

- **Passi guidati:** vale la «Modalità lezione» di `CLAUDE.md` (Svolgimento, Se sbaglio o non so, Spiegazioni). Prima della domanda chiedi una previsione: cosa succederà, quale pacchetto vedrò, da quale scheda uscirà, chi risponderà. La previsione può contenere più domande: è un'eccezione a «una sola domanda» della Modalità lezione. Dopo il comando confronta previsione e osservazione: lo scarto è ciò che imparo.
- **Guasto:** valgono «Indizi» e «Comandi e soluzioni» della «Modalità problema», anche se quella sezione nomina solo `scripting/`. Niente soluzione, un indizio alla volta, dal più lontano al più vicino. Le domande «Dopo» arrivano a guasto risolto, una alla volta; poi la spiegazione.

## Comandi e kit

- Per i comandi sul Mac e nelle VM vale «Comandi e output» di `CLAUDE.md`. Ogni riquadro dice su quale macchina va lanciato.
- Il guasto lo prepara il kit (`LEZIONE=NN make rete-guasto`, che lancia `lab/networking/guasti/NN.sh`) senza mostrare cosa cambia. Gli script dei guasti sono l'unica eccezione alla regola «le soluzioni non vanno nel repo». Non citarne il contenuto finché non ho risolto.
- La lezione finisce con il ritorno allo stato di partenza: prima i comandi che riparano, poi, se serve, `make rete-ripristina`.

## Aggiornare gli appunti

Come nella «Modalità lezione», a ogni passo concluso, senza che te lo chieda:

- **Mappa:** gli stati ✅, ⏳ e — nella lezione e nella mappa di `00-percorso.md`.
- **Diario:** le domande numerate nel blockquote, con risposta e correzione. Per il guasto: sintomi, ipotesi, indizi usati e cosa me l'ha fatto capire, non il comando che lo ripara.
- **Concetti e termini:** i concetti riusabili in note brevi di `studio/11-networking/`, collegate dalla lezione e da `mappa-networking.md`; i termini nuovi in `studio/glossario.md`. Per il guasto, solo dopo che l'ho scoperto. Le note di rete che esistono già (`ip-addr`, `ss-porte`, `ssh`, `nat-port-forwarding`) restano dove sono.
- **Sintesi:** a lezione finita, da scrivere insieme, partendo dalle mie parole.

## Scrivere una lezione nuova

Vale l'effort `high` della tabella di `CLAUDE.md`, come per un problema nuovo.

- **Prima di scrivere:** rileggi la lezione precedente, il suo diario e `studio/ripasso/argomenti.md`. Gli errori ricorrenti diventano trappole, dove c'entrano: per esempio le virgolette consumate da `ssh` nei comandi dei tunnel.
- **Formato:** frontmatter con tag e alias; introduzione con i riferimenti; lo schema della topologia (VM, schede, reti, indirizzi) e lo stato di partenza; «La mappa»; per ogni passo la Situazione, il riquadro `> [!info] Il contesto` di 4-8 righe, la previsione e la domanda, i comandi in riquadri chiusi `> [!example]-` divisi per macchina, la verifica; il guasto con i riquadri `> [!question]- Indizio N`; le domande «Dopo»; il ritorno allo stato di partenza; «Diario» e «Sintesi» vuoti.
- **Termini:** ogni termine nuovo parte dal nome e dalla sigla sciolta e, dove aiuta, dalla storia, come in «Spiegazioni».
- **Guasto:** almeno uno per lezione, realistico (cavo scollegato, maschera o gateway sbagliati, rotta mancante, DNS rotto, firewall che scarta, servizio solo su `127.0.0.1`), con gli indizi in riquadri chiusi.
- **Collaudo:** gli script del kit non li puoi lanciare sul Mac: `make rete-test` (`bash -n`, `shellcheck -x`). Comandi e guasti dentro le VM si collaudano prima in network namespace, se il tuo ambiente li permette; ciò che non si può provare va segnato nella lezione, «da verificare al primo giro».
- **Versioni:** un comportamento che dipende dalla versione (VirtualBox, distribuzione, nomi delle schede) non si dà per scontato: nella lezione c'è il comando che lo mostra.
- **Fonti:** in ordine di autorità, il manuale VirtualBox della versione in uso, le pagine di manuale e la documentazione delle distribuzioni; le RFC per definizioni e nomi; i testi liberi per spiegazioni e storia; i laboratori e i wiki per gli spunti. Ogni lezione cita le pagine che ha usato. Se due fonti si contraddicono, o una contraddice ciò che vedo sulle VM, dimmelo invece di scegliere in silenzio. Niente testi copiati: riassunti con parole tue e il rimando alla fonte.
- **Dopo la lezione:** aggiorna la mappa di `00-percorso.md`, `mappa-networking.md` e il glossario, poi fermati e dimmi cosa va verificato sulle VM.
