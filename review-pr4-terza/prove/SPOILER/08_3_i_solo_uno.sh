# ingenua: solo il kernel predefinito
grubby --update-kernel=DEFAULT --args=transparent_hugepage=never; sed -i 's/^GRUB_TIMEOUT=.*/GRUB_TIMEOUT=10/' /etc/default/grub; grub2-mkconfig -o /boot/grub2/grub.cfg
