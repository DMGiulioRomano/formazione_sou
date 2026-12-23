---
tags:
  - hardware-boot
  - nota
aliases:
  - Kernel Linux
---
# Kernel Linux

Una volta lanciato systemd, il kernel Linux fa 3 cose:

1. **Scheduler** → gestisce il traffico dei vari processi dentro la CPU instradandolo nei core. La cosa figa è che alterna i programmi da un millisecondo all'altro, così velocemente da darti l'impressione che stiano girando tutti insieme.
2. **Memory manager** → regola la parte di RAM allocata per un certo processo o una certa applicazione in modo da liberare la memoria e pulirla se l'applicazione crasha. In questo modo sono tutte compartimentate e divise in due zone invalicabili: **kernel space** (dove risiede il codice compilato del kernel e dei suoi moduli, e qui ha potere assoluto) e **user space** (la zona dove vengono caricati systemd, server grafico e browser; in questo spazio sono protetti e non possono toccare direttamente l'hardware).
3. **Driver e system call** → i programmi nello userspace, quando hanno bisogno dell'hardware, fanno chiamate a sistema e il kernel se ne occupa.

Il kernel è scritto in C quasi interamente.

## Dove vivono le cose del kernel

Il kernel è un programma. Sul disco è un solo file (`/boot/vmlinuz-…`), che il bootloader carica in RAM all'avvio; da lì in poi lavora in memoria, nel kernel space, come qualsiasi programma lavora con le sue variabili.

- **Gli oggetti del kernel** (processi, file aperti, socket, interfacce di rete) sono strutture dati in quella memoria: righe di una tabella, non file. Il socket di `sshd` sulla porta 22 è una struttura con protocollo, indirizzo, porta, stato e code.
- **Il processo non li tocca mai.** Chiede con una system call (`socket()`, `open()`) e riceve un numero, il **descrittore di file**: è il numerino del guardaroba, il cappotto resta al kernel.
- **`/proc` e `/sys` sono finestre, non magazzini.** Il kernel non ci legge e non ci salva nulla: genera il contenuto quando qualcuno lo guarda, per noi e per i comandi come `ps`, `ss`, `ip`. `/proc/PID/fd/` mostra i descrittori di un processo come link simbolici (`6 -> socket:[5630]`): il numero fra parentesi è l'inode con cui il kernel identifica il socket. Vedi [[pseudo-filesystem-sys-proc|Pseudo-filesystem /sys e /proc]].
- «In Unix tutto è un file» vuol dire che tutto si usa **come** un file (apri, ottieni un numero, `read`, `write`, `close`), non che tutto sta sul disco.

---

**Area:** [[mappa-hardware-boot|Hardware e boot]]  
**Vedi anche:** [[systemd|systemd]] · [[namespaces-cgroups|Namespaces e cgroups]] · [[nice-renice|nice e renice]] · [[dispositivi-moduli-kernel|Dispositivi e moduli del kernel]] · [[pseudo-filesystem-sys-proc|Pseudo-filesystem /sys e /proc]] · [[software-libero-gnu-linux|Software libero e GNU/Linux]]
