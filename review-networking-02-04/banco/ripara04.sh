#!/usr/bin/env bash
# SPOILER. Riparazioni del guasto 04, ognuna seguita da «ricarica come all'avvio» e da «Rifai il guasto»
cd "$(dirname "$0")"; . ./amb.sh
F=/etc/nftables.conf
base(){ Dr "python3 -V >/dev/null 2>&1; printf '#!/usr/sbin/nft -f\n\nflush ruleset\n\ntable inet filter {\n\tchain input {\n\t\ttype filter hook input priority filter;\n\t}\n}\ntable ip nat {\n\tchain postrouting {\n\t\ttype nat hook postrouting priority srcnat; policy accept;\n\t\t$1\n\t}\n}\n' > $F; systemctl restart nftables"; }
esce(){ R "curl -sS -m 4 -o /dev/null -w '%{http_code}' http://1.1.1.1 2>/dev/null"; }
G='ip saddr 192.168.10.0/24 oifname "enp0s3" masquerade'
for r in "$@"; do
 base "$G"
 case $r in
 A) n="A: tolta la condizione dalla riga"; Dr "sed -i 's/ip saddr 192.168.10.0\/24 oifname/oifname/' $F";;
 B) n="B: insieme delle due reti"; Dr "sed -i 's/ip saddr 192.168.10.0\/24/ip saddr { 192.168.10.0\/24, 192.168.20.0\/24 }/' $F";;
 C) n="C: seconda regola per 192.168.20.0/24"; Dr "sed -i 's/^\(\t*\)$(sed 's/\//\\\//g' <<<"$G")\$/&\n\1ip saddr 192.168.20.0\/24 oifname \"enp0s3\" masquerade/' $F";;
 D) n="D: regola giusta nel kernel, poi salvata con tee -a come al passo 5"; D "sudo nft flush chain ip nat postrouting; sudo nft add rule ip nat postrouting oifname enp0s3 masquerade; sudo nft list table ip nat | sudo tee -a $F >/dev/null";;
 E) n="E: snat to 10.0.2.15"; Dr "sed -i 's/$(sed 's/\//\\\//g' <<<"$G")/oifname \"enp0s3\" snat to 10.0.2.15/' $F";;
 esac
 Dr 'systemctl restart nftables'; echo "== $n"; echo "   server esce dopo la riparazione: $(esce)"
 u="$(./guasto.exp 04 remoto | grep -E 'Lezione|Il router')"; echo "   rifai il guasto: ${u//$'\r'/}"; echo "   server esce adesso: $(esce)   (atteso 000)"
 if [ $r = D ]; then D "sudo nft list table ip nat | sudo tee -a $F >/dev/null; sudo systemctl enable --now nftables"; u="$(./guasto.exp 04 remoto | grep -E 'Lezione|Il router')"; echo "   rifatto il passo 5 come dice il messaggio: ${u//$'\r'/}"; echo "   righe masquerade nel file: $(Dr "grep -c masquerade $F")"; fi
done
base 'oifname "enp0s3" masquerade'
