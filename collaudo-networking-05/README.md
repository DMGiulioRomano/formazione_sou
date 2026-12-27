# Collaudo della lezione 05 di networking

Il banco su cui la lezione è stata provata, e i log. Non fa parte della pull request.

> [!WARNING]
> I file con `SPOILER` nel nome contengono la causa del guasto e le riparazioni. Se devi ancora fare la lezione, non aprirli.

- `banco/VBoxManage`: un `VBoxManage` simulato, che accende le VM con QEMU (senza accelerazione hardware) sulle stesse reti, schede e MAC del kit.
- `banco/prep-*.sh`, `prepara-banco.sh`: dalle immagini ufficiali di Debian 13, Arch e Rocky 9 allo stato di fine lezione 04.
- `banco/kit.sh`, `giro-kit.sh`: il kit nei tre stati (banco assente, banco alla lezione 04, banco con `net-arch2`), con bash 5 e 3.2.
- `banco/lez05.sh`, `giro-finale.sh`: la lezione rifatta con i comandi letti dal testo da `blocchi.py`.
- `banco/SPOILER-guasto05-casi.sh`: lo script del guasto con password sbagliata, Ctrl+C, doppio lancio, VM spente, salvate, in pausa e in avvio.
- `log/giro-finale/`: il giro completo sul testo finale. Gli altri log sono delle prove precedenti; `esperimento-*` sono le catture su cui è scritta la lezione.
