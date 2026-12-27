# giusta: fdisk interattivo (n, w), poi il nome con x n / sfdisk --part-label
d=$(lsblk -dnpo NAME,SERIAL | awk '/2222/{print $1}'); printf 'n\n2\n\n+1G\nx\nn\n2\nindici\nr\nw\n' | fdisk $d; lsblk $d
