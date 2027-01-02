# Banco QEMU per il kit lab/linux: stato

Solo il problema 01 1. Kit provato: `b18e3a70888070edfc6b47c93c75c488865dd457`, testa di `ccr-3fb0cb12-u6ejlf` (PR 4) il 2 gennaio 2027.

`prove/SPOILER/` e `log/SPOILER/` contengono le soluzioni: chi sta studiando non li apra.

```sh
banco/crea.sh      # dalla VM cloud vuota all'istantanea «pulita»; rilanciato, salta ciò che è fatto
./prova.sh 01 1    # esce 0 se tutto torna
```

Per rifare da zero: `banco/vm.sh spegni; rm -rf banco/vm`. Serve un container come root con apt, il proxy in `HTTPS_PROXY` e la sua CA (`CA=`, predefinita quella della sessione cloud). Un altro commit del kit si prova con `KIT=<sha> banco/crea.sh`, da zero.

## Punti

- [x] 1. `banco/crea.sh`
- [x] 2. `prova.sh 01 1`: correzione iniziale 1, due soluzioni giuste 0, due ingenue 1, nessun residuo dopo azzera
- [x] 3. Tempi

Nessun punto aperto.

## Tempi

Misurati in un clone pulito di GitHub, 4 CPU, senza KVM.

| Passo | Secondi |
|---|---|
| `crea.sh`: immagine | 25 |
| `crea.sh`: Rocky pronta (primo avvio, pacchetti) | 426 |
| `crea.sh`: kit, inventario, «pulita» | 271 |
| **`crea.sh`, totale** | **722** |
| `crea.sh` rilanciato | 0 |
| prepara (con ripristino e impronta «prima») | 80 |
| correzione sullo stato iniziale | 22 |
| ingenua 1 / ingenua 2 | 31 / 28 |
| giusta 1 / giusta 2 | 28 / 26 |
| azzera (con due impronte) | 58 |
| **`prova.sh 01 1`, totale** | **285** |
| **Totale** | **1007** |

I pacchetti del container (QEMU) erano già installati: la prima volta sono circa 9 s in più.

## Cosa vede il confronto

- Percorso, permessi, proprietario e dimensione dei file; contenuto di `/etc` e del kit; di `/usr` solo le cartelle con la data; montaggi, swap, loop, LVM, unità, utenti, `vm.swappiness`. Dei bersagli: partizioni, firme, primi 4 MiB e ultimo MiB.
- Controprova: prima di azzera lo stesso confronto trova 18 differenze.
- Non vede: log, cache, `/tmp`, lo stato di systemd, chrony, rsyslog e NetworkManager, le modifiche sul posto a un file di `/usr`, e i dati in mezzo ai bersagli, che azzera non sovrascrive.
- `systemd-hostnamed`, `localed` e `timedated` sono esclusi: partono su richiesta e si spengono da soli.

## Osservazioni sul kit

Nessun difetto trovato sul 01 1. Dopo azzera restano cose del kit stesso, che il confronto conta a parte (12 righe) e non come residui: il ticket in `palestra/l01/`, le cartelle vuote `/run/lab-linux/` e `/run/lab-linux/collega`, i registri in `/var/lib/lab-linux/` (`atteso`, `esiti`, `inizio-prepara`). Da decidere se ticket e cartelle vuote debbano sparire con azzera.
