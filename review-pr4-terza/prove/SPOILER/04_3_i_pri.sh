# ingenua: riscrive la riga della partizione e perde pri=10 (resta attiva ora, non al prossimo avvio)
swapoff /srv/dati/swapfile; rm /srv/dati/swapfile; sed -i '\|^/srv/dati/swapfile|d; s/pri=10/defaults/' /etc/fstab; systemctl daemon-reload; echo 'vm.swappiness=10' >/etc/sysctl.d/90-swap.conf; sysctl --system >/dev/null; grep swap /etc/fstab
