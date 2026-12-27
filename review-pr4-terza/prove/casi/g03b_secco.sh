DA="10 3"; G="06:2 06:3 06:pulizia 07:1 07:2 07:3 07:4 07:pulizia 08:1 08:2 08:3 08:4 08:pulizia 09:1 09:2 09:3 09:4 09:pulizia 10:1 10:2 10:3 10:4 10:pulizia 11:1 11:pulizia"
# --a-secco su tutti gli scenari del gruppo $G, partendo da uno stato pieno di cose da togliere.
zitto $K/prepara.sh ${DA:-05 2}; systemctl is-active lab-occupa-db; impronta a; scritti
for s in $G; do n=${s%:*} p=${s#*:}; $K/prepara.sh $n $p --a-secco >/tmp/secco 2>&1 </dev/null; echo "$n $p a secco: uscita $? righe $(wc -l </tmp/secco) scritti $(scritti)"; grep -i 'command not found\|unbound\|No such\|errore\|cannot' /tmp/secco | head -3; done
prepara azzera --a-secco; scritti; impronta b; confronta a b
