# L'inventario cita due volte lo stesso disco: azzera deve finire.
B=/var/lib/lab-linux/bersagli; printf 'D1 seriale VB11111111-aaaa1111\nD2 seriale VB11111111-aaaa1111\n' >$B
timeout 120 $K/prepara.sh azzera </dev/null 2>&1 | tail -3; echo "uscita ${PIPESTATUS[0]} (124 = fermato dopo 120 s)"; pkill -x lsblk
timeout 120 $K/prepara.sh azzera --a-secco </dev/null 2>&1 | tail -3; echo "a secco: uscita ${PIPESTATUS[0]}"
