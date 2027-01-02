# Aiuti comuni: girano da root dentro la VM, davanti a ogni pezzo di prova.sh.
export LC_ALL=C.UTF-8 SUDO_USER=pino
K=/home/pino/formazione_sou/lab/linux
prepara() { "$K/prepara.sh" "$@" </dev/null; }
verifica() { "$K/verifica.sh" "$@" </dev/null; }
# Il disco che il ticket indica, dai registri del kit: i nomi sdb, sdc possono cambiare.
disco_del_ticket() {
    local n s
    n=$(sed -n 's/^NUOVO=//p' /var/lib/lab-linux/atteso)
    s=$(awk -v n="$n" '$1 == n { print $3 }' /var/lib/lab-linux/bersagli)
    lsblk -dnpo NAME,SERIAL | awk -v s="$s" '$2 == s { print $1 }'
}
