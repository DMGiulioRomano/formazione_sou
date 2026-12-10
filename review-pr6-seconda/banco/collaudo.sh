#!/usr/bin/env bash
# collaudo.sh — rilancia tutte le prove ripetibili della seconda review.
# Da riempire man mano che i task producono prove. Stampa ok o FALLITO per ciascuna.
set -uo pipefail
B="$(cd "$(dirname "$0")" && pwd)"
ok=0; ko=0
prova() { # prova "nome" "comando"
  if eval "$2" >/dev/null 2>&1; then printf 'ok      %s\n' "$1"; ok=$((ok+1))
  else printf 'FALLITO %s\n' "$1"; ko=$((ko+1)); fi
}
# Le prove in QEMU lasciano una VM accesa, dnsmasq e i bridge vb-*: vb-gestione
# ha la sottorete 192.168.56.0/24 delle prove in namespace e ne ruba la rotta.
# Si ripulisce prima e dopo, così il collaudo si può rilanciare (T806b).
pulisci_qemu() {
  local p l
  for p in /var/tmp/review-pr6-v2/rocky/*.pid; do
    [[ -e "$p" ]] && "$B/rocky-qemu.sh" spegni "${p%.pid}.qcow2" >/dev/null 2>&1
  done
  pkill -f '^dnsmasq .*vb-gestione' 2>/dev/null   # ancorato: non colpisce le shell che citano il pattern
  for l in $(ip -o link show 2>/dev/null | awk -F': ' '{print $2}' | sed 's/@.*//' | grep -E '^(vb-|t-(lab|net)-rocky-)'); do
    ip link del "$l" 2>/dev/null
  done
  return 0
}
pulisci_qemu
# --- prove ---
prova "T003 autoverifica del simulatore (test-sim.sh)" "VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-test VBOXSIM_NETNS=0 \"$B/test-sim.sh\""
prova "T111+T112a vicini, ARP, tcpdump e vicino irraggiungibile (prova-vicini.sh)" "\"$B/prova-vicini.sh\""
prova "T303 make rete-crea: primo giro, rilanci, rifiuti (prova-rete-crea.sh)" "\"$B/prova-rete-crea.sh\""
prova "T304 rete-stato, rete-avvia, rete-spegni, MAX_ACCESE (prova-rete-vita.sh)" "\"$B/prova-rete-vita.sh\""
prova "T305 rete-nat, con il cavo visto dentro la VM (prova-rete-nat.sh)" "\"$B/prova-rete-nat.sh\""
prova "T306 rete-pronto, anche fallito a metà (prova-rete-pronto.sh)" "\"$B/prova-rete-pronto.sh\""
prova "T307 rete-istantanea e rete-ripristina (prova-rete-istantanea.sh)" "\"$B/prova-rete-istantanea.sh\""
prova "T308 rete-guasto, in forma neutra (prova-rete-guasto.sh)" "\"$B/prova-rete-guasto.sh\""
prova "T309 rete-distruggi e le VM fuori dal banco (prova-rete-distruggi.sh)" "\"$B/prova-rete-distruggi.sh\""
prova "T310 lab-clona (prova-lab-clona.sh)" "\"$B/prova-lab-clona.sh\""
prova "T311 correzioni di 7e01a60: conflitti di rete e VM salvate (prova-correzioni.sh)" "\"$B/prova-correzioni.sh\""
prova "T312 lab-distruggi con il banco in piedi (prova-lab-distruggi.sh)" "\"$B/prova-lab-distruggi.sh\""
prova "T313 rete-avvia e rete-spegni con una VM in pausa (prova-pausa.sh)" "\"$B/prova-pausa.sh\""
prova "T403a ricette rete-* senza .SHELLFLAGS, come make 3.81 (prova-make-shellflags.sh)" "\"$B/prova-make-shellflags.sh\""
prova "T403b awk del kit con original-awk (prova-awk.sh)" "\"$B/prova-awk.sh\""
prova "T404 percorsi con spazi e variabili vuote (prova-vuote.sh)" "\"$B/prova-vuote.sh\""
prova "T501 banco in namespace contro 00-percorso.md (prova-banco-netns.sh)" "\"$B/prova-banco-netns.sh\""
prova "T502 lezione 01, passi 1-4, in namespace (prova-lezione01-1a4.sh)" "\"$B/prova-lezione01-1a4.sh\""
prova "T503 lezione 01, passi 5-7, in namespace, circa 90 s (prova-lezione01-5a7.sh)" "\"$B/prova-lezione01-5a7.sh\""
prova "T504-T505 il sintomo della lezione 01, circa 3 min (prova-sintomo-01.sh)" "\"$B/prova-sintomo-01.sh\""
prova "T507 router acceso durante la caccia (prova-router-acceso.sh)" "\"$B/prova-router-acceso.sh\""
prova "T701 link Obsidian: mancano solo le 13 lezioni future (prova-link.py)" "cd /home/user/pr6 && git diff --name-only origin/main...7e01a60 > /var/tmp/review-pr6-v2/t701-file.txt && python3 -I \"$B/prova-link.py\" . /var/tmp/review-pr6-v2/t701-file.txt | tail -1 | grep -qx 'link controllati: 249, problemi: 13'"
# F6, lunghe (QEMU in TCG): servono i dischi di log/T601.log; COLLAUDO_QEMU=0 le salta
if [[ "${COLLAUDO_QEMU:-1}" == 1 ]]; then
prova "T601 Rocky 9.8, la VM di partenza lab-rocky (prova-rocky-t601.sh)" "\"$B/prova-rocky-t601.sh\""
prova "T602 Rocky 9.8, clone e preparazione (prova-rocky-t602.sh)" "\"$B/prova-rocky-t602.sh\""
prova "T603 Rocky 9.8, lezione 01 passi 2-6, R22 (prova-rocky-t603.sh)" "\"$B/prova-rocky-t603.sh\""
prova "T604a Rocky 9.8, avvio da pronto e riavvio, R22, R23 (prova-rocky-t604.sh)" "\"$B/prova-rocky-t604.sh\""
prova "T604b Rocky 9.8, tentativi di NetworkManager su enp0s9, R23 (prova-rocky-t604b.sh)" "\"$B/prova-rocky-t604b.sh\""
fi
# Le correzioni applicate al branch della PR (T902): solo con COLLAUDO_CORRETTO=1,
# perché sulla testa 7e01a60 i difetti ci sono ancora. Sul branch corretto,
# invece, le prove T3xx che verificano un difetto corretto falliscono: è atteso.
if [[ "${COLLAUDO_CORRETTO:-0}" == 1 ]]; then
prova "T902 le correzioni dei reperti sul branch della PR (prova-correzioni-pr.sh)" "\"$B/prova-correzioni-pr.sh\""
fi
pulisci_qemu
# --- fine ---
printf '\nok=%d falliti=%d\n' "$ok" "$ko"
[[ $ko -eq 0 ]]
