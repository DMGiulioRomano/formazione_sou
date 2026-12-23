---
tags:
  - shell
  - nota
aliases:
  - Redirezione e pipe
---
# Redirezione e pipe

**Idea guida**: ogni comando ha input, output ed errori; possiamo reindirizzarli e concatenare comandi.

## 4.1 Redirezione dell’output e degli errori
| Comando | Significato |
|--------|-------------|
| `ls > out.txt` | Redirige l’output standard (stdout) di `ls` nel file `out.txt`. |
| `ls 2> err.txt` | Redirige gli errori standard (stderr) nel file `err.txt`. |
| `ls &> out.txt` | Redirige sia stdout sia stderr in `out.txt`. |
| `cat < in.txt` | Redirige l’input standard di `cat` da `in.txt`. |

**Esempio**
```bash
ls -l /etc > elenco.txt
ls /cartella_inesistente 2> errori.txt
```

## 4.2 Pipe
| Comando | Significato |
|--------|-------------|
| `prog1 \| prog2` | Collega l’output di `prog1` all’input di `prog2`. |

**Esempio**
```bash
ls -l | wc -l          # conta quanti file/righe elenca ls
cat /etc/passwd | cut -d ':' -f1 | head -n 5
```

## 4.3 Chi apre il file, e quando

La redirezione la fa la **shell**, non il comando, e la fa **prima** di lanciarlo.

- `>` apre il file in scrittura e lo **tronca** a 0 byte (o lo crea). Il file resta lo stesso: stesso inode, stessi permessi e proprietario.
- Se l'apertura fallisce, l'errore lo firma la shell (`script.sh: riga 5: messages: Permesso negato`, non `cat: …`) e il comando di quella riga **non parte**. Lo script prosegue con la riga dopo.
- Per svuotare un file basta la redirezione: `> file`. In `cat /dev/null > file` il `cat` non aggiunge niente (`cat /dev/null | wc -c` dà 0); `echo "" > file` lascia 1 byte, il newline.
- In zsh un `> file` senza comando esegue `$NULLCMD` (di solito `cat`) e aspetta lo stdin: la forma che vale ovunque è `: > file`, dove `:` è il comando che non fa niente.

Visto in `cleanup` (ABS, esempio 2-1), [[esercizi/track-1/8/README|track 1, step 8]].

**Approfondimento:** [[pipe|Come funziona una pipe]] · [[while-read|Leggere righe con while read]]

---

**Area:** [[mappa-shell|Shell]]  
**Fonte:** [[lezione-comandi-essenziali|Lezione — Comandi essenziali]]  
**Vedi anche:** [[file-descriptor|File descriptor]] · [[manipolare-testo|Manipolare testo]] · [[gestione-processi|Gestione dei processi]] · [[hashsum|Hash e checksum]]
