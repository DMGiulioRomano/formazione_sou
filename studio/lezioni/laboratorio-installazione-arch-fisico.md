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
| 2 | Preparare la chiavetta | ✅ |
| 3 | Collegarla e accendere il fisso (firmware, avvio in UEFI) | ✅ |
| 4 | Preparare la live: tastiera, rete (tethering USB), SSH dal Mac (Tailscale), orologio | ✅ |
| 5 | Partizionare `sdc` (GPT) | ✅ |
| 6 | Formattare le partizioni di `sdc`, ripulire `sda`, `sdb`, `sdd` | ✅ |
| 7 | Montare (root in `/mnt`, EFI in `/mnt/boot`, swap attiva) | ✅ |
| 8 | Installare il sistema base (`pacstrap`) | ✅ |
| 9 | Generare `fstab` (`genfstab -U`) | ✅ |
| 10 | Configurare nel chroot (orologio, lingua, tastiera, nome, rete, utente, SSH, Tailscale, GRUB) | ✅ |
| 11 | Riavviare dal disco ed entrare dal Mac con la chiave | ✅ |
| 12 | Rifinire e verificare il Risultato | ⏳ |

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

> **D5.** Cosa deve esserci sulla chiavetta perché il fisso possa avviarsi da lì, e come ce lo metti dal Mac?
> **R.** La ISO scritta con `dd`, così diventa avviabile. ✅ Il perché: `dd` copia l'immagine byte per byte dall'inizio del dispositivo, comprese la tabella delle partizioni e la partizione EFI che la ISO contiene (immagine *ibrida*). Trascinare il file `.iso` nella chiavetta lo metterebbe come un file qualunque dentro il filesystem esistente: il firmware non lo apre.

Backup della Kingston prima di sovrascriverla: 5326 file su 5328; due file con voci FAT rovinate non leggibili.

