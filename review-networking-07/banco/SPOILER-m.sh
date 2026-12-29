# source m.sh: scorciatoie per il mini-banco. G = lancia il guasto; T = comandi da root sulla Rocky; stato7 = come sta la porta 80
export N=${N:-mini7}
T() { ip netns exec $N ssh -o ConnectTimeout=25 root@192.168.56.20 "$@"; }
G() { ./mini.sh entra ./guasto.exp 07 "${@:-remoto}" 2>&1 | tr -d '\r' | grep -vE '^spawn|^$|Password di'; }
stato7() { T 'ss -H -tlnp "sport = :80" | sed "s/  */ /g"; for u in sito sito-prova; do echo "$u: $(systemctl is-active $u) $(systemctl is-enabled $u 2>&1)"; done; for i in 127.0.0.1 192.168.20.20; do curl -s -m 5 -o /dev/null http://$i/; echo "$i $?"; done; ls -A /etc/systemd/system | grep -E "sito|guasto" | tr "\n" " "; echo; ls -d /tmp/tmp.* 2>/dev/null'; }
