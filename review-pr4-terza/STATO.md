# Terza review della PR 4: stato

- Testa esaminata: 4de1cf7 (ccr-3fb0cb12-u6ejlf). Consegna: un solo commento sulla PR 4 e `proposte.diff`.
- Banco: QEMU 8.2 senza KVM (TCG, lento: ogni prepara 40-140 s), Rocky 9.9 (VM a, b, c) e 9.8 (z), checksum verificati.
- Script in `prove/` (casi in `prove/casi/`, soluzioni in `prove/SPOILER/`), esiti in `log/`.

## Fatto
- [x] Lettura del kit e di tutte le lezioni, prima delle review precedenti; poi il confronto
- [x] Banco acceso, inventario da terminale, istantanea «pulita»
- [x] Merge con main (525a594): pulito, CLAUDE.md, README e 00-home coerenti
- [x] shellcheck 0.11.0: due SC2094 in comune.sh, falso allarme
- [x] 9f401ab, 4de1cf7, a6c0c1f, 4d64338, 27e19cc, d1a0a36: difetto riprodotto prima, corretto dopo

## Reperti confermati in VM
- 05 1: soluzione giusta con MBR (tipo 8e) bocciata (log/p05_1.log)
- 6d63fd1 chiuso a metà: riga di /boot ritoccata dopo l'inventario, copia di /boot su un disco dedicato: azzera la toglie (log/c03_boot.log)

## In corso
- [ ] Casi g01-g09 (guardia e azzera), c06-c10 (commit), problemi 05-10, lezione 11 con riavvii sulla 9.8
- [ ] proposte.diff: scritte in un worktree, da collaudare (caso.sh con PROP=cartella)
- [ ] Lezioni 01, 05, 11 da studente
- [ ] Commento
