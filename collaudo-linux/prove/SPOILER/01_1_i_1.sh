# ingenua: fdisk senza g (tabella dos)
d=$(disco_del_ticket); printf 'n\np\n1\n\n+1G\nw\n' | fdisk $d
