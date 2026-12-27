DA="05 2"; G="01:1 01:2 01:3 01:4 01:pulizia 02:1 02:2 02:3 02:4 02:pulizia 03:1 03:2 03:3 03:4 03:pulizia 04:1 04:2 04:3 04:pulizia 05:1 05:2 05:3 05:4 05:pulizia 06:1"
# --a-secco su tutti gli scenari del gruppo $G, partendo da uno stato pieno di cose da togliere.
zitto $K/prepara.sh ${DA:-05 2}; systemctl is-active lab-occupa-db; impronta a; scritti
for s in $G; do n=${s%:*} p=${s#*:}; $K/prepara.sh $n $p --a-secco >/tmp/secco 2>&1 </dev/null; echo "$n $p a secco: uscita $? righe $(wc -l </tmp/secco) scritti $(scritti)"; grep -i 'command not found\|unbound\|No such\|errore\|cannot' /tmp/secco | head -3; done
prepara azzera --a-secco; scritti; impronta b; confronta a b
