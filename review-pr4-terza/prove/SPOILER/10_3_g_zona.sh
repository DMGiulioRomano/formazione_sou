# giusta e diversa: una zona per la rete del monitoraggio
semanage port -m -t http_port_t -p tcp 8081; firewall-cmd --permanent --new-zone=monitoraggio; firewall-cmd --permanent --zone=monitoraggio --add-source=192.0.2.0/24 --add-service=ssh --add-service=http --add-port=8081/tcp; firewall-cmd --reload; systemctl restart httpd; firewall-cmd --list-all --zone=monitoraggio
