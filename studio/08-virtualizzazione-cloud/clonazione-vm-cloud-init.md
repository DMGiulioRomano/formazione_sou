---
tags:
  - virtualizzazione
  - nota
aliases:
  - Clonazione VM e cloud-init
---
# Clonazione VM e cloud-init

## 11.1 Cosa cambiare dopo clonazione

**MAC Address**
- Virtuale, legato al sistema di virtualizzazione
- `VBoxManage clonevm` ne genera di nuovi, se non gli si chiede di tenerli (`--options=KeepAllMACs`). Un MAC diverso non basta a distinguere due cloni per un server DHCP: vedi `machine-id`, qui sotto

**UUID dei dischi**
- Non viene cambiato automaticamente
- Cambiare con `tune2fs` per evitare confusione

**Hostname**
```bash
cat /etc/hostname
hostnamectl
```

**Chiavi SSH dell'host**
```bash
ls -l /etc/ssh/ssh_host_*
rm /etc/ssh/ssh_host_*
ssh-keygen -A                 # crea quelle che mancano, una per tipo
```
Sono ciò con cui `sshd` dimostra di essere quella macchina: ogni host deve avere le sue. Se due cloni hanno le stesse, chi entra in uno può impersonare l'altro. Al primo collegamento dopo il cambio il client SSH avvisa: si controlla l'impronta (`ssh-keygen -lf`), poi si toglie la voce vecchia con `ssh-keygen -R <host>`.

**`machine-id`**
```bash
cat /etc/machine-id
ls -l /var/lib/dbus/machine-id
rm /etc/machine-id
systemd-machine-id-setup      # ne scrive uno nuovo; poi si riavvia
```
Identifica il sistema installato: `man machine-id` lo vuole unico per ogni macchina. Conta anche fuori dalla macchina: systemd-networkd ne ricava il DUID, cioè l'identificativo con cui si presenta al server [[dhcp|DHCP]]. Due cloni con lo stesso `machine-id` sono per il server un solo client, e ricevono lo stesso indirizzo: è il caso della lezione [[05-dhcp|Networking 05]].

`/var/lib/dbus/machine-id` è l'identificativo di D-Bus, nato prima di quello di systemd. Su Arch è un collegamento a `/etc/machine-id`, e segue da solo. Su Debian 13 è un file vero con lo stesso valore, e va tolto anche lui: `systemd-machine-id-setup` lo guarda prima di inventarne uno, e ricopierebbe il valore vecchio. Dopo, `dbus-uuidgen --ensure` lo ricrea uguale a `/etc/machine-id`.

**In un'immagine da copiare** si fa il contrario: si toglie tutto prima, una volta sola. `man machine-id` consiglia di lasciare `/etc/machine-id` come file vuoto (`truncate -s 0 /etc/machine-id`): systemd ne crea uno al primo avvio. Le chiavi SSH, se mancano, le crea all'avvio un servizio (`sshdgenkeys` su Arch, `sshd-keygen@` su Rocky, `sshd-keygen` su Debian 13) o cloud-init.

**Software di integrazione**
- Cartelle condivise host/guest
- Accelerazione video
- Copia/incolla clipboard

## 11.2 Clonazione in VirtualBox

**Opzioni:**
1. **Clone completo**: copia fisica, indipendente dall'originale
2. **Clone collegato**: dipende dalla macchina originale

**Esportazione come template:**
```
File → Esporta applicazione virtuale → seleziona VM → formato .ova
```

## 11.3 Cloud-init

Strumento per personalizzare istanze cloud tramite file di configurazione (YAML).

**Cosa può fare:**
- Impostare hostname
- Cambiare chiavi SSH
- Configurare servizi
- Eseguire script custom (runcmd)

**Altri tool simili:**
- Puppet
- Ansible

> [!question] Da approfondire
> - Cloud-init: sintassi YAML ed esempi pratici

---

**Area:** [[mappa-virtualizzazione-cloud|Virtualizzazione e cloud]]  
**Fonte:** [[lezione-4-installazione-pacchetti|Lezione 4 — Installazione e package management]]  
**Vedi anche:** [[vm-vs-container|VM vs container]] · [[cloud-iaas-paas-saas|Cloud: IaaS, PaaS, SaaS]] · [[dispositivi-moduli-kernel|Dispositivi e moduli del kernel]] · [[integrita-fsck|Integrità del filesystem e fsck]]
