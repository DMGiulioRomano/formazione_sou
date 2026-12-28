# STATO della review di networking 05

- **PR:** https://github.com/DMGiulioRomano/formazione_sou/pull/21, testa recensita `6514d00`.
- **Branch della review:** `review/networking-05`, da `main`. Il branch della lezione e `main` non sono stati toccati.
- **Esito:** nel commento sulla PR.

> [!WARNING]
> I file con `SPOILER` nel nome contengono la causa del guasto e le riparazioni.

## Cosa c'è qui

- `proposte.diff`: le correzioni a lezione, note, glossario e `rete.sh`. `SPOILER-proposte-guasti.diff`: quelle ai messaggi di `guasti/05.sh`. Si applicano a `6514d00` con `git apply`, e anche all'unione con `main` `a77ae7c`.
- `SPOILER-reperti.md`: il dettaglio dei reperti sul guasto.
- `CHECKLIST-MAC.md`: che cosa guardare con VirtualBox vero.
- `banco/`: gli script di prova. `log/`: il risultato di ogni prova.

## Il banco

È quello dell'autore (`collaudo/networking-05`), con le immagini ufficiali: Arch «basic», Rocky 9.8 GenericCloud, Debian 13.8 installata dalla netinst. QEMU senza accelerazione hardware, `VBoxManage` simulato, `1.1.1.1` finto.

| Script | Cosa prova |
|---|---|
| `kit.sh`, `giro-kit.sh`, `kit-nuovo.sh` | il kit su un banco assente, alla lezione 04, con la quarta VM, e nato con il kit nuovo; bash 5.2 e 3.2.57 |
| `lez05.sh`, `giro-review.sh` | la lezione, con i comandi letti dal testo da `blocchi.py` |
| `tempi.sh` | il NAK, e quanto ci mette la Arch ad arrivare a `.10` senza `reconfigure` |
| `nota-clonazione.sh` | i fatti delle note su identità e clonazione |
| `SPOILER-guasto05-casi.sh`, `-riparazioni.sh`, `-soluzione.sh` | le prove dell'autore sul guasto, rifatte |
| `SPOILER-guasto05-review.sh` | i casi che l'autore non ha provato |
| `secondo-banco.sh` | un secondo banco in parallelo, da una copia dei dischi |

### Il banco controllato

I risultati dell'autore sono riproducibili: i miei log coincidono con i suoi. I difetti trovati nel banco:

1. **`prep-disco.sh` poteva cancellare `/dev` della macchina che lo lancia.** Montava `/dev`, `/proc` e `/sys` dentro il disco da preparare; se lo smontaggio falliva, il `rm -rf` seguente passava attraverso il montaggio. A me è successo, nel container. Riscritto: la versione di questa cartella va usata al posto di quella su `collaudo/networking-05`.
2. **Un log contraddice il testo.** Nei log dell'autore i rinnovi arrivano dopo 54,8 e 54,2 secondi, la lezione dice «Ogni 55-60 secondi».
3. **Le riparazioni provate stanno tutte sul server.** Il banco non provava uno studente che tocca il client: è lì che ho trovato i due reperti sul guasto.
4. **Il `ping` del passo 5 finiva dopo 150 secondi**, prima che il clone finisse di avviarsi. Portato a 500.
5. **SSH non controllava le chiavi degli host**, tranne in `ssh-conferma.exp`: i messaggi dei passi 5 e 6 si vedono solo lì.
6. **La Arch si apre come root da SSH**, non con `su -` come fa lo studente. Con `su-trattino.exp` ho provato anche la strada dello studente: l’ambiente e il risultato sono gli stessi.

Limiti che restano: `savestate` non conserva la memoria della VM, il DHCP di `gestione` è un `dnsmasq` al posto di `vmnet`, il blocco di sessione di VirtualBox dopo uno spegnimento non è simulato se non a richiesta (`VBOXSIM_UNLOCK_DELAY`).

## Avanzamento

- [x] Lettura di issue #9 e #10, regole, lezione 04, lezione 05, kit
- [x] Kit in quattro stati di partenza, con bash 5.2 e 3.2.57
- [x] Immagini ufficiali
- [x] Lezione rifatta da studente, con il riavvio delle VM
- [x] Guasto
- [x] Fatti su RFC, manuali e sorgenti
- [x] Confronto con «Da verificare al primo giro» e con i log dell'autore
- [ ] Stato finale e ritorno a `inizio-05`
- [x] Correzioni collaudate
- [ ] Commento sulla PR
