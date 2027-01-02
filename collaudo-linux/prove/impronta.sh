# impronta CARTELLA: lo stato della macchina in file di testo, da confrontare con diff.
# I file del sistema: percorso, tipo, permessi, proprietario, dimensione, destinazione dei link;
# di /etc e del kit anche il contenuto; di /usr solo le cartelle. Fuori: log, cache, file temporanei e ciò che cambia da solo.
# I registri del kit (/var/lib/lab-linux, palestra/, /run/lab-linux*) stanno a parte.
impronta() {
    local o=$1 d
    mkdir -p "$o"
    # -type d prima dei confronti: senza KVM farli su ogni file costa minuti.
    find / /boot -xdev -type d \( -path /usr -o -path /var/log -o -path /var/cache -o -path /var/tmp -o -path /tmp \
        -o -path /root/impronte -o -path /var/lib/lab-linux -o -path "$K/palestra" -o -path /var/lib/systemd \
        -o -path /var/lib/rsyslog -o -path /var/lib/chrony -o -path /var/lib/NetworkManager \) -prune \
        -o -printf '%p %y %m %U:%G %s %l\n' | awk '$2 == "d" { $5 = "-" } 1' | sort -u >"$o/file"
    # Di /usr solo le cartelle, con la data: cambia se un file nasce, sparisce o è sostituito.
    find /usr -xdev -type d -printf '%p %m %U:%G %T@\n' | sort >"$o/usr"
    find /etc "$K" -xdev -path "$K/palestra" -prune -o -type f -print0 | sort -z | xargs -0 sha256sum >"$o/contenuto"
    findmnt -rn -o TARGET,SOURCE,FSTYPE,OPTIONS | grep -v '^/run/user' | sort >"$o/montaggi"
    awk '{ print $1, $2, $3 }' /proc/swaps >"$o/swap"
    losetup -nl -O NAME,BACK-FILE >"$o/loop"
    { pvs --noheadings; vgs --noheadings; lvs --noheadings; } >"$o/lvm" 2>&1
    # hostnamed, localed e timedated partono su richiesta e si spengono da soli dopo mezzo minuto.
    systemctl list-units --all --plain --no-legend --type=mount,automount,swap,service | awk '$1 !~ /^(user|user-runtime-dir)@|^systemd-(hostnamed|localed|timedated)\.service$/ { print $1, $2, $3, $4 }' | sort >"$o/unita"
    { cat /etc/passwd /etc/group; } >"$o/utenti"
    sysctl -n vm.swappiness >"$o/sysctl"
    # I bersagli: partizioni, firme, primi 4 MiB e ultimo MiB (le parti che azzera cancella).
    lsblk -dnpo NAME,SERIAL | awk '$2 ~ /^VB[123]/ { print $1 }' | while read -r d; do
        echo "$d"; lsblk -nro NAME,SIZE,TYPE "$d"; blkid -p "$d" || true; sfdisk -d "$d" 2>&1 || true
        head -c 4M "$d" | sha256sum; tail -c 1M "$d" | sha256sum
    done >"$o/bersagli"
    find /var/lib/lab-linux "$K/palestra" /run/lab-linux* -printf '%p %y %m %u:%g %s\n' 2>/dev/null | sort >"$o/REGISTRI"
}
