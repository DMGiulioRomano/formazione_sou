# giusta: predefinito per indice, UPDATEDEFAULT spento
i=$(grubby --info=/boot/vmlinuz-$(uname -r) | sed -n 's/^index=//p'); grubby --set-default-index=$i; sed -i 's/^UPDATEDEFAULT=.*/UPDATEDEFAULT=no/' /etc/sysconfig/kernel
