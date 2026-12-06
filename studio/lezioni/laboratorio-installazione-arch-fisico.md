---
tags:
  - lezione
  - laboratorio
aliases:
  - Laboratorio — Installazione di Arch Linux su una macchina fisica
---
# Laboratorio — Installazione di Arch Linux su una macchina fisica

Installare Arch a mano su un computer fisso vero, da usare poi solo dal Mac. Ho già installato Arch in una VM ([[laboratorio-installazione-arch|Installazione manuale di Arch Linux]], [[laboratorio-vm-headless-ssh|VM senza interfaccia e SSH]]): questa volta il percorso lo costruisco io.

**Come si lavora.** Modalità percorso (vedi `CLAUDE.md`). Claude mi chiede qual è il prossimo passo, o quale scelta prendere e perché. Se sbaglio, mi dice la conseguenza della mia scelta e nient'altro: niente indizi. Il comando lo scrivo io. `man`, ArchWiki e gli appunti servono a verificare un'idea, non a trovare il prossimo passo: prima decido, poi controllo. La risposta la chiedo solo se la voglio davvero.

## La situazione

- **La macchina:** un computer fisso, hardware reale. Non lo conosco ancora.
- **Il disco:** va cancellato tutto. Sulla macchina ci sarà solo Arch.
- **Cosa ho:** il Mac, una chiavetta USB, la ISO `archlinux-2026.12.01-x86_64.iso`. Monitor e tastiera solo finché servono.
- **Il metodo:** a mano, come nella VM. `archinstall` è escluso.

> [!warning] Hardware vero
> Qui un comando sul disco sbagliato cancella dati veri, anche quelli del Mac. Prima di ogni comando che scrive su un disco, Claude mi chiede cosa farà e su quale dispositivo.

## Il risultato

A lezione finita deve essere vero tutto questo:

1. La macchina si avvia dal proprio disco, senza chiavetta, senza monitor e senza tastiera.
2. Dal Mac entro con `ssh`, con una chiave e non con la password, come utente normale che può diventare amministratore.
3. Dopo un riavvio la rete si configura da sola e l'ora è quella di Roma.
4. Il sistema è minimo: c'è solo ciò che serve a questi punti.
5. Il log del primo avvio non mostra errori dovuti all'installazione.

## La mappa

La scrivo io, un passo alla volta, quando lo decido.

| # | Passo | Stato |
|---|---|---|
| 1 | Verificare la ISO | ✅ |
| 2 | Preparare la chiavetta | ⏳ |
| 3 | Collegarla e accendere il fisso | — |

---

## Diario

Domande numerate, risposte, errori e cosa me li ha fatti capire.

> **D1.** Con la ISO sul Mac, la chiavetta e il fisso spento: qual è la prima cosa da fare, e perché?
> **R.** Verificare la ISO, poi preparare la chiavetta, poi collegarla e accendere. ✅ Il perché al primo tentativo era solo «non è corrotto». Al secondo: anche che è il file vero e non uno malevolo. ✅ Correzione: non «scaricato per sbaglio», ma sostituito apposta da qualcuno, ad esempio su un mirror compromesso.

> **D2.** Come fai a sapere che la chiave pubblica con cui verifichi la firma è davvero di uno sviluppatore di Arch?
> **R.** Non lo sapevo, risposta chiesta. ❌ La chiave va presa da un canale diverso da quello della ISO: dal sito `archlinux.org` via HTTPS, che pubblica l'impronta (*fingerprint*) della chiave sulla pagina di download e la chiave stessa tramite WKD (*Web Key Directory*). La fiducia non diventa assoluta: si sposta su qualcosa di cui ti fidi già, il certificato HTTPS di `archlinux.org`. Chi compromette un mirror non controlla anche quel sito.

> **D3.** Con quali comandi, dal Mac, ottieni la chiave e verifichi la ISO?
> **R.** Errore di partenza: pensavo che dal canale fidato andasse presa la firma. ❌ No: il `.sig` del mirror va bene, perché senza la chiave privata non si può falsificare una firma valida. Dal canale fidato va presa la **chiave**. Comandi: non li conoscevo, risposta chiesta. ❌ `gpg --auto-key-locate clear,wkd -v --locate-external-key <email>` e `gpg --verify <iso>.sig <iso>`.

> **D4.** Sul sito c'è l'ID corto `0x54449A5C` (8 caratteri), `gpg` mostra la fingerprint di 40. Bastano gli 8 per dire che la chiave è giusta?
> **R.** No, sono pochi e possono esserci collisioni. ✅ In più: la collisione non serve aspettarla per caso, si fabbrica. 8 caratteri esadecimali sono 32 bit, circa 4 miliardi di valori: generare chiavi finché una ha l'ID corto voluto richiede pochi secondi (progetto *evil32*, 2016). Si confronta la fingerprint intera.

## Differenze con la VM

Da compilare a lezione finita, con le mie parole: cosa è cambiato rispetto alla VM e perché.

| Aspetto | VM | Fisso | Perché |
|---|---|---|---|

## Sintesi

Da scrivere a lezione finita, con le mie parole.

---

↑ [[00-home|Home]] · [[mappa-hardware-boot|Hardware e boot]] · [[laboratorio-installazione-arch|Installazione in VM]]
