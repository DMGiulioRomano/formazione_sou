---
tags:
  - networking
  - nota
aliases:
  - Il firewall
---
# Il firewall: chi decide che cosa passa

Un firewall con stato si progetta in quest'ordine: **inventario** dei flussi, **via del ritorno**, regole che lasciano passare, e per ultimo lo scarto di tutto il resto.

## Da quale catena passa un pacchetto

| Il pacchetto | Passa da |
|---|---|
| è destinato alla macchina, a uno **qualsiasi** dei suoi indirizzi | `prerouting` → `input` |
| la attraversa | `prerouting` → `forward` → `postrouting` |
| lo genera lei | `output` → `postrouting` |

Una regola nella catena sbagliata non dà errori e non fa niente. Sul router, `input` protegge il router; `forward` protegge chi sta dietro.

## Come si legge una catena

1. Dall'alto in basso: la prima regola con un verdetto chiude la catena. `counter` e `log` non sono verdetti.
2. In fondo decide la **policy**.
3. Più catene sullo stesso hook si leggono in ordine di priorità, dal numero più basso.
4. **`drop` è definitivo, `accept` vale solo per la sua catena:** un'altra catena, anche in un'altra tabella, può scartare ciò che la tua ha accettato.

## Lo stato

- `established,related accept`, in alto: fa passare il seguito e le risposte di tutto, errori ICMP compresi. Senza, un router non riceve nemmeno le risposte alle **proprie** domande.
- Le regole per porta decidono solo chi può **cominciare**.
- Togliere una regola non chiude le connessioni aperte: quelle passano dalla riga dello stato. Per chiuderle si tolgono da conntrack (`conntrack -D`).

## Che cosa ci si dimentica

| Dimenticato | Quando ci si accorge |
|---|---|
| `lo` | subito, con errori che parlano d'altro |
| DHCP (UDP 67) verso il router | a metà del lease, o alla scadenza: ore dopo |
| errori ICMP | quando un pacchetto è troppo grande |
| DNS in TCP | con la prima risposta lunga |
| il file che si carica all'avvio | al riavvio |

## `drop` o `reject`

| | Il client legge | Dopo |
|---|---|---|
| `drop` | scaduta | tutta la sua attesa |
| `reject with icmpx admin-prohibited` | irraggiungibile, `No route to host` | subito |
| `reject with tcp reset` | rifiutata, come se non ascoltasse nessuno | subito |

`reject` verso le proprie reti, `drop` verso internet. `drop` non nasconde la macchina. Il TTL dell'errore, con `nmap --reason`, dice quanto è lontano chi ha risposto.

## Cambiare le regole da lontano

1. Un file di lavoro, controllato con `nft -c -f`.
2. **Prima** di caricarlo, un timer che ricarica il file buono (`systemd-run --on-active=…`).
3. `nft -f`: sostituisce tutto in un colpo solo. `systemctl stop nftables` invece svuota le regole.
4. La prova si fa con una connessione **nuova**: quella già aperta passa comunque.
5. Solo dopo si ferma il timer e si salva.

`firewalld` ha la stessa idea già dentro: ciò che si cambia senza `--permanent` sparisce con `--reload`.

## Quale regola lo scarta

- Le regole le conosci: `nft reset rules`, una prova, `nft -a list chain …`: guarda quale contatore sale.
- Non le conosci tutte: `meta nftrace set 1` in una catena che viene prima delle altre, poi `nft monitor trace`. L'ultima riga è il verdetto, con la tabella e la catena che l'hanno dato.

## nftables o firewalld

Un programma solo per macchina. nftables a mano su un router, dove le regole incrociano reti e NAT; `firewalld` su un server, dove la domanda è «quali servizi, da quale rete». Una tabella tua accanto a quella di `firewalld` può solo togliere: il tuo `accept` non salva ciò che lui scarta, il tuo `drop` non compare in `firewall-cmd --list-all`. Dove la sua tabella non ha `flags owner`, `flush ruleset` gliela cancella.

---

**Area:** [[mappa-networking|Networking]]  
**Fonte:** [[08-firewall|Networking 08]]; `nft(8)`, `conntrack(8)`, `systemd-run(1)`, `firewall-cmd(1)`; RFC 1812, 2979; documentazione di Red Hat Enterprise Linux 9  
**Vedi anche:** [[porte-tcp-udp|Porte, TCP e UDP]] · [[nat-port-forwarding|NAT e inoltro di porta]] · [[ss-porte|Leggere ss]]
