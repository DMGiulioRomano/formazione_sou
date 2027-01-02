#!/usr/bin/env bash
# impronta.sh <file>: elenco e somma dei file di configurazione delle tre VM, per confrontare l'inizio e la fine della lezione
cd "$(dirname "$0")"; . ./amb.sh; C='find /etc /root /home /usr/local /var/lib/NetworkManager/secret_key -type f ! -name ".*history" ! -name "*.lease*" ! -name known_hosts* -print0 2>/dev/null | sort -z | xargs -0 sha256sum; sysctl -a 2>/dev/null | grep -E "forwarding|accept_ra |addr_gen_mode|ip_forward"'
{ A "$C" | sed 's/^/arch   /'; D "sudo sh -c '$C'" | sed 's/^/debian /'; R "sudo sh -c '$C'" | sed 's/^/rocky  /'; } > "$1" 2>/dev/null < /dev/null; wc -l < "$1"
