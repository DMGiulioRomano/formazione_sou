# giusta: la porta 80/tcp invece del servizio, runtime e poi permanente
z=$(firewall-cmd --get-active-zones | head -1); firewall-cmd --zone=$z --add-port=80/tcp; firewall-cmd --zone=$z --remove-port=3306/tcp; firewall-cmd --runtime-to-permanent; firewall-cmd --list-all --permanent
