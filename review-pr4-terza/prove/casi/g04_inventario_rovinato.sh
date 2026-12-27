B=/var/lib/lab-linux/bersagli; cp $B /root/bersagli.ok; impronta a; scritti
prova() { titolo "$1"; printf "$2" >$B; cat -A $B | head -5; prepara azzera 2>&1 | tail -4; prepara 01 1 2>&1 | tail -3;  prepara stato 2>&1 | tail -6; scritti; }
prova "seriale vuoto" 'D1 seriale \nD2 seriale VB22222222-bbbb2222\n'
prova "disco di sistema" 'D1 seriale VB00000000-aaaa0000\nD2 seriale VB22222222-bbbb2222\n'
prova "file vuoto" ''
prova "tipo sconosciuto" 'D1 boh VB11111111-aaaa1111\nD2 seriale VB22222222-bbbb2222\n'
prova "loop vuoto" 'D1 loop \nD2 seriale VB22222222-bbbb2222\n'
prova "loop su un file qualsiasi" 'D1 loop /etc/passwd\nD2 loop /dev/sda\n'
prova "CRLF" 'D1 seriale VB11111111-aaaa1111\r\nD2 seriale VB22222222-bbbb2222\r\n'
prova "troncato a meta riga" 'D1 seriale VB11111111-aaaa1111\nD2 seriale VB2222'
prova "stesso disco due volte" 'D1 seriale VB11111111-aaaa1111\nD2 seriale VB11111111-aaaa1111\n'
prova "nome doppio" 'D1 seriale VB11111111-aaaa1111\nD1 seriale VB00000000-aaaa0000\n'
cp /root/bersagli.ok $B; impronta b; confronta a b