> **D12.** Quali comandi scrivono la ISO sulla chiavetta, partendo da come trovi il dispositivo?
> **R.** Errori lungo la strada: formattare prima (inutile, `dd` sovrascrive tutto dal byte 0) ❌; `lsblk` (è di Linux, sul Mac c'è `diskutil list`) ❌; `unmount` (non esiste: `umount` su Linux, `diskutil unmountDisk` su macOS) ❌; `dd` senza `sudo`, due volte ❌. Arrivato a: `diskutil list` → `disk4`, `external, physical`, 124 GB; `diskutil unmountDisk /dev/disk4`; `sudo dd if=…iso of=/dev/rdisk4 bs=1m status=progress`. ✅
> - **`bs`** (*block size*): byte per ogni ciclo lettura-scrittura. Piccolo = milioni di chiamate di sistema; oltre qualche MB nessun guadagno.
> - **`rdisk`** (*raw*): dispositivo a caratteri, scrive direttamente senza la cache del kernel. `disk` è a blocchi e passa dalla cache: più lento, e con `dd` la misura risulta gonfiata.
> - **Test di velocità** con `/dev/zero`, 512 MB: 1m 7,2 MB/s, 4m 7,6, 8m 7,4. Differenze di rumore, curva già piatta da 1m: il limite è la chiavetta. `time` mostra `0.14s system` su 70 s.
> - **Scatti di velocità** (10 MB/s ↔ 700 kB/s): il controller della flash alterna cache e cancellazione dei blocchi.
> - **Sicurezza:** i test li ho lanciati senza rispondere prima alla domanda sul dispositivo. Per il `dd` della ISO ho controllato con `diskutil list` subito prima.

> **D13.** Dopo `dd` macOS dice «disk not readable»: Eject, Ignore o Initialise?
> **R.** Eject, perché ho finito di scriverla e va staccata. ✅ Initialise avrebbe formattato la chiavetta. L'avviso compare perché macOS prova a montare le partizioni della ISO (ISO 9660 + EFI) e non le interpreta.

> **D14.** Chiavetta pronta: prossimo passo e perché? Cosa controlli nel firmware?
> **R.** Collegarla, accendere ed entrare nel BIOS. Il perché: «non lo so», poi l'ordine di avvio (pensavo che la USB avesse la precedenza di default: non è detto) e il Secure Boot ◐ (il firmware esegue solo bootloader firmati con le chiavi del suo database, di solito Microsoft; la ISO di Arch non usa *shim* e viene rifiutata). La terza, essenziale, chiesta ❌: la **modalità di avvio**, UEFI o Legacy/CSM. Decide come parte la chiavetta e quindi l'installazione: tabella GPT con partizione EFI e GRUB `x86_64-efi` invece di MBR e GRUB `i386-pc` come nella VM. Ipotesi sbagliata: guardare le partizioni (il firmware non le mostra, e il disco va comunque cancellato).

**La macchina.** Scheda madre Fujitsu, firmware AMI Aptio (2010), revisione R1.17.0; F2 per il setup, F12 per il menu di avvio. CPU Intel Core i5-2500 (Sandy Bridge, 2011, 4 core / 4 thread), 8 GB DDR3 1333 su tre moduli (4 + 2 + 2). Quattro dischi da 500 GB di un vecchio FreeNAS (P2 e P3 Seagate ST500DM002 da 3,5", P4 Seagate ST500LT012 e P5 WD WD5000LPCX da 2,5"): tutti cancellabili. Al primo avvio è partito il disco interno: *"This is a FreeNAS data disk and can not boot system"*, cioè codice di avvio Legacy nell'MBR, e la USB non aveva la precedenza.

> **D15.** Marca, modello e come si entra nel firmware? Cosa c'è per ordine di avvio, Secure Boot, UEFI/CSM?
> **R.** Fujitsu, F2 (trovato provando). Nei menu: `Virus Warning` già disattivato, `Quiet Boot` disattivato, `PCI ROM Priority` messo su *EFI Compatible ROM* (riguarda le option ROM delle schede, non la modalità di avvio della chiavetta). Secure Boot non cercato: probabilmente assente su un firmware del 2010.

> **D17.** Il menu della chiavetta dice `(x86_64, BIOS)`: installare in BIOS o in UEFI?
> **R.** UEFI, «perché è più moderno». ◐ Il perché vero: GPT, bootloader come file `.efi` in una partizione FAT32 invece che nei primi settori, voci gestite con `efibootmgr`. Compromesso: i firmware UEFI dei primi anni possono dimenticare le voci di avvio. Per partire in UEFI: `UEFI: Unknown Device` in cima a *Boot Option Priorities*. Al primo tentativo ho scelto la EFI Shell dal menu con il bip: schermo nero.

**Avvio della live.** Menu UEFI della ISO (systemd-boot): voce *with speech* (lettore di schermo, si spegne con `systemctl stop espeakup`), *Memtest86+* (test della RAM, da fare prima o poi su questi moduli misti), *EFI Shell*. Font più grande con `setfont ter-132b` (Terminus, 32 pixel, grassetto). `cat /sys/firmware/efi/fw_platform_size` → `64`: avviato in UEFI a 64 bit. ✅

> **D18.** Nella live: prossimo passo? **R.** Tastiera italiana fatta, poi «la tabella delle partizioni». Ordine valido, con due compromessi: la rete non è ancora verificata (servirà per i pacchetti) e senza SSH lavoro solo dalla tastiera del fisso. Scelto di verificare prima la rete.

> **D20.** `ping` dice *Temporary failure in name resolution*: è il DNS o manca proprio la rete? **R.** Prima `ip addr`, per vedere se c'è un indirizzo. ✅ `state DOWN` e flag `NO-CARRIER`: nessun segnale sul cavo, quindi controllare il cavo. ✅ Interfacce: solo `lo` ed `enp…` (nomi prevedibili di systemd: *en* ethernet, *p* bus PCI, *s* slot). Nessuna `wl…`: il fisso non ha Wi-Fi.

> **D21.** Senza Wi-Fi, come porto la rete a un fisso sempre acceso e usato da remoto? **R.** Non lo sapevo, risposta chiesta. ❌ Per sempre: il **cavo ethernet** al router (stabile, nessun driver, Wake on LAN funziona solo via cavo); se il router è lontano, un cavo lungo o due adattatori **powerline** (la rete passa dai fili della corrente). Ripieghi: chiavetta Wi-Fi USB (dipende dal driver del chipset, meno stabile). Solo per l'installazione: **tethering USB** dal telefono.

> **D22.** Quale soluzione adesso e quale dopo? **R.** Tethering USB adesso, cavo ethernet dopo. ✅ Il tethering non partiva («USB non connessa», nessuna notifica, cinque cavi provati): la causa era *Configurazione USB predefinita* nelle Opzioni sviluppatore di ColorOS. Sistemata quella, il telefono mostra le modalità USB e il tethering si attiva da *Hotspot personale*.

> **D23.** Come verifico che la rete funziona? **R.** `ip addr` per l'indirizzo, poi `ping`. ✅ Interfaccia `enp0s29u1u6`: *en* ethernet, *p0s29* il controller USB sul bus PCI, *u1u6* porta 1 e poi porta 6 dell'hub. Il ping verso un nome funziona: indirizzo, instradamento e DNS a posto. Per separare i problemi conviene pingare prima un indirizzo IP e poi un nome.

**Vincolo nuovo:** a casa non c'è internet, l'unica connessione è il telefono. Il piano «cavo ethernet al router» va rivisto.

> **D24.** Il Mac può raggiungere il fisso via SSH? Come verifico? **R.** Confronto gli indirizzi: Mac `10.181.42.1/24` (hotspot Wi-Fi, `ifconfig en0`), fisso `10.70.103.246/24` (USB). Reti diverse, quindi il ping non arriva. ◐ Correzione: reti diverse non vuol dire irraggiungibili, decide il gateway, cioè se il telefono instrada tra le due. Prova: `ping` dal Mac, 100% packet loss. Il telefono inoltra solo verso la rete mobile, con NAT, non tra hotspot e USB. Nella live `sshd` è già attivo, serve solo `passwd` per root.

> **D25.** Come raggiungo il fisso dal Mac così come siamo? **R.** Risposta chiesta. ❌ Tailscale: una VPN sopra internet (WireGuard), ogni dispositivo ha un indirizzo `100.x.y.z`; se non si collegano direttamente passano dai relay DERP. Nella live: `passwd`, `pacman -Sy tailscale`, `systemctl start tailscaled`, `tailscale up --qr`. Sul Mac l'app Tailscale, con il comando da terminale.

Login Tailscale sul Mac e sul fisso (QR code), poi `ssh root@100.x.y.z`: lavoro dal Mac. L'impronta dell'host l'ho accettata senza confrontarla: la verifica si fa sullo schermo del fisso con `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub` (canale diverso, come nella D2). La live rigenera le chiavi a ogni avvio.

> **D26.** Prossimo passo prima dei dischi? **R.** Sincronizzare l'orologio con `timedatectl`. ✅ Il perché: «per installare i pacchetti correttamente», troppo vago; poi «non ricordo», risposta chiesta ❌. `pacman` verifica la firma di ogni pacchetto, e firme e chiavi hanno date di creazione e scadenza; lo stesso i certificati HTTPS dei mirror. Con l'ora sbagliata (batteria della scheda scarica, su una macchina del 2011) le firme sembrano dal futuro o le chiavi scadute. Comando: `timedatectl set-ntp true`, verifica con `timedatectl`. ✅ Approfondimento: [[orologio-firme-certificati|Orologio, firme e certificati]].

> **D19.** Quattro dischi da 500 GB: dove installo Arch e cosa faccio degli altri? **R.** Un disco solo per ora; LVM l'ho considerato ma lo rimando (su più dischi, se uno si rompe si perde tutto il volume). Per scegliere: `lsblk -d -o NAME,MODEL,SIZE,ROTA` e SMART (`smartctl -a`, filtrato con `grep -E` in un ciclo, comando chiesto). Tutti sani (zero settori riallocati, in attesa, non correggibili, errori CRC); ore: `sda` 2584, `sdb` 9620, `sdc` 704, `sdd` 1200. Scelto **`sdc`** (Seagate ST500LT012, 2,5", 5400 giri): meno ore e consumo basso. ✅ Compromesso: più lento di un 7200 giri, irrilevante per un server minimale. Gli altri tre restano liberi.
> Dall'output di `lsblk`: ogni disco aveva lo schema FreeNAS (2 GB di swap + ZFS); `sdf`–`sdi` sono il lettore di schede; `127` prima del prompt è il codice di uscita (*command not found*); `ROTA` è ciò che il dispositivo dichiara (la chiavetta dice 1).

Nomi stabili dei dischi: `ls -l /dev/disk/by-id/`. I nomi `sdX` li assegna il kernel nell'ordine in cui trova i dischi e possono cambiare.

> **D27.** Che partizioni su `sdc`, quanto grandi e perché? **R.** EFI, swap e root ✅; dimensioni EFI 512M, swap 8G, root il resto, senza il perché ◐. Compromessi: la EFI montata in `/boot` contiene anche kernel e initramfs (100–200 MB per kernel), da qui 1 GiB consigliato; swap pari alla RAM permette l'ibernazione, inutile su un server. Alla fine: **EFI 1G** «per stare larghi con i kernel» (quindi EFI in `/boot`), **swap 8G**, **root 456,8G**.

> **D28.** Con che strumento e quale sequenza? Che tipo a ogni partizione? **R.** `fdisk /dev/sdc`, `g` per una tabella GPT nuova (sostituisce la vecchia: niente da cancellare una per una; le firme vecchie restano nei dati, `fdisk` chiede se rimuoverle), poi `n` per ogni partizione, `t` per i tipi, `p` per controllare, `w` per scrivere. Tipi: *EFI System* (è da lì che il firmware trova il bootloader), *Linux swap*, *Linux filesystem*. ✅ *Linux root (x86-64)* è della Discoverable Partitions Specification: `systemd-gpt-auto-generator` monta la root senza `root=` solo se il bootloader imposta `LoaderDevicePartUUID` (systemd-boot); con GRUB, che passa sempre `root=UUID=…`, è solo un'etichetta. Scelto *Linux filesystem* per coerenza con **GRUB + fstab**. Errori corretti prima di `w`: swap 2G invece di 8G, root con tipo *Linux root*.
> Output di `fdisk`: GPT ha 128 voci; 2081 settori non disponibili (2048 all'inizio per allineare a 1 MiB, 33 alla fine per la copia di riserva). Disco *512e*: settori logici da 512, fisici da 4096, quindi l'allineamento conta.

> **D29.** In che ordine EFI, swap, root? **R.** EFI, swap, root per ultima così prende il resto. ✅ In più: l'ultima partizione è l'unica che si allarga senza spostare le altre.

| Partizione | Inizio | Dimensione | Tipo |
|---|---|---|---|
| `sdc1` | 2048 | 1 GiB | EFI System |
| `sdc2` | 2099200 | 8 GiB | Linux swap |
| `sdc3` | 18876416 | 456,8 GiB | Linux filesystem |

> **D30.** Partizioni vuote: prossimo passo, e perché ognuna ha un trattamento diverso? **R.** Formattarle: `mkfs.ext4` per la root, `mkswap` per la swap ✅; per la EFI «non so», poi `mkfs.fat -F 32` ✅. Il perché: le legge qualcuno di diverso. La root la legge Linux (ext4); la swap la usa il kernel come estensione della RAM (non è un filesystem: solo intestazione e firma); la EFI la legge il firmware, e la specifica UEFI garantisce solo FAT.
> Output di `mke2fs`: blocchi da 4 KiB (uguali al settore fisico), ~30 milioni di inode (uno ogni 16 KiB, numero fisso), UUID del filesystem. In `lsblk -f` l'«UUID» della FAT è il numero di serie del volume, a 32 bit.

> **D31.** Gli altri tre dischi (`zfs_member`, pool `BEAM_NAS_1.0.0`): ripuliti o utilizzabili? **R.** Solo ripuliti. Con `wipefs -a` prima sulle partizioni e poi sul disco ✅ (al contrario, cancellata la tabella, `sdX1` e `sdX2` sparirebbero). `wipefs` cancella le firme, non i dati. Comandi chiesti: ciclo su `sda sdb sdd` con `"/dev/${d}1"` (le graffe delimitano il nome della variabile). Proposto di cancellare anche `sde`: ❌ è la chiavetta della live in uso (`loop0` è un file dentro `sde1`).
> `lsblk` elenca i dispositivi a blocchi, non i dischi: 4 hard disk, la chiavetta, i 4 slot del lettore di schede (0B senza scheda), il `loop0` della live; `sd` viene da *SCSI disk*.

> **D32.** Cosa monto, dove, in che ordine, e la swap? **R.** Root in `/mnt`, poi EFI in `/mnt/boot`, `swapon` per la swap. ✅ Perché l'ordine non l'ho detto: `/mnt/boot` sta dentro la root, che montata dopo coprirebbe la EFI (kernel e initramfs finirebbero nella root, invisibili al firmware). `/mnt/boot` va creata (`mount --mkdir`). La swap va attivata ora perché `genfstab` scrive ciò che è attivo. Comandi chiesti: `mount /dev/sdc3 /mnt`, `mount --mkdir /dev/sdc1 /mnt/boot`, `swapon /dev/sdc2`.

> **D33.** Cosa installo con `pacstrap`, e perché? **R.** Il firmware ◐ (non i driver: quelli sono moduli dentro `linux`); il resto chiesto ❌. `base`; **`linux-lts`** (scelto: meno rischio che un aggiornamento lasci senza avvio una macchina gestita da remoto); `linux-firmware` (hardware vero); `intel-ucode` (microcode più recente della revisione `0x25` caricata dal BIOS); `e2fsprogs` e `dosfstools` (`fsck` per ext4 e FAT: `base` non li include, nella VM mancavano); `grub` ed `efibootmgr` (avvio UEFI); `openssh`, `tailscale`, `sudo` (raggiungibile dal Mac, utente amministratore); **`vim`** (scelto: lo uso già).
> `pacstrap -K /mnt base linux-lts linux-firmware intel-ucode e2fsprogs dosfstools grub efibootmgr openssh sudo tailscale vim`. In `/boot`: `vmlinuz-linux-lts` (16M), `initramfs-linux-lts.img` (122M), `intel-ucode.img` (16M), 154M in tutto: la EFI da 1G ci sta con margine.

> **D34.** Cosa manca perché al riavvio il sistema sappia cosa montare e dove? **R.** `genfstab` per generare `fstab`. ✅ Comando chiesto: `genfstab -U /mnt >> /mnt/etc/fstab` (`-U` per gli UUID, che seguono il filesystem mentre `sdX` può cambiare; `>>` aggiunge, e lanciato due volte duplica le righe). Tre righe: `/` ext4 (`pass 1`), `/boot` vfat (`pass 2`), swap (`pass 0`). La colonna `pass` è l'ordine di `fsck` all'avvio: per questo servivano `e2fsprogs` e `dosfstools`.

> **D35.** Prossimo passo, e perché non configurare tutto dalla live? **R.** `arch-chroot /mnt` ✅; il perché «non lo ricordo», risposta chiesta ❌ (già trovato nella VM, D37 di quel laboratorio). I comandi leggono e scrivono il **proprio** `/`: dalla live, `passwd` cambierebbe `/etc/shadow` della live in RAM, perso al riavvio. `chroot` (*change root*, chiamata di sistema di Unix V7, 1979) fa vedere `/mnt` come `/` al processo: programmi, librerie e configurazione diventano quelli del disco. `arch-chroot` in più monta `/proc`, `/sys`, `/dev`, `/run` e porta dentro il `resolv.conf` della live, così rete e dispositivi funzionano.

> **D36.** Nel chroot: cosa configuro, in che ordine, per arrivare ai cinque punti del Risultato? **R.** Risposta chiesta. ❌ Prima l'identità del sistema (fuso orario e orologio, lingua, tastiera, nome), poi la rete, gli utenti, SSH e Tailscale, per ultimo il bootloader.

**Requisito aggiunto:** a ogni accensione niente tastiera né schermo, e accesso dal Mac sempre tramite il tethering USB del telefono, con tutto configurato all'avvio. Conseguenze: rete `systemd-networkd` per tutte le `en*` (il nome del tethering cambia con la porta), `sshd` e `tailscaled` abilitati, Tailscale autenticato prima del riavvio e *key expiry* disattivata. Limiti del telefono: il tethering deve partire da solo (*Configurazione USB predefinita → Tethering USB*, da verificare a telefono bloccato) e il telefono deve restare collegato; da fuori casa serve una connessione fissa.

**10.1 Fuso orario e orologio** (comandi chiesti): `ln -sf /usr/share/zoneinfo/Europe/Rome /etc/localtime`, `hwclock --systohc` (scrive l'ora nell'RTC, in UTC, e crea `/etc/adjtime`), `systemctl enable systemd-timesyncd` (NTP a ogni avvio; `timedatectl set-ntp` nel chroot non funziona perché systemd non è in esecuzione).

**10.2 Lingua.** `LANG=en_US.UTF-8` (errori cercabili, termini uguali a `man` e wiki, punto decimale) con `LC_TIME=it_IT.UTF-8` per le date. > **D37.** «Bo», poi scelto dopo il confronto. Comandi chiesti: `sed -i` su `/etc/locale.gen` (con `^`), `locale-gen` su una riga a parte, `printf` in `/etc/locale.conf`.

**10.3 Tastiera.** `KEYMAP=it` in `/etc/vconsole.conf` (comando chiesto). Font Terminus non installato: senza schermo non serve.

**10.4 Nome.** > **D38.** `archbox`. Comando chiesto: `echo archbox > /etc/hostname`. `/etc/hosts` non serve: `nss-myhostname` risolve il nome della macchina.

**10.5 Rete.** > **D39.** La regola `en*` della VM copre tethering e cavo? Cosa va fatto fuori dal chroot? *(non risposta, comandi chiesti)* `20-wired.network` con `Name=en* usb*` e `DHCP=yes`: `en*` copre il cavo e il tethering con nomi prevedibili su ogni porta (`enp0s29u1u6`), `usb*` il caso in cui il tethering prenda il vecchio nome `usb0`. `systemctl enable systemd-networkd systemd-resolved`. **Fuori dal chroot, prima del riavvio:** `ln -sf ../run/systemd/resolve/stub-resolv.conf /mnt/etc/resolv.conf`.

**10.6 Utente.** > **D40.** `giulio`, comandi chiesti: `useradd -m -G wheel giulio`, `passwd giulio` (la password serve a `sudo`), `%wheel ALL=(ALL:ALL) ALL` in `/etc/sudoers.d/wheel` con `chmod 440`, `visudo -c` → `parsed OK`. `id giulio`: UID 1000, gruppo `wheel` (998). *wheel* da *big wheel*, «pezzo grosso».

> **D41.** Password a root o no? **R.** Risposta chiesta. ❌ Senza password, se `sudo` si rompe l'unica strada è fisica: monitor, tastiera e la chiavetta (anche la modalità di emergenza chiede la password di root, e con root bloccato rifiuta). Con una password robusta, salvata nell'app Password, si ripara da SSH con `su -`. Il login SSH di root resta comunque vietato.
Scelto: **root senza password**. Compromesso accettato: se `sudo` si rompe, si ripara solo davanti al fisso con la chiavetta.

**10.7 SSH.** > **D42.** Chiave esistente o nuova? **R.** Nuova ✅ (sul Mac c'erano solo due RSA per GitHub e GitLab): `ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_archbox -C "giulio@archbox"`, una chiave per macchina. La pubblica in `/home/giulio/.ssh/authorized_keys` (`install -d -m 700 -o giulio -g giulio`, file `600`: `sshd` rifiuta chiavi in cartelle scrivibili da altri). Configurazione in due tempi, per non chiudersi fuori: adesso solo `PermitRootLogin no` in `sshd_config.d/10-hardening.conf`; il divieto delle password dopo aver verificato la chiave. `ssh-keygen -A` genera ora le chiavi dell'host (anche `MLDSA44-ED25519`, ibrida post-quantistica); `sshd -t` controlla, `sshd -T` mostra i valori effettivi; `systemctl enable sshd`. Impronta da confrontare al primo collegamento: `SHA256:Uf8d5lTEkCqgErknuDTkeaaAtP2//Ykb99gbN6MYEuQ` (ED25519).

> **D43.** *(non risposta)* Come autenticare Tailscale sul disco senza schermo al primo avvio? Da qui in poi, su mia richiesta, i passi rimanenti mi sono stati dati tutti insieme, senza domande: Tailscale (stato copiato dalla live), GRUB (anche nel percorso di riserva `--removable`), uscita e riavvio, verifiche dal Mac, divieto delle password SSH.

**Primo avvio dal disco.** Senza chiavetta, con il telefono collegato. Dal Mac: `WARNING: REMOTE HOST IDENTIFICATION HAS CHANGED!` perché `known_hosts` ricordava la chiave della live sullo stesso indirizzo Tailscale (`100.125.159.126`). L'impronta inviata era `SHA256:Uf8d5lTE…`, la stessa annotata nel chroot: è `archbox`. `ssh-keygen -R` e nuovo collegamento: funzionano insieme GRUB in UEFI, rete via tethering, Tailscale con lo stato copiato dalla live, `sshd`. Ma sono entrato **con la password**: la chiave era stata rifiutata. In `authorized_keys` c'era solo la parte in base64 (69 byte), senza il tipo `ssh-ed25519` né il commento: `sshd` scarta la riga (log: `Accepted password for giulio`). Corretto dal Mac con `ssh giulio@… 'cat > ~/.ssh/authorized_keys' < ~/.ssh/id_ed25519_archbox.pub` (apici: la redirezione la fa la shell del fisso). Verifica con `ssh -o PasswordAuthentication=no …`: entrato con la chiave. ✅ La rete di sicurezza delle password, lasciata apposta, è servita.

**Password SSH vietate.** `PasswordAuthentication no` e `KbdInteractiveAuthentication no` aggiunte con `sudo tee -a` (la redirezione `>>` la farebbe la shell di `giulio`, senza permessi su `/etc/ssh`), `sshd -t`, `systemctl reload sshd` (non chiude le sessioni aperte). Verifica da una seconda scheda: con la chiave entra; con `-o PubkeyAuthentication=no` → `Permission denied (publickey)`. ✅ Punto 2 del Risultato raggiunto.

**Verifiche** (`tailscale set --hostname=archbox` fatto): `timedatectl` → `Europe/Rome`, `System clock synchronized: yes`, `NTP service: active`, `RTC in local TZ: no` ✅. `networkctl` → `enp0s29u1u6` (telefono) `routable configured`, `enp0s25` (ethernet della scheda, senza cavo) `no-carrier configuring`, `tailscale0` (interfaccia virtuale della VPN) `routable unmanaged` ✅. `journalctl -b -p err` → `-- No entries --` ✅ (`giulio` legge il registro di sistema perché è in `wheel`). Punti 3 e 5 del Risultato raggiunti.

**Dopo l'installazione: masterizzatore.** Nessun `sr0`: le due unità ottiche (in alto *Super Multi* Blu-ray, in basso *Super Multi DVD*) erano scollegate. Staccato uno dei Seagate ST500DM002 ripuliti e usati i suoi cavi (dati, stretto; alimentazione, largo), a spina staccata e scaricando la statica sul telaio. Al riavvio: *"Reboot and select proper boot device"*. Il firmware Aptio, visto l'hardware cambiato, aveva riordinato le voci: `GRUB` rimesso primo in **F2 → Boot → Boot Option Priorities**. Ora: `sr0` = Optiarc DVD RW AD-7270H, `Can write CD-R: 1`. I dischi hanno cambiato posizione (WD ora `sda`), senza effetti: `fstab` e GRUB usano gli UUID.

> **D6.** Deviazione: come metto la chiave di Pierre nella mia rete di fiducia, così che `--verify` non dia l'avviso?
> **R.** Creare una mia chiave e firmare con quella la chiave di Pierre. ✅ La mia chiave diventa da sola *ultimately trusted*: è il punto di partenza da cui `gpg` segue le firme.

> **D7.** Con che comando creo la mia chiave, e con quale algoritmo?
> **R.** `gpg --full-generate-key`, con ed25519 come Pierre. ✅

> **D8.** *Sign and encrypt* o *sign only*? E cosa metto nel `uid`?
> **R.** *Sign and encrypt*, nome vero ed email personale. Scelte valide, senza il perché. Compromessi: la sottochiave di cifratura permette ad altri di mandarmi file cifrati, ma ciò che è cifrato per lei è perso se perdo la chiave privata; per certificare Pierre basta la `C` della chiave principale, che c'è in tutti e due i casi. Nome ed email veri rendono la chiave verificabile, ma se la pubblico restano leggibili a tutti, anche agli spammer; finché non la esporto resta solo sul Mac.

Chiave creata: ed25519 `[SC]` con sottochiave cv25519 `[E]`, commento `(macbook)`, nessuna scadenza. Passphrase generata con il metodo Diceware e salvata nell'app Password; `pinentry-mac` configurato. Il certificato di revoca è in `~/.gnupg/openpgp-revocs.d/`.

> **D9.** Perché nessuna scadenza? Cosa succede se perdo sia il Mac sia il certificato di revoca?
> **R.** Il perché non l'ho dato. Al primo tentativo «non so», poi: la chiave non sarà più revocabile. ◐ Il resto: resta valida per sempre per chiunque la abbia. Chi l'ha rubata può firmare a nome mio, e chi non sa nulla continua a cifrare per una chiave che non posso più aprire. Una scadenza fa da rete di sicurezza: se perdo tutto, la chiave muore da sola. Costa poco, perché finché ho la chiave privata posso spostarla in avanti (`gpg --quick-set-expire`).

Passphrase della prima chiave non salvata: chiave cancellata e rifatta, con scadenza a 2 anni e passphrase salvata prima nell'app Password, insieme alla fingerprint. Il certificato di revoca può stare lì: chi lo ha può solo revocare la chiave, non usarla. Conta che stia lontano dalla chiave privata; la copia più prudente è offline.

> **D10.** Con quale comando colleghi la tua chiave a quella di Pierre, e quale delle due chiavi di Pierre firmi?
> **R.** Primo tentativo: `gpg --sign-key` sulla mia chiave. ❌ `gpg` risponde `Nothing to sign`: ogni chiave nasce già autofirmata, e Pierre resta `[unknown]`. Poi `gpg --sign-key 3E80CA1A8B89F69CBA57D98A76A5EF9054449A5C`, la ed25519, perché è quella che ha firmato la ISO. ✅ Compromesso: `--sign-key` crea una certificazione esportabile, che se pubblicata dice a tutti «ho verificato l'identità di Pierre», mentre l'ho verificata solo via HTTPS e WKD. `--lsign-key` (*local*) resta solo nel mio portachiavi. Finché non esporto, l'effetto è lo stesso.

> **D11.** Cosa cambia nella verifica dopo la firma? *(nessuna previsione data)* Risultato: `Good signature … [full]`, senza avviso. La catena: io `ultimate` a profondità 0, Pierre valido a profondità 1, con fiducia come certificatore non espressa (`1-`), quindi la catena si ferma a lui.

## Differenze con la VM

Da compilare a lezione finita, con le mie parole: cosa è cambiato rispetto alla VM e perché.

| Aspetto | VM | Fisso | Perché |
|---|---|---|---|

## Sintesi

Da scrivere a lezione finita, con le mie parole.

---

↑ [[00-home|Home]] · [[mappa-hardware-boot|Hardware e boot]] · [[laboratorio-installazione-arch|Installazione in VM]]
