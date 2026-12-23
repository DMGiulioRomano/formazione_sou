---
tags:
  - pacchetti
  - nota
aliases:
  - Orologio, firme e certificati
---
# Perché l'orologio conta per installare

Prima di scaricare pacchetti l'orologio deve essere giusto, perché le due verifiche che proteggono il download confrontano date con l'ora della macchina.

## Il certificato HTTPS del mirror

Un certificato X.509 ha un periodo di validità: *Not Before* e *Not After*. Durante l'handshake TLS il client controlla che **adesso** cada fra le due date.

- Orologio indietro (batteria della scheda scarica, data ferma al 2019): un certificato emesso nel 2026 risulta **non ancora valido** (`certificate is not yet valid`) e la connessione si chiude prima di scaricare un byte.
- Orologio avanti: il certificato risulta **scaduto**. I certificati di Let's Encrypt durano 90 giorni: basta poco per uscire dalla finestra.

## La firma del pacchetto

Ogni pacchetto è firmato con la chiave privata di chi lo ha preparato; `pacman` verifica la firma con la chiave pubblica nel portachiavi (`archlinux-keyring`, `pacman-key`). Chiavi e firme portano date: quando la chiave è stata creata, quando scade, quando è stata fatta la firma.

- Orologio indietro: la chiave risulta creata **nel futuro**. GnuPG lo dice così: `key … was created … seconds in the future (time warp or clock problem)`, e la firma non vale.
- Orologio avanti: chiavi e firme risultano scadute.

In tutti e due i casi `pacman` rifiuta il pacchetto: `signature is invalid`, `invalid or corrupted package`.

## Perché la data è sbagliata e come si sistema

- L'orologio della scheda madre (RTC, *Real-Time Clock*) va a batteria (la CR2032 della CMOS). Scarica, a ogni spegnimento torna alla data predefinita del firmware.
- Sulla live di Arch: `timedatectl set-ntp true` accende `systemd-timesyncd`, che prende l'ora via NTP (*Network Time Protocol*); `timedatectl` mostra `System clock synchronized: yes`.
- Nel sistema installato, `hwclock --systohc` scrive l'ora giusta nell'RTC.

Il principio è più largo dell'installazione: tutto ciò che ha una scadenza (certificati, firme, token TOTP, ticket Kerberos) si rompe quando l'orologio sbaglia.

---

**Area:** [[mappa-pacchetti-librerie|Pacchetti e librerie]]  
**Fonte:** [[laboratorio-installazione-arch-fisico]] D26; ripasso del 2026-12-21  
**Vedi anche:** [[firmware-bios-uefi|Firmware, BIOS e UEFI]] · [[scheda-madre|Scheda madre]]
