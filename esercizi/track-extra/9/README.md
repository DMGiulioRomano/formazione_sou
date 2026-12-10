# Esercizio PORTSCANNER track extra

## Consegna

PORTSCANNER: Supponiamo di avere 2 VM sul vostro laptop che riescano a "vedersi" lato rete. Scrivere uno script Bash che si comporti come un "port scanner" per capire quali porte TCP sono in ascolto sull'altra VM. E' richiesto di farlo tramite un ciclo che invochi il comando nc (NetCat) e non usando l'apposita feature di tale comando. E' inoltre gradita la customizzazione dell'ip/host target e del range di porte da linea di comando tramite argomenti e relativa sanificazione dell'input.

## Implementazione

Script: [port-scanner.sh](./port-scanner.sh), lanciato dalla VM Rocky (`rock_clone`) verso la Debian minimal (`deb_clone`).

```text
[remoto@rock-clone ~]$ ./port-scanner.sh 192.168.77.4 20 25
22 aperta
```

### La rete fra le due VM

| VM | Rete VirtualBox | Indirizzo | SSH dal Mac |
|---|---|---|---|
| `rock_clone` (scanner) | NAT Network `labnet`, `192.168.77.0/24` | `192.168.77.3` | `ssh -p 2225 remoto@127.0.0.1` |
| `deb_clone` (target) | NAT Network `labnet` | `192.168.77.4` | `ssh -p 2226 remoto@127.0.0.1` |

Con il NAT semplice ogni VM ha la sua rete privata e lo stesso `10.0.2.15`, quindi non si vedono. La NAT Network mette le due VM sulla stessa rete, con DHCP e accesso a internet; gli inoltri SSH sono regole della rete.

### Come si usa

```text
port-scanner.sh HOST [INIZIO FINE]
```

| Cosa | Scelta |
|---|---|
| Intervallo mancante | da 1 a 1024 |
| Porte aperte trovate | codice 0 |
| Nessuna porta aperta | codice 1 |
| Uso sbagliato (argomenti, porte, host) | codice 2 |
| Host non raggiungibile (nessuna porta ha risposto) | codice 3 |
| stdout / stderr | porte aperte su stdout; errori e uso su stderr |

### Come funziona

- **Una porta:** `timeout 3 nc -w 2 HOST PORTA < /dev/null`. Lo stdin da `/dev/null` fa finire `nc` appena l'altra parte chiude; `-w 2` limita l'attesa della connessione; `timeout 3` interrompe un servizio che accetta e resta muto (codice 124, quindi la porta è aperta).
- **Il ciclo:** `for (( porta = inizio; porta <= fine; porta++ ))`, perché le graffe `{$a..$b}` non leggono le variabili. Nessuna opzione di scansione di `nc` (`-z` con un intervallo).
- **Aperta, chiusa, nessuna risposta:** codice 0 o 124 = aperta. Altrimenti si guarda lo stderr di `nc` (`2>&1 > /dev/null` dentro `$( )`): `Connection refused` vuol dire che la macchina c'è. Se nessuna porta ha risposto, lo script lo dice ed esce con 3, invece di «nessuna porta aperta».
- **Sanificazione, prima del ciclo:** 1 o 3 argomenti; host non vuoto, che non comincia con `-` (sarebbe un'opzione per `nc`) e che il sistema sa risolvere (`getent ahosts`, che accetta anche gli indirizzi: `getent hosts` con un indirizzo cerca il nome e fallisce); porte di sole cifre, al massimo 5 (contro l'overflow di `$(( ))`), fra 1 e 65535 in base 10 (`022` è 22, non 18); INIZIO non maggiore di FINE.

`shellcheck` 0.10.0: nessun avviso.

### Prove

Dalla Rocky verso `192.168.77.4`, con il servizio muto acceso sulla Debian (`systemd-socket-activate -l 7000 --accept sleep 1000`).

| Caso | Risultato | Codice |
|---|---|---|
| `20 25` | `22 aperta` | 0 |
| `22 22` | `22 aperta` | 0 |
| `5295 5305` | niente (la 5300 ascoltava solo su `127.0.0.1`) | 1 |
| `6998 7002`, servizio muto | `7000 aperta`, in 3 s | 0 |
| `0 10`, `1 65536`, `1 70000` | fuori intervallo | 2 |
| `abc 30`, `-5 30`, `22x 30`, `"" 30` | non è un numero / vuoto | 2 |
| `25 20` | INIZIO maggiore di FINE | 2 |
| `022 022` | `22 aperta` | 0 |
| `1 18446744073709551617` | fuori intervallo | 2 |
| nessun argomento, `20`, `20 25 30` | uso | 2 |
| host vuoto, `-h`, `nonesiste.invalid` | host non valido / sconosciuto | 2 |
| `192.168.77.99 20 25` (nessuno ha quell'indirizzo) | host non raggiungibile, in 9 s | 3 |
| `20 25 \| wc -l` | `1` | — |

Prova finale, da 1 a 10000: `22 aperta` e `7000 aperta` (il servizio muto), in 196 s, codice 0. Rispetto alla tabella di `ss -tln` del passo 2: la 22 c'è, la 5300 non si vede da fuori, la 7000 è il servizio di prova.

## Resoconto

<!-- Da scrivere: cosa ho fatto, problemi incontrati e come li ho risolti, cosa ho imparato. -->
