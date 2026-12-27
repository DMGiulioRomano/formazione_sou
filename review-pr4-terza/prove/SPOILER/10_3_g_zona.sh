# giusta e diversa: una zona per la rete del monitoraggio
semanage port -m -t http_port_t -p tcp 8081; z="firewall-cmd -q --permanent --zone=monitoraggio"; firewall-cmd -q --permanent --new-zone=monitoraggio; $z --add-source=192.0.2.0/24; $z --add-service=ssh; $z --add-service=http; $z --add-port=8081/tcp; firewall-cmd --reload; systemctl restart httpd; firewall-cmd --list-all --zone=monitoraggio
