#!/usr/bin/env bash
# SPOILER: riparazioni giuste del guasto 05, e dopo ognuna il guasto rifatto.
# SPOILER-guasto05-riparazioni.sh <caso>...   (parte dal guasto già presente e lo lascia presente)
cd "$(dirname "$0")"; . ./amb.sh
F=/etc/dnsmasq.d/lan.conf
corretta='sudo sed -i "s/^dhcp-option=option:router,.*/dhcp-option=option:router,192.168.10.1/" '$F
tolta='sudo sed -i "/^dhcp-option=option:router/d" '$F
numero=$tolta'; echo "dhcp-option=3,192.168.10.1" | sudo tee /etc/dnsmasq.d/router.conf > /dev/null'
zero='sudo sed -i "s/^dhcp-option=option:router,.*/dhcp-option = option:router , 0.0.0.0/" '$F
etichetta='sudo sed -i "s/^dhcp-option=option:router,.*/dhcp-option=tag:enp0s9,option:router,192.168.10.1  # la lan/" '$F
spostata=$corretta'; sudo sh -c "cat '$F' >> /etc/dnsmasq.conf; rm '$F'"'
forzata='sudo sed -i "s/^dhcp-option=option:router,.*/dhcp-option-force=3,192.168.10.1/" '$F
identita='sudo sed -i "s/^dhcp-option=option:router,.*/dhcp-option=option:router,192.168.10.1/; s/^dhcp-host=.*/dhcp-host=net-arch,192.168.10.10,infinite/" '$F
prova() { A 'curl -sS -m 5 -o /dev/null -w "%{http_code} " http://1.1.1.1; echo "codice $? $(ip route show default)"' 2>&1; }
for c in "$@"; do
  echo "== $c =="; echo "col guasto: $(prova)"
  D "${!c}; sudo dnsmasq --test --conf-file=/etc/dnsmasq.conf 2>&1 | grep -v OK; sudo systemctl restart dnsmasq && echo riavviato"
  A 'networkctl reconfigure enp0s9'; sleep 7; echo "riparato: $(prova)"
  ./guasto.exp 05 remoto | tail -3 | tr '\n' ' '; echo; echo "rifatto: $(prova)"
  D "grep -rhE '^dhcp-(option|range|host)' /etc/dnsmasq.conf /etc/dnsmasq.d | grep -v dns-server | tr '\n' ' '; echo"
  [ $c != spostata ] || D "sudo sh -c 'grep -v ^# /etc/dnsmasq.conf | grep . > $F; sed -i /^[^#]/d /etc/dnsmasq.conf'; sudo systemctl restart dnsmasq"
  [ $c != numero ] || D 'sudo rm -f /etc/dnsmasq.d/router.conf'
done
