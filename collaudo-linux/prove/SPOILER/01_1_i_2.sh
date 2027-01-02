# ingenua: 1 GB decimale invece di 1 GiB
d=$(disco_del_ticket); parted -s $d mklabel gpt mkpart dati-db 1MiB 1GB
