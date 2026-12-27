# giusta e diversa: equivalenza di /srv/web con /srv/www
semanage fcontext -a -e /srv/www /srv/web; restorecon -RF /srv/web; chmod -R a+rX /srv/web/sito/listino; sed -i 's/^SELINUX=.*/SELINUX=enforcing/' /etc/selinux/config; setenforce 1; matchpathcon /srv/web/sito/x
