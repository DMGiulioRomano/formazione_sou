# Checklist per il Mac

Ciò che questa review non ha potuto provare qui: niente VirtualBox, niente
macOS, niente bash 3.2, niente Arch né Debian. Parte dalla checklist della
seconda review: tolte le voci chiuse dalle correzioni, aggiornati i numeri di
riga, aggiunte le voci nate dalle correzioni (2, 4, 5).

Le voci vanno dalla più rischiosa: le prime possono fermare il kit, le ultime
cambiano solo una riga di testo. Ogni voce dice quando farla, il comando, che
cosa aspettarsi e che cosa significa se esce altro. Nessuna voce anticipa la
lezione 01: le voci sulla lezione si fanno mentre la segui o dopo.

## Prima di `make rete-crea`

1. **Quale bash gira il kit, e gli array vuoti (sospetto S-02).**

   ```bash
   command -v bash
   ```

   ```bash
   bash --version
   ```

   ```bash
   bash -uc 'a=(); echo ${#a[@]}; f(){ local b=(); echo ${#b[@]}; }; f'
   ```

   - Gli script partono con `#!/usr/bin/env bash`: gira la prima bash del
     `PATH`. È la 3.2 di `/bin/bash`, a meno che Homebrew ne abbia messa una
     più nuova prima.
   - **Atteso:** due righe `0`.
   - **Se esce `unbound variable`:** con quella bash il kit si ferma a ogni
     `rete-crea` (`crea-banco.sh:104`), in `rete-avvia` con tutte le VM già
     accese (`rete.sh:136`) e in `rete-pronto` (`rete.sh:294`). Segnalarlo
     come reperto.

2. **Il `sed` di macOS e i nomi delle istantanee (correzione di R11).**

   ```bash
   printf 'SnapshotName="a"\nSnapshotName-1="b.c"\nSnapshotName-1-1="d"\n' | sed -n 's/^SnapshotName\(-[0-9]*\)*="\(.*\)"$/\2/p'
   ```

   - **Atteso:** tre righe, `a`, `b.c`, `d`.
   - **Se ne esce meno, o un errore:** il `sed` di macOS legge diversamente il
     gruppo ripetuto. Il kit direbbe che un'istantanea non c'è quando c'è:
     `rete-pronto`, `rete-istantanea`, `rete-ripristina` e `lab-clona` ne
     dipendono (`rete.sh:34`, `crea-banco.sh:35`, `lab.sh:141`).

3. **La versione di `awk`.**

   ```bash
   awk --version
   ```

   - **Atteso:** l'awk di Kernighan, `awk version 2020…` o simile. Il
     programma di `crea-banco.sh` è stato provato con `original-awk`, lo
     stesso awk.
   - **Se è un'altra:** dopo `make rete-crea`, controllare che la tabella
     finale abbia le tre VM.

## Dopo `make rete-crea` e `make rete-avvia`

4. **Quanto dura il lock di una VM dopo lo spegnimento (T07).** Solo su un
   banco da rifare comunque, a fine giornata, con le VM accese:

   ```bash
   make rete-distruggi
   ```

   - **Atteso:** tre righe «… eliminata.».
   - **Se esce «Cannot unregister the machine … while it is locked»:** il
     `sleep 1` di `rete.sh:344-346` non basta su questo Mac, e T07 da minore
     diventa un fastidio di ogni sessione. Rilanciare finisce il lavoro.

5. **`rete-distruggi` con `QUALI` (T02).** Solo se T02 è stato corretto, e
   su un banco da rifare:

   ```bash
   QUALI=lab-arch make rete-distruggi
   ```

   - **Atteso:** un rifiuto del kit, senza domanda, e `lab-arch` ancora in
     `VBoxManage list vms`.
   - **Se chiede conferma:** T02 non è corretto. Rispondere `n`.

6. **`rete-stato` legge le reti di ogni scheda.**

   ```bash
   make rete-stato
   ```

   - **Atteso:** per ogni scheda collegata a una rete, il nome della rete nella
     colonna dopo il tipo, come nella tabella di `00-percorso.md`.
   - **Se in quella colonna c'è solo `-`:** il `sed -E` di `rete.sh:106` si
     comporta diversamente sul `sed` di macOS.

7. **I nomi delle schede dentro le VM.** In `net-arch`, `net-rocky` e
   `net-debian`:

   ```bash
   ip -br link
   ```

   - **Atteso:** `enp0s3`, `enp0s8`, `enp0s9`.
   - **Se sono altri** (per esempio `ens3`): i profili del percorso e i
     comandi delle lezioni non trovano la scheda. In QEMU è successo finché la
     macchina dava gli slot PCI per ACPI; VirtualBox non li dà.

