# Checklist per il Mac

Ciò che la review non ha potuto provare qui: niente VirtualBox, niente macOS,
niente bash 3.2, e le immagini di Arch e Debian rifiutate dal proxy. Le voci
sono ordinate dalla più rischiosa: le prime possono fermare il kit, le ultime
cambiano solo una riga di testo.

Ogni voce dice quando farla, il comando, che cosa aspettarsi e che cosa
significa se esce altro. Nessuna voce anticipa la lezione 01: le voci sulla
lezione si fanno mentre la segui o dopo.

## Prima di `make rete-crea`

1. **bash 3.2 e gli array vuoti (sospetto S-02).** Sul Mac:

   ```bash
   command -v bash
   ```

   ```bash
   /bin/bash -uc 'a=(); echo ${#a[@]}; f(){ local b=(); echo ${#b[@]}; }; f'
   ```

   - **Atteso:** due righe `0`.
   - **Se esce `unbound variable`:** il kit, lanciato con la bash 3.2, si ferma
     a ogni `rete-crea` (`crea-banco.sh:99`) e in `rete-avvia` con tutte le VM
     già accese (`rete.sh:122`). Conta la bash che `command -v bash` trova per
     prima: gli script partono con `#!/usr/bin/env bash`.

2. **La versione di `awk`.**

   ```bash
   awk --version
   ```

   - **Atteso:** l'awk di Kernighan, `awk version 2020…` o simile. Il programma
     di `crea-banco.sh` è stato provato con `original-awk`, lo stesso awk.
   - **Se è un'altra:** rilanciare `make help` e controllare che l'elenco dei
     target sia uguale a quello di `rete.sh help`.

## Dopo `make rete-crea` e `make rete-avvia`

3. **I nomi delle schede dentro le VM.** In `net-arch`, `net-rocky` e
   `net-debian`:

   ```bash
   ip -br link
   ```

   - **Atteso:** `enp0s3`, `enp0s8`, `enp0s9`.
   - **Se sono altri** (per esempio `ens3`): in QEMU è successo finché la
     macchina dava gli slot PCI per ACPI (decisione D-06 in `STATO.md`).
     VirtualBox non li dà, quindi non dovrebbe succedere; se succede, i
     profili del percorso e i comandi delle lezioni non trovano la scheda.

4. **Lo spegnimento del banco intero (sospetto S-01).** Solo su un banco da
   rifare comunque, a fine giornata:

   ```bash
   make rete-distruggi
   ```

   con le VM ancora accese.

   - **Atteso:** tre righe «… eliminata.».
   - **Se esce «Cannot unregister the machine … while it is locked»:** il
     `sleep 1` di `rete.sh:304` non basta sul Mac. Rilanciare dopo qualche
     secondo finisce il lavoro; segnalarlo come reperto.

5. **`rete-stato` legge le reti di ogni scheda.**

   ```bash
   make rete-stato
   ```

   - **Atteso:** per ogni scheda collegata a una rete, il nome della rete nella
     colonna dopo il tipo, come nella tabella di `00-percorso.md`.
   - **Se in quella colonna c'è solo `-`:** il `sed -E` di `rete.sh:103` si comporta
     diversamente sul sed di macOS (le sue pagine di manuale non erano
     raggiungibili, T403c).

6. **Le opzioni DHCP che `vmnet` dà su `gestione`.** Sulla Rocky, dopo il
   riquadro di preparazione del percorso:

   ```bash
   ip route
   ```

   - **Atteso:** una sola rotta `default`, via `10.0.2.2` su `enp0s3`; nessuna
     da `enp0s8`.
   - **Se c'è una `default` da `enp0s8`:** il DHCP di `vmnet` consegna un
     gateway, e le risposte dei pacchetti potrebbero uscire dalla scheda
     sbagliata. Va segnalato (R02, `REPERTI.md`).

## Durante la lezione 01

7. **Lo stato di `enp0s9` sulla Rocky (R23).** Al passo 2, e di nuovo cinque
   minuti dopo:

   ```bash
   nmcli -f DEVICE,STATE,CONNECTION device
   ```

   - **Atteso dalla review:** `connecting (getting IP configuration)` nei primi
     tre minuti circa dall'avvio, poi `disconnected` senza profilo per cinque
     minuti, poi di nuovo `connecting`.
   - **Se resta sempre `connecting`:** R23 non vale su VirtualBox. Annotarlo.

