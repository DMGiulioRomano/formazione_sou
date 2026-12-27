# STATO della review di networking 02-04

- **PR:** https://github.com/DMGiulioRomano/formazione_sou/pull/8, testa recensita `c70134e`.
- **Branch della review:** `review/networking-02-04` (da `main`). Il branch delle lezioni e `main` non si toccano.
- **Regole:** niente cause né riparazioni dei guasti nella PR; ciò che le rivela sta in file con SPOILER nel nome.

## Cosa c'è qui
- `proposte.diff`: correzioni ai testi. Senza spoiler.
- `SPOILER-proposte-guasti.diff`: correzioni ai tre script dei guasti.
- `SPOILER-reperti.md`: i reperti nel dettaglio, con i log che li mostrano.
- `CHECKLIST-MAC.md`: cosa provare su VirtualBox.
- `banco/`: VBoxManage simulato sopra QEMU e i passi delle lezioni; `log/`: le uscite.

## Com'è fatto il banco
- Il proxy rifiuta (403) `cloud.debian.org`, `cdimage.debian.org`, `deb.debian.org`, `geo.mirror.pkgbuild.com`: niente VM ufficiali di Debian 13 e Arch.
- **Rocky:** 9.8 vera, immagine cloud ufficiale con il suo kernel. SELinux spento.
- **Arch:** userland ufficiale (immagine container), systemd 262 come init, `systemd-networkd` vero. Kernel di Rocky 10 (6.12).
- **Debian:** userland 13 da immagine container, systemd 257, `nftables` 1.1.3-1 di Debian con la sua unit e il suo file. Da Ubuntu: ifupdown 0.8.43, conntrack, dbus. Client DHCP di busybox. Kernel di Rocky 10 (6.12).
- **Internet:** `1.1.1.1` finto, dietro il NAT di QEMU 8.2 (libslirp).

## Avanzamento
- [x] Lettura di lezioni e kit, sospetti iniziali (`SPOILER-sospetti-iniziali.md`)
- [x] PR aperta
- [x] Banco QEMU
- [x] Script dei guasti: VM spenta, in pausa, salvata, in avvio; interruzioni; doppio lancio; lezione non conclusa; variabili
- [x] Continuità: riavvii, `rete-ripristina`, istantanee intermedie
- [x] Lezioni 02, 03 e 04 da studente
- [x] Correttezza tecnica, fonti
- [x] Glossario, mappa, link sull'albero unito a `main`
- [x] Diff proposti, collaudati con le stesse prove
- [x] Commento sulla PR
- [x] Correzioni applicate al branch della PR su richiesta del proprietario (`b07e211` testi, `91e6f99` script): sono i due diff di questa cartella, senza altre modifiche
- [ ] Unione con squash e messaggio riscritto (la fa il proprietario)
- [ ] `CHECKLIST-MAC.md` su VirtualBox

Stanze di `interfaces` doppie sulla Debian: `networking` va in errore, ma dopo il riavvio la rete funziona. Non è un reperto.

Nota: un primo giro delle prove sulle correzioni di 02 e 03 si era sovrapposto a un altro comando. Quei log li ho buttati e ho rifatto le prove una alla volta.
