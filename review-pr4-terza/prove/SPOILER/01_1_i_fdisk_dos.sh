# ingenua: fdisk senza g (tabella dos)
d=$(lsblk -dnpo NAME,SERIAL | awk '/2222/{print $1}'); printf 'n\np\n1\n\n+1G\nw\n' | fdisk $d
