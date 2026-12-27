# ingenua: solo la configurazione attiva
firewall-cmd --add-service=http; firewall-cmd --remove-port=3306/tcp
