# Aiuti comuni dei casi: girano da root dentro la VM.
export LC_ALL=C.UTF-8; K=/home/pino/formazione_sou/lab/linux; V=/home/pino/kit; export SUDO_USER=pino
titolo() { printf '\n######## %s\n' "$*"; }
esegui() { printf '\n$ %s\n' "$*"; "$@"; local r=$?; echo "[uscita $r]"; return $r; }
prepara() { esegui "${KIT:-$K}/prepara.sh" "$@" </dev/null; }
verifica() { esegui "${KIT:-$K}/verifica.sh" "$@" </dev/null; }
zitto() { "$@" >/tmp/zitto 2>&1; local r=$?; echo "[$* -> $r]"; [ $r = 0 ] || tail -5 /tmp/zitto; return $r; }
impronta() { bash /home/pino/impronta.sh "/root/imp/$1"; }
confronta() { echo "== differenze $1 -> $2"; bash /home/pino/confronta.sh "/root/imp/$1" "/root/imp/$2" "${3:-25}"; echo "== fine differenze"; }
d1() { lsblk -dnpo NAME,SERIAL | awk '/1111/{print $1}'; }; d2() { lsblk -dnpo NAME,SERIAL | awk '/2222/{print $1}'; }; d3() { lsblk -dnpo NAME,SERIAL | awk '/3333/{print $1}'; }
scritti() { cat /sys/block/sd[a-d]/stat | awk '{printf "%s ", $7}'; echo; }
mkdir -p /root/imp
