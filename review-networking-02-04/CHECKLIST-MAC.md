# Checklist per il Mac (Intel, 8 GB, VirtualBox 7.2)

Dalla voce più rischiosa. Non rivela i guasti.

1. **NAT con un'origine privata** (lezione 04, passo 1). Dalla Arch `ping -c 3 1.1.1.1`, con `sudo tcpdump -n -i any icmp or arp` sulla Debian. Atteso: nessuna risposta. Se risponde, la lezione 04 va riscritta dal passo 1. Dalla 7.1.6 VirtualBox usa libslirp, lo stesso NAT del QEMU con cui ho provato: lì la risposta non arriva e compare `who-has 192.168.10.10 tell 10.0.2.2`.
2. **Ping dalla Debian verso `1.1.1.1`** e `curl` verso `http://1.1.1.1` con risposta `301`. Qui `1.1.1.1` era finto.
3. **Debian 13 vera, prima e dopo un riavvio del router**: `ip route`, `ip -br addr`, `systemctl is-active networking nftables`, `sudo sysctl net.ipv4.ip_forward`. Il client DHCP e il kernel del banco non erano i suoi.
4. **`/etc/nftables.conf` appena installato**: `systemctl is-enabled nftables` dice `disabled`, il file ha `flush ruleset` e la tabella `inet filter`. Poi `sudo apt install -y conntrack`: se `apt` non trova il pacchetto, prima `sudo apt update`.
5. **Tre VM accese insieme**: 2 GB in tutto. Se il Mac rallenta, chiudi il resto prima della lezione 03.
6. **`VBoxManage modifyvm net-rocky --intnet3 srv`** a VM spenta, poi `make rete-stato` mostra `srv`; dopo `NOME=inizio-03 make rete-ripristina` torna `lan`.
7. **Arch vera**: dopo il passo 3 della lezione 03 `ip route` mostra `default via 192.168.10.1 … proto static`; nella lezione 02 l'indirizzo `.150` resta fino al riavvio.
8. **`LEZIONE=02 make rete-guasto`** dal Terminale: una sola richiesta di password, poi «guasto pronto».
