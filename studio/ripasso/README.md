---
tags:
  - ripasso
aliases:
  - Ripasso
---
# Ripasso

Le domande di ripasso fissano ciò che ho studiato, e i risultati dicono a Claude cosa riprendere e quando. La regola che lo attiva è nel `CLAUDE.md` del repo; qui c'è il metodo.

## I file

| File | Contenuto |
|---|---|
| [[argomenti\|argomenti.md]] | Il registro: un argomento per voce, con esiti, livello, prossima scadenza e forme di domanda già usate. In testa, gli schemi d'errore ricorrenti. |
| `AAAA-MM.md` | Il diario del mese: per ogni ripasso, data, tipo, domande, risposte ed esiti. In fondo, il bilancio del ripasso mensile. |

Una voce di `AAAA-MM.md` con la data di oggi e il tipo «quotidiano» vuol dire che il ripasso di oggi è fatto (o saltato).

## I tre ripassi

| Ripasso | Quando | Su cosa | Domande |
|---|---|---|---|
| **Quotidiano** | Prima conversazione del giorno | L'ultimo giorno con contenuto nel grezzo `report/raw/` (venerdì, se è lunedì) e i diari delle lezioni toccate quel giorno | 5 a crocette, 1 previsione, 2 aperte; più 1 domanda su un argomento di circa 7 giorni prima e fino a 3 extra scaduti |
| **Settimanale** | Prima conversazione della settimana, dopo il quotidiano | La settimana precedente, con due terzi delle domande sugli argomenti con errori | 10: 5 a crocette, 2 previsioni, 3 aperte |
| **Mensile** | Prima conversazione del mese, dopo gli altri | Il mese precedente e gli argomenti di livello basso; un campione di quelli stabili | 15: 7 a crocette, 3 previsioni, 5 aperte; poi il bilancio |

Se due ripassi cadono lo stesso giorno si fanno in ordine: quotidiano, settimanale, mensile. Posso rimandare quelli dopo il quotidiano: restano «in sospeso» nel diario del mese e Claude li ripropone alla conversazione successiva. Con «salta» un ripasso si registra come saltato. Se il giorno precedente non ha contenuto, il quotidiano fa solo la domanda a distanza e gli extra.

## Le forme delle domande

- **A crocette:** quattro risposte, una giusta. Le sbagliate sono plausibili, prese dai miei errori veri in `argomenti.md` e nei diari delle lezioni. Si presentano tutte insieme; le correggo in un colpo.
- **Previsione:** una riga o un breve script; dico cosa stampa e con quale codice esce, e perché. Una alla volta.
- **Aperta:** spiegare un perché, un meccanismo, una differenza. Una alla volta.

La domanda nuova su un argomento cambia forma rispetto a quelle in «Forme usate»: altro formato, altro esempio, altro punto di vista (prevedere, spiegare, trovare l'errore, confrontare due casi).

## Correzione

- **Crocette:** giusta o sbagliata, con il perché della risposta giusta e di quella che ho scelto.
- **Previsione e aperte:** se sbaglio, dimmi perché e dammi un indizio; riprovo. Se sbaglio ancora o dico «non so», un altro indizio, un po' più vicino, o una domanda più piccola: la risposta solo se la chiedo esplicitamente. Quando ci arrivo, spiega con il metodo delle lezioni (nome, riferimento, concetto, momento), in breve.

Esiti: ✅ giusta al primo colpo, ◐ giusta dopo uno o più indizi, ❌ risposta chiesta o lasciata.

## Livelli e scadenze

Ogni argomento ha un livello, che decide quando torna come extra nel quotidiano.

| Livello | Significato | Prossima |
|---|---|---|
| 0 | Sbagliato di recente | dopo 7 giorni |
| 1 | Giusto una volta | dopo 14 giorni |
| 2 | Giusto due volte di fila | dopo 30 giorni |
| 3 | Stabile | solo a campione nel mensile |

- ✅ fa salire di un livello; ❌ riporta a 0; ◐ lascia il livello e fissa la prossima a 7 giorni.
- Gli extra del quotidiano sono gli argomenti con la prossima scaduta: al massimo 3, prima i più vecchi, a parità quelli con più errori.

## Cosa entra nel registro

- **Dal ripasso:** ogni domanda aggiorna l'argomento con esito, livello, prossima e forma usata.
- **Dalle lezioni, dai problemi e dagli esercizi:** ogni errore o «non so» registrato nel diario della lezione entra come esito ❌ con la fonte (`lezione`), livello 0, prossima a 7 giorni. Se l'argomento esiste già, si aggiorna quello.
- **Schemi ricorrenti:** quando un errore della stessa famiglia si ripete, anche su argomenti diversi, si segna in testa ad `argomenti.md` con il conteggio.

## Il bilancio mensile

Alla fine del mensile Claude scrive in fondo al diario del mese, in poche righe:

- gli argomenti con più errori e quelli passati a stabili;
- gli schemi ricorrenti, in aumento o in calo;
- un consiglio su cosa riprendere nel mese dopo.
