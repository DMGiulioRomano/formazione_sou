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

---

## Diario

Domande numerate, risposte, errori e cosa me li ha fatti capire.

## Differenze con la VM

Da compilare a lezione finita, con le mie parole: cosa è cambiato rispetto alla VM e perché.

| Aspetto | VM | Fisso | Perché |
|---|---|---|---|

## Sintesi

Da scrivere a lezione finita, con le mie parole.

---

↑ [[00-home|Home]] · [[mappa-hardware-boot|Hardware e boot]] · [[laboratorio-installazione-arch|Installazione in VM]]
