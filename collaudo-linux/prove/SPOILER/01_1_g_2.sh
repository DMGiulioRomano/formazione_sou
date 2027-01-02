# giusta: parted in una riga, tipo predefinito
d=$(disco_del_ticket); parted -s $d mklabel gpt mkpart dati-db 1MiB 1025MiB; sfdisk -d $d
