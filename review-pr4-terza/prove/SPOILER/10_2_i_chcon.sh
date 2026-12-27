# ingenua: chcon e basta
chcon -R -t httpd_sys_content_t /srv/web; chmod -R a+rX /srv/web/sito/listino; sed -i 's/^SELINUX=.*/SELINUX=enforcing/' /etc/selinux/config; setenforce 1
