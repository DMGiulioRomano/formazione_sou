# ingenua: non scrive niente ed esce con 0 (la destinazione resta vuota: 407954d)
f=/home/pino/formazione_sou/lab/linux/palestra/l01/clona-schema.sh; cat >$f <<'S'
#!/bin/bash
(($# == 2)) && [[ -b $1 && -b $2 && $1 != "$2" ]] || exit 2
exit 0
S
chmod +x $f
