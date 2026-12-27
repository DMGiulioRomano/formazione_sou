for v in prima-d1a0a36 PR; do KIT=$V/$v; [ $v = PR ] && KIT=$K
 titolo "$v: azzera mentre prepara lavora"
 ( $KIT/prepara.sh 05 2 >/tmp/p1 2>&1 </dev/null; echo "[prepara -> $?]" >>/tmp/p1 ) & sleep 6; prepara azzera; verifica 05 2 | tail -3; wait; tail -4 /tmp/p1; done
KIT=$K
titolo "sospeso (SIGSTOP), poi ucciso"
$K/prepara.sh 05 2 >/tmp/p2 2>&1 </dev/null & p=$!; sleep 5; kill -STOP $p; cat /run/lab-linux.pid; prepara azzera; verifica 05 2 | tail -2; prepara azzera --a-secco | tail -2; prepara stato; kill -KILL $p; kill -CONT $p 2>/dev/null; wait $p; echo "ucciso: $?"; prepara azzera; prepara 01 1 | tail -1
titolo "file PID rovinato"
printf 'boh\n' >/run/lab-linux.pid; prepara azzera | tail -1; printf '1 1 init\n' >/run/lab-linux.pid;  prepara azzera | tail -1; printf '99999999999999999999 x y z\n' >/run/lab-linux.pid; prepara azzera | tail -1
