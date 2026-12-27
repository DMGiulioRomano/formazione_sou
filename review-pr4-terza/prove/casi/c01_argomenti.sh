K1=$V/prima-9f401ab
titolo "PRIMA di 9f401ab: azzera --secco"
KIT=$K1 zitto $K1/prepara.sh 01 3; lsblk -no NAME,FSTYPE $(d2)
KIT=$K1 prepara azzera --secco; lsblk -no NAME,FSTYPE $(d2)
titolo "DOPO: ogni argomento sbagliato esce con 2 e non scrive"
zitto $K/prepara.sh 01 3; impronta a; scritti
for x in "azzera --secco" "azzera -a-secco" "azzera –a-secco" "azzera --a_secco" "azzera --loop" "azzera --rifai" "azzera 01" "01 1 2" "01 --loop" "01 1 --secco" "01 9" "1 1" "12" "dischi --a-secco" "dischi --boh" "dischi" "" "--help" "stato"; do prepara $x 2>&1 | tail -3; done
for x in "01 3 4" "01 --boh" "--dettagli" "" "--help" "stato --x" "02" "01 9"; do verifica $x 2>&1 | tail -2; done
scritti; impronta b; confronta a b
