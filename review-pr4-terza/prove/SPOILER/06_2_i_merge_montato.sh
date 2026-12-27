# ingenua: merge con il volume montato, resta in sospeso
systemctl stop lab-occupa-app; lvconvert -y --merge vgapp/lvapp-prima; lvs -a vgapp
