# ingenua: 8081 aperta a tutti
semanage port -m -t http_port_t -p tcp 8081; firewall-cmd --permanent --add-port=8081/tcp; firewall-cmd --reload; systemctl restart httpd
