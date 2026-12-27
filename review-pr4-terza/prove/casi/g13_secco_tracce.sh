# --a-secco non deve scrivere niente, nemmeno in /run: il file PID, e i loop ricollegati.
rm -f /run/lab-linux.pid; ls -la --time-style=+%H:%M /run/lab-linux* 2>&1; $K/prepara.sh 01 1 --a-secco >/dev/null 2>&1 </dev/null; echo "01 1 a secco: $?"; ls -la --time-style=+%H:%M /run/lab-linux* 2>&1
titolo "bersagli su loop, staccati"
cp /var/lib/lab-linux/bersagli /root/b.ok; $K/prepara.sh dischi --rifai --loop </dev/null 2>&1 | tail -4; losetup -D; udevadm settle; losetup -a; echo "-- a secco"; $K/prepara.sh 01 1 --a-secco </dev/null 2>&1 | tail -3; losetup -a
titolo "un azzera vero li ricollega"; prepara azzera | tail -2; losetup -a; $K/prepara.sh 01 1 --a-secco </dev/null 2>&1 | tail -1
