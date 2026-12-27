# Sospetti iniziali (SPOILER: parla dei guasti)

Scritti dopo aver letto lezioni e kit, prima di leggere «Da verificare al primo giro» di 03 e 04 e prima di ogni prova.
Quella della 02 l'ho vista per errore durante la prima lettura.

## Script dei guasti
- S1 `04.sh`: se nel file c'è più di una riga che combacia, esce con 3 e dice «rifai il passo 5». Il passo 5 aggiunge in fondo (`tee -a`): rifarlo peggiora il conteggio e non se ne esce.
- S2 `04.sh`, «Rifai il guasto» dei Dopo dopo una riparazione alternativa giusta (insieme di reti, seconda regola, `snat`): «pronto» senza sintomo, oppure rifiuto con S1.
- S3 `02.sh`: guarda solo che esista un profilo `lan`; chi ha riparato ricreando il profilo con un altro nome riceve l'invito a rifare la 01. `03.sh` cerca invece dalla scheda.
- S4 variabili: la VM si controlla per nome (`SERVER`), ma si entra per indirizzo (`GESTIONE_RETE.SERVER_ID`, `UTENTE`): le due cose possono non coincidere, e nel server nessuno controlla il nome della macchina.
- S5 interruzione fra modifica e attivazione: resta un guasto «dormiente» che esce al riavvio.
- S6 `04.sh`: `systemctl restart nftables` fallito lascia il router senza regole e il file già cambiato; il messaggio parla di password.
- S7 `conntrack -F ... || true`: se `conntrack` manca, il guasto è pronto ma le voci vecchie restano.

## Continuità
- S8 comandi con `>>` / `tee -a` rifatti (03 passo 1, 03 passo 3, 04 passo 5): doppioni. Cosa fa ifupdown con due stanze uguali?
- S9 ritorno a `inizio-02` dopo aver iniziato la 03: la Debian resta avanti.
- S10 riparazione alternativa della 02 (profilo nuovo) e passo 2 della 03, che chiama il profilo `lan` per nome.

## Tecnica
- S11 04, passo 2: «Solo lì si sa da quale scheda esce». Anche `forward` conosce `oifname`.
- S12 Debian 13: dhcpcd o dhclient, forma della riga `default`; `rp_filter` di serie.
- S13 Arch: `networkctl reload` + `reconfigure`, messaggi di iputils recente, indirizzo aggiunto a mano che sopravvive o no.
- S14 04, passo 4: scelta della porta nuova quando la vecchia voce è in TIME_WAIT, sui kernel recenti.
- S15 NAT di VirtualBox 7.2: è ancora «derivato da slirp»? ICMP su macOS?
