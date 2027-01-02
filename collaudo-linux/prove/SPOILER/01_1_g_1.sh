# giusta: sgdisk
d=$(disco_del_ticket); sgdisk -n 1:0:+1G -c 1:dati-db -t 1:8300 $d
