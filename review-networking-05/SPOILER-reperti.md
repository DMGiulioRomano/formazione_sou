# SPOILER: i reperti sul guasto della lezione 05

> [!WARNING]
> Qui ci sono la causa del guasto e le riparazioni. Se devi ancora fare la lezione, chiudi il file.

Il guasto: il server DHCP consegna un gateway sbagliato, `192.168.1.1` (opzione 3). Si ripara in `lan.conf` sul router, poi il client deve rinnovare.

## Reperto 2: la verifica passa anche se la riparazione è sul client

`05-dhcp.md:607`. Lo studente vede `default via 192.168.1.1` sulla Arch e rimette il file della lezione 04, con `Address=` e `Gateway=` scritti a mano. È la prima cosa che viene in mente a chi ha appena fatto le lezioni 03 e 04.

- Il `curl` stampa `301`, anche dopo il riavvio, e la Arch ha sempre `192.168.10.10`: la «Verifica» è soddisfatta.
- Il router distribuisce ancora il gateway sbagliato: la `net-arch2`, che chiede l'indirizzo al DHCP, non naviga.

Log: `log/giro/SPOILER-soloclient.log`. La correzione aggiunge alla «Verifica» un `curl` dalla `net-arch2`.

Aggiungere soltanto `Gateway=192.168.10.1` accanto a `DHCP=ipv4`, invece, non fa tornare il `curl`: `systemd-networkd` scrive anche una rotta per il DNS ricevuto, `1.1.1.1 via 192.168.1.1`, più precisa della `default`. È un caso in cui lo studente resta con una mezza riparazione e un dubbio; gli indizi 2 e 3 lo riportano sul server.

## Reperto 3: il ciclo senza uscita dello script

`lab/networking/guasti/05.sh:74`, `:152` e `:158`. Dopo una riparazione tentata sul client:

| Sulla Arch | Cosa risponde lo script | Dopo il passo 7 rifatto alla lettera |
|---|---|---|
| `Gateway=` accanto a `DHCP=ipv4` | uscita 6, «Rifai il passo 7» | di nuovo uscita 6 |
| `Address=` e `Gateway=` a mano | uscita 3, «rifai il passo 7» | di nuovo uscita 3 |

Il passo 7 riscrive solo `lan.conf` sul router e lancia `networkctl reconfigure`. Il file della Arch, `10-lan.network`, si scrive al passo 2. Il messaggio manda quindi lo studente a rifare un passo che non può cambiare niente, e l'unica uscita è `inizio-05`, cioè tutta la lezione da capo.

La correzione (`SPOILER-proposte-guasti.diff`) manda al passo 2 e poi al 7, e separa dal codice 3 il caso del client senza `192.168.10.10` nel file dei lease (codice 7). Log: `SPOILER-clientefisso.log`, `SPOILER-clientestatico.log`, e con lo script corretto `SPOILER-dopocorrezione.log`.

Il ciclo si incontra anche riparando bene: chi prova prima `Gateway=` sulla Arch, vede che non basta, corregge il server e lascia la riga dov'è, ha il `curl` a `301` e lo script che rifiuta.

## Reperto 9: una riparazione giusta che lo script non accetta

L'opzione si può dare a `dnsmasq` anche all'avvio, con `DNSMASQ_OPTS="--dhcp-option=3,192.168.10.1"` in `/etc/default/dnsmasq`. La Arch naviga, ma quell'opzione vince su quella che lo script scrive nei file: il guasto non compare, lo script se ne accorge ed esce con 6. Non dice «guasto pronto» a vuoto, ma il consiglio è sbagliato anche in questo caso. La lezione non nomina mai quel file, quindi non propongo correzioni. Log: `log/giro2/SPOILER-opzioniavvio.log`.

## Le riparazioni che funzionano, e dopo le quali il guasto si rifà

Tutte provate, con il `curl` a `301` dopo la riparazione e di nuovo il sintomo dopo il rilancio:

- riga dell'opzione corretta, tolta, scritta con il numero (`3`), con `0.0.0.0`, con `dhcp-option-force`, spostata in `/etc/dnsmasq.conf`;
- opzione legata a un'etichetta (`set:`/`tag:`) dell'intervallo o della prenotazione;
- prenotazione per nome invece che per MAC, lease infinito, maschera scritta nell'intervallo;
- `lan.conf` rinominato senza `.conf`, oppure collegamento simbolico a un file altrove.

## Una trappola che non è della lezione

`cp lan.conf lan.conf.bak` in `/etc/dnsmasq.d` prima di modificare: il servizio di Debian legge ogni file di quella cartella, e con le parole chiave ripetute non parte. Il journal dice quale file: `illegal repeated keyword at line 2 of /etc/dnsmasq.d/lan.conf.bak`. `sudo dnsmasq --test` da solo dice ancora `OK`, ma la lezione lo spiega già al passo 1. Lo script rifiuta con «rifai il passo 7», che da solo non basta finché c'è la copia. Log: `log/giro/SPOILER-copia.log`, `log/giro2/SPOILER-uscita-finale.log`.