8. **Il nome del profilo automatico sulla Rocky.**

   ```bash
   nmcli connection show
   ```

   - **Atteso dalla lezione:** `Wired connection 1`.
   - **Se è «Connessione via cavo 1»:** la Rocky è installata in italiano.
     Non è un errore, ma i comandi che usano quel nome vanno scritti con il
     nome italiano.

9. **Il `metric` della rotta di `lan` sulla Rocky (R22).** Dopo il passo 4:

   ```bash
   ip route
   ```

   - **Atteso dalla review:** `192.168.10.0/24 … metric 101`, con `gestione` a
     100.
   - **Se è 102:** vale il testo della lezione e R22 va ritirato.

10. **La rotta del Mac verso le due reti.** Prima del passo 7:

    ```bash
    route -n get 192.168.56.20
    ```

    ```bash
    route -n get 192.168.10.20
    ```

    Sono i comandi del passo 7; qui serve solo il caso particolare.
    - **Se la seconda dà «not in table»:** il Mac non ha rotta predefinita
      (niente Wi-Fi né cavo) e la «Verifica» del passo 7 non ha la riga da
      confrontare.

11. **La rete di casa.**

    ```bash
    ipconfig getifaddr en0
    ```

    - **Se l'indirizzo è in `192.168.10.0/24`:** al passo 7 il ping del Mac a
      `192.168.10.20` può ricevere risposta da una macchina di casa. La
      lezione lo prevede e chiede di segnalarlo.

12. **La modalità invisibile del firewall di macOS.**

    ```bash
    /usr/libexec/ApplicationFirewall/socketfilterfw --getstealthmode
    ```

    - **Se è attiva:** dalla Arch `ping 192.168.56.1` non riceve risposta,
      mentre `ssh` dal Mac funziona. La lezione lo nomina fra i punti «Da
      verificare al primo giro».

13. **La sezione del guasto.** Mentre la fai, conserva l'output esatto dei
    comandi che la lezione ti fa lanciare. Il banco usato dalla review non
    riproduce tutto ciò che stampa una VirtualBox vera; il confronto si fa
    dopo, con `SPOILER-guasto-01.md`.

## Arch e Debian (non provate: immagini rifiutate dal proxy)

14. **Arch, prima del passo 4.**

    ```bash
    networkctl list
    ```

    - Annotare lo stato di `enp0s9`.
    - Dopo la modifica del passo 4, `networkctl reload` deve applicarla anche a
      una scheda che `20-wired.network` teneva già in DHCP: controllare con
      `ip -4 addr show enp0s9`.

15. **Arch, all'avvio.**

    ```bash
    systemctl status systemd-networkd-wait-online
    ```

    - Annotare se aspetta e quanto: è l'equivalente di ciò che sulla Rocky fa
      `NetworkManager-wait-online` (60 s e `degraded`, provato in QEMU).

16. **Debian, il router.** Nella lezione 01 resta spento. Quando servirà:
    `/etc/network/interfaces` (ifupdown), `sudo` installato per l'utente,
    `/etc/hosts` con il nome della macchina. Sono le domande che il percorso
    lascia aperte per la Debian.

## Casi rari

17. **Una rete host-only disattivata blocca `rete-crea`.** Solo se in
    `VBoxManage list hostonlynets` ce n'è una disattivata nello stesso
    intervallo: `rete-crea` la tratta come un conflitto. Il sorgente
    dice che è giusto (una VM ci si attacca lo stesso); va visto una volta.

18. **Un intervallo di `gestione` fuori da `192.168.56.0/21` (R03).** Solo per
    curiosità, su una rete di prova:

    ```bash
    VBoxManage hostonlynet add --name=prova --netmask=255.255.255.0 --lower-ip=10.99.0.2 --upper-ip=10.99.0.9
    ```

    poi la si toglie con `VBoxManage hostonlynet remove --name=prova`.
    - **Se `vmnet` la rifiuta:** il vincolo del commento di `config.sh` vale
      anche per le host-only network, e R03 va ridimensionato.
