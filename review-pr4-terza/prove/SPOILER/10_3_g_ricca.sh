# giusta: regola ricca per la rete del monitoraggio
semanage port -m -t http_port_t -p tcp 8081 || semanage port -a -t http_port_t -p tcp 8081; z=$(firewall-cmd --get-active-zones | head -1); firewall-cmd --permanent --zone=$z --add-rich-rule='rule family=ipv4 source address=192.0.2.0/24 port port=8081 protocol=tcp accept'; firewall-cmd --reload; systemctl restart httpd; semanage port -l -C
