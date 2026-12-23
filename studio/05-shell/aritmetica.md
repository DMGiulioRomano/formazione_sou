---
tags:
  - shell
aliases:
  - Aritmetica nella shell
---
# Aritmetica nella shell

Bash conosce solo **interi con segno a 64 bit** e li tratta con le regole del linguaggio C. Nato dal problema 0 della [[14-aritmetica|lezione 14]]. Le basi (`010`, `0x`, `base#`, `10#`) sono in [[condizioni-modelli#La base e lo zero iniziale|Condizioni, modelli e trappole]].

## Tre forme

| Forma | Cos'è | Produce |
|---|---|---|
| `$(( ))` | un'espansione, come `$var` o `$( )` | il testo del risultato, al suo posto nella riga |
| `(( ))` | una parola chiave che fa da comando | un codice di uscita: 0 se il valore è diverso da 0, 1 se è 0 |
| `let` | un comando interno, più vecchio | un codice di uscita, come `(( ))` |

`let` riceve argomenti normali: gli spazi li dividono (`let z = 4 * 2` valuta `z`, poi `=` da solo, ed esce con errore) e `*` si espande nei nomi dei file. Servono le virgolette, `let 'z = 4 * 2'`. `(( ))` legge il contenuto con le sue regole e non ha nessuno dei due problemi.

Dentro i contesti aritmetici un nome è una variabile anche senza `$`, e il suo valore, se è a sua volta un nome, viene valutato di nuovo: con `x=3; y=x`, `$((y + 1))` vale 4. Per questo una stringa che arriva da fuori non va mai messa in un'espressione prima di aver controllato che sia fatta di sole cifre.

## Divisione e resto

La divisione **tronca**, cioè scarta la parte decimale e si avvicina allo zero: `7 / 2` = 3, `-7 / 2` = −3, `9 / 5` = 1. Non arrotonda.

Il resto rispetta sempre `dividendo = quoziente × divisore + resto`, quindi ha il segno del dividendo: `-7 % 3` = −1, perché −2 × 3 − 1 = −7. Python arrotonda verso il basso e dà `-7 // 2` = −4 e `-7 % 3` = 2: un conto portato da Python cambia sui negativi.

## Overflow e complemento a due

Con 64 bit il bit più a sinistra, il 63, è il segno. `2 ** 63` accende solo quello, e dà il numero più piccolo, −9223372036854775808. `2 ** 64` vorrebbe un 65° bit: la shell tiene i 64 bit bassi, tutti zero, e dà 0. È l'**overflow** («traboccare»), e non produce nessun avviso.

I negativi sono in **complemento a due**: si invertono tutti i bit e si aggiunge 1. Sessantaquattro uni valgono −1, perché più 1 danno 0 (i riporti escono dal 64° bit).

## Operatori sui bit

Lavorano colonna per colonna. Con 6 = `0110` e 3 = `0011`:

| Operatore | Nome | Una colonna dà 1 se | `6 op 3` |
|---|---|---|---|
| `&` | AND, «e» | tutti e due i bit sono 1 | `0010` = 2 |
| `\|` | OR, «o» | almeno uno è 1 | `0111` = 7 |
| `^` | XOR, *exclusive or* | sono diversi | `0101` = 5 |
| `~` | NOT, «non» | inverte ogni bit | `~0` = −1 |
| `<<`, `>>` | shift | spostano i bit; `n << k` = n × 2ᵏ | `1 << 4` = 16 |

Il valore di una cifra in una base qualsiasi: cifra × base^posizione, con le posizioni contate da destra a partire da 0. `16#ff` = 15×16 + 15 = 255, `2#1010` = 8 + 2 = 10.

## Codici di uscita e `set -e`

`(( ))` inverte le convenzioni: nell'aritmetica 0 è falso, nei codici di uscita 0 è successo. `(( 0 ))` esce con 1, `(( 5 > 3 ))` con 0.

La trappola: `i=0; ((i++))` esce con 1, perché il post-incremento restituisce il valore di prima, 0. Con `set -e` lo script si chiude al primo giro senza messaggi. `((++i))` sposta solo il problema, a `i=-1`. La forma sicura è un'assegnazione, che esce sempre con 0: `i=$((i + 1))`.

## I decimali

La shell non li sa leggere: in `a=1.5; $((a + 1))` il punto è un «operatore aritmetico non valido». Per i decimali si usa un altro programma:

- `awk 'BEGIN { print 7 / 2 }'` → `3.5`: lavora in virgola mobile.
- `bc` (*basic calculator*) lavora con la precisione che gli chiedi. `scale` dice quante cifre decimali tenere, e di default vale 0: `7 / 2` dà 3, mentre con `scale=2` dà 3.50. `bc -l` parte con `scale=20`.

## `RANDOM`

`$RANDOM` dà un intero fra 0 e 32767. `RANDOM % 6 + 1` simula un dado, ma 32768 non è divisibile per 6 e 1 e 2 escono un po' più spesso. Per segreti e password si usa `/dev/urandom`.

Vedi anche: [[codici-di-uscita|Codici di uscita e set -e]].
