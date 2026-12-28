# Checklist per il Mac (Intel, 8 GB, VirtualBox 7.2)

Dalla voce più rischiosa. Non rivela il guasto.

1. **Chi risponde su `gestione`** (passo 2). Dalla Arch, `nmap --script broadcast-dhcp-discover -e enp0s8`. Atteso: `Response 1 of 1`, con `Server Identifier: 192.168.56.1`. Qui quel server era un `dnsmasq` che faceva la parte di `vmnet`. Se dal Mac non risponde nessuno, o risponde con un altro indirizzo, va corretta la verifica del passo 2; la lezione resta valida finché non compare `192.168.56.30`.
2. **`LEZIONE=05 make rete-guasto`** dal Terminale: una sola richiesta di password, il cavo della scheda 3 staccato e riattaccato, poi `Lezione 05: guasto pronto.`. Subito dopo `make rete-stato` mostra la scheda 3 di `net-arch` con `cavo on`.
3. **`make rete-crea` sul banco già fatto**: aggiunge solo `net-arch2`. `make rete-stato` mostra le istantanee delle altre tre com'erano.
4. **Tre VM accese insieme** (passi 5 e 6): Debian e due Arch, 1,5 GB in tutto. In Monitoraggio Attività la pressione della memoria non arriva al rosso.
5. **I messaggi di SSH dal Mac** (passi 5 e 6), con la versione di `ssh -V`: alla prima connessione a `.40` c'è `known by the following other names/addresses`; dopo il passo 6 il riquadro `REMOTE HOST IDENTIFICATION HAS CHANGED!`.
6. **La Debian vera, passo 1**: `sudo ss -lunp 'sport = :67 or sport = :68'` mostra `dnsmasq` su `0.0.0.0%enp0s9:67`. Il nome del client sulla 68 dipende dall'installazione.
7. **La Arch installata a mano**, non dall'immagine ufficiale: al passo 4 `journalctl -u systemd-networkd -n 3` mostra `Could not set hostname: Access denied`. Se c'è `polkit` la riga può mancare.
8. **I tempi del passo 3**: due righe ogni 50-60 secondi.
