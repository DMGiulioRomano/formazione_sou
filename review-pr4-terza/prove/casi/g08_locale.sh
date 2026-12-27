# Macchina installata in italiano: i messaggi tradotti rompono qualche confronto del kit?
echo "proxy=${PROXY:-}" >/dev/null; dnf install -y -q glibc-langpack-it >/tmp/dnf 2>&1; echo "dnf $?"; locale -a | grep -i it_IT
unset LC_ALL; export LANG=it_IT.UTF-8; ls /nonesiste
for s in ${G8:-"03 4" "05 2" "08 3" "09 1" "10 1" "11 1"}; do set -- $s; prepara $1 $2 >/tmp/o 2>&1; echo "== $s: $(tail -1 /tmp/o)"; grep -i 'errore\|rifiut\|fermat\|comando non\|non riuscit' /tmp/o | head -5; verifica $1 $2 | grep 'Passate\|uscita'; done
prepara azzera | tail -4; LC_ALL=C diff <(grep -v '^#' /var/lib/lab-linux/base/fstab) <(grep -v '^#' /etc/fstab) && echo fstab uguale; systemctl is-system-running
