# Checklist da fare sul Mac (VirtualBox 7.2.22, macOS)

Ciò che nessun livello della review può provare. Ordine: dal più rischioso. Diciassette voci; le ultime cinque confermano cose già viste nel sorgente o in QEMU. Un quarto d'ora, con il banco già creato (`make rete-crea`) e prima di `make rete-pronto`, salvo dove detto.

| # | Cosa | Comando sul Mac | Atteso | Se è diverso |
|---|---|---|---|---|
| 1 | Il DHCP di `gestione` dà un gateway? (S6) | `make rete-avvia`, poi in `net-arch` (`ssh -p 2210 remoto@127.0.0.1`): `ip route` | una sola `default`, `via 10.0.2.2 dev enp0s3`; su `enp0s8` solo `192.168.56.0/24` | se c'è `default via 192.168.56.1 dev enp0s8`, `pacman`/`dnf` possono uscire dalla rete sbagliata: nel percorso, `DHCP=no` per `enp0s8` (Arch) e `ipv4.never-default yes` (Rocky), oppure disattivare il DHCP di `gestione` |
| 2 | Formato reale di `list hostonlynets` | `VBoxManage list hostonlynets` | righe `Name:            gestione`, `LowerIP:         192.168.56.1` (come `banco/formati.md`) | se le etichette sono diverse, `crea-banco.sh:61-63` non trova più la rete e ne crea una seconda |
| 3 | Arch: `networkctl reload` applica il file nuovo? (percorso passo 3, lezione 01 passo 4) | in `net-arch`, dopo il `printf` del percorso: `networkctl reload; ip -br addr show enp0s8` | `192.168.56.10/24` subito | se manca, aggiungere `networkctl reconfigure enp0s8` (e `enp0s9` nella lezione 01) |
| 4 | Altre interfacce del Mac su 192.168.56.0/24 (S1, R01) | `ifconfig \| grep 'inet 192.168.5[6-9]'` a banco spento | niente | se c'è (VPN, Docker, altro hypervisor), la rete `gestione` va spostata (`GESTIONE_RETE=192.168.57`) |
| 5 | L'interfaccia del Mac su `gestione` | con una VM del banco accesa: `ifconfig \| grep -B3 192.168.56.1` e `route -n get 192.168.56.20` | un `bridgeNNN` con `192.168.56.1`; `interface: bridgeNNN` | annotare il nome nella lezione 01 (passo 7) |
| 6 | Il guasto su VirtualBox vero (E08) | a lezione 01 finita, rifare il guasto: `LEZIONE=01 make rete-guasto`, poi in `net-rocky`: `sudo journalctl -k -n 20 \| grep enp0s9` | vedi `SPOILER-guasto-01.md` (B03 ed E08) | aggiornare il testo del guasto |
| 7 | `rete-distruggi` subito dopo `poweroff` | con `net-arch` accesa: `echo y \| make rete-distruggi` | tre «eliminata» | se fallisce con «locked», alzare `sleep 1` o aspettare lo stato `poweroff` (`log/D13.log`) |
| 8 | Spegnimento ACPI | `time make rete-spegni`, poi `make rete-stato` ogni 5 s | torna subito; `poweroff` entro ~20 s | se una VM resta `running` (Arch senza `acpid`? Debian senza `systemd-logind`?), il percorso deve dirlo |
| 9 | Arch: `systemd-networkd-wait-online` all'avvio (S7) | in `net-arch` dopo `make rete-pronto` e un riavvio: `systemd-analyze blame \| head -3` | nessuna attesa lunga | con `enp0s9` in DHCP (da `20-wired.network`) senza server, `wait-online` può aspettare 2 min: `RequiredForOnline=no` o `[Match]` più stretto in `20-wired.network` |
| 10 | Debian: servizio di rete, nome della quarta scheda, pacchetti | in `net-debian`: `ls /etc/network/interfaces; systemctl is-active networking systemd-networkd NetworkManager; ip -br link; sudo apt install -y tcpdump traceroute bind9-dnsutils ncat nftables` | `ifupdown` attivo; schede `enp0s3`, `enp0s8`, `enp0s9`, `enp0s10`; pacchetti trovati | il percorso dice già di fermarsi se `interfaces` non c'è |
| 11 | Arch: pacchetti del percorso | `pacman -Syu --needed tcpdump traceroute bind nmap nftables` | tutti trovati; `dig` e `ncat` presenti | correggere i nomi |
| 12 | Debian: avviso di `sudo` dopo il cambio di nome | dopo il comando del percorso: `sudo true` | nessun «unable to resolve host» | rivedere la riga `sed` su `/etc/hosts` |
| 13 | `setlinkstate` nel giornale del kernel (passo 3) | in `net-rocky`: `sudo journalctl -k -n 30 \| grep enp0s9` dopo `controlvm net-rocky setlinkstate3 off/on` | `e1000: enp0s9 NIC Link is Down` e `... is Up 1000 Mbps Full Duplex` | correggere la «Verifica» del passo 3 |
| 14 | `controlvm` resta nella configurazione (S8) | `VBoxManage controlvm net-rocky setlinkstate3 off`, spegni, `make rete-stato` | `scheda 3 … cavo off` anche a VM spenta (dal sorgente: `SaveSettings`) | se torna `on`, la lezione può dirlo come differenza fra `controlvm` e `modifyvm` |
| 15 | Rete interna fra VM dello stesso utente | `make rete-avvia` dall'utente che usa il Mac, poi il ping del passo 5 | risponde | manuale §13.7.9.1: con utenti diversi non funziona |
| 16 | Firewall di macOS in modalità invisibile (passo 7) | `/usr/libexec/ApplicationFirewall/socketfilterfw --getstealthmode`, poi dalla Arch `ping -c 2 192.168.56.1` | se attiva, nessuna risposta | dirlo nella «Verifica» del passo 7 |
| 17 | `ping` del Mac verso `192.168.10.20` (passo 7) | `ping -c 2 192.168.10.20; route -n get 192.168.10.20` | perso o «Request timeout», `interface: en0` (la rete di casa) | se la rete di casa è 192.168.10.0/24, cambiare la rete `lan` |

Note:
- Le voci 1 e 5 si fanno insieme, con il banco appena creato; la 6 (il guasto) solo dopo aver fatto la lezione 01.
- Voce 9 (attesa all'avvio): sulla Rocky è già confermata in QEMU (R09); sul Mac basta `systemd-analyze blame | head -3` anche in `net-rocky`.
- Voce 13 (giornale del kernel): in QEMU, con la e1000, le righe sono `e1000: enp0s9 NIC Link is Down` e `e1000: enp0s9 NIC Link is Up 1000 Mbps Full Duplex, Flow Control: RX` (`log/F06.log`).