8. **Le opzioni DHCP che `vmnet` dà su `gestione` (R02).** Sulla Rocky, dopo
   il riquadro di preparazione del percorso:

   ```bash
   ip route
   ```

   - **Atteso:** una sola rotta `default`, via `10.0.2.2` su `enp0s3`;
     nessuna da `enp0s8`.
   - **Se c'è una `default` da `enp0s8`:** il DHCP di `vmnet` consegna un
     gateway, e le risposte potrebbero uscire dalla scheda sbagliata. Va
     segnalato.

## Durante la lezione 01

9. **Lo stato di `enp0s9` sulla Rocky (R23).** Al passo 2, e di nuovo cinque
   minuti dopo:

   ```bash
   nmcli -f DEVICE,STATE,CONNECTION device
   ```

   - **Atteso:** `connecting (getting IP configuration)` con il profilo
     automatico, oppure `disconnected` senza profilo, come dice la riga 123.
     In QEMU i tentativi durano circa 46 s, quattro di fila, poi cinque minuti
     di pausa (`log/T105b.log`).
   - **Se esce un terzo stato, o resta sempre lo stesso:** annotarlo; la riga
     123 della lezione va adattata a VirtualBox.

10. **Il `metric` della rotta di `lan` sulla Rocky (R22).** Dopo il passo 4:

    ```bash
    ip route
    ```

    - **Atteso:** `192.168.10.0/24 … metric 101`, con `gestione` a 100, come
      dice la riga 210; in QEMU anche dopo un riavvio.
    - **Se è un altro:** la riga lo prevede («101 se hai seguito il
      percorso»); annotarlo comunque, per capire quale scheda ha preso 100.

11. **La rotta del Mac verso le due reti.** Prima del passo 7:

    ```bash
    route -n get 192.168.56.20
    ```

    ```bash
    route -n get 192.168.10.20
    ```

    - **Se la seconda dà «not in table»:** il Mac non ha rotta predefinita
      (niente Wi-Fi né cavo) e la «Verifica» del passo 7 non ha la riga da
      confrontare.

12. **La rete di casa.**

    ```bash
    ipconfig getifaddr en0
    ```

    - **Se l'indirizzo è in `192.168.10.0/24`:** al passo 7 il ping del Mac a
      `192.168.10.20` può ricevere risposta da una macchina di casa. La
      lezione lo prevede e chiede di segnalarlo.

13. **La modalità invisibile del firewall di macOS.**

    ```bash
    /usr/libexec/ApplicationFirewall/socketfilterfw --getstealthmode
    ```

    - **Se è attiva:** dalla Arch `ping 192.168.56.1` non riceve risposta,
      mentre `ssh` dal Mac funziona. La lezione lo nomina fra i punti «Da
      verificare al primo giro».

14. **La sezione del guasto.** Mentre la fai, conserva l'output esatto dei
    comandi che la lezione ti fa lanciare. Il confronto con ciò che le prove
    hanno visto si fa dopo, con `SPOILER-guasto-01.md` della seconda e di
    questa review.

## Arch e Debian (non provate: immagini rifiutate dal proxy)

15. **Arch, prima del passo 4.**

    ```bash
    networkctl list
    ```

    - Annotare lo stato di `enp0s9`.
    - Dopo la modifica del passo 4, `networkctl reload` deve applicarla anche
      a una scheda che `20-wired.network` teneva già in DHCP: controllare con
      `ip -4 addr show enp0s9`.

16. **Arch, all'avvio.**

    ```bash
    systemctl status systemd-networkd-wait-online
    ```

    - Annotare se aspetta e quanto: è l'equivalente di ciò che sulla Rocky fa
      `NetworkManager-wait-online` (60 s e `degraded`, provato in QEMU).

17. **Debian, il router.** Nella lezione 01 resta spento. Quando servirà:
    `/etc/network/interfaces` (ifupdown), `sudo` installato per l'utente,
    `/etc/hosts` con il nome della macchina.

## Casi rari

18. **Una rete host-only disattivata blocca `rete-crea`.** Solo se in
    `VBoxManage list hostonlynets` ce n'è una disattivata nello stesso
    intervallo: `rete-crea` la tratta come un conflitto. Il sorgente dice che
    è giusto (una VM ci si attacca lo stesso); va visto una volta.
