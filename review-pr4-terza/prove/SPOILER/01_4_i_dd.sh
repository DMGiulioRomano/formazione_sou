# ingenua: dd dei primi settori
f=/home/pino/formazione_sou/lab/linux/palestra/l01/clona-schema.sh; cat >$f <<'S'
#!/bin/bash
(($# == 2)) && [[ -b $1 && -b $2 && $1 != "$2" ]] || exit 2
dd if="$1" of="$2" bs=512 count=34 conv=fsync status=none
S
chmod +x $f
