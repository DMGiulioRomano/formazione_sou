---
tags:
  - lezione
  - vagrant
  - virtualizzazione
aliases:
  - Lezione — Vagrant
---
# Lezione — Vagrant

Prepara i due esercizi di [Track 1, step 9](../../esercizi/track-1/9/README.md): `devops_everywhere` (passi 1-8) e `ping_pong` (passi 9-14). Riparte dal poco Vagrant usato nello [step 5](../../esercizi/track-1/5/README.md).

## Come si lavora

Vale la «Modalità lezione»: un passo alla volta, prima la domanda, poi la spiegazione, poi i comandi. I riquadri **Spiegazione** e **Comandi** restano chiusi finché non ho risposto. I due esercizi li faccio dopo, da solo, con le regole di «Esercizi dei tutor»: la lezione usa esempi diversi e non contiene la soluzione.

I comandi si lanciano sul Mac, salvo dove c'è scritto **nella VM**. Quelli che cambiano qualcosa vanno nella sessione registrata, aperta sul Mac con `lab/sessione.sh avvia` prima di `vagrant ssh`. Si lavora fuori dal repo:

```bash
mkdir -p ~/prove-vagrant/uno ~/prove-vagrant/due
```

Ambiente: Vagrant 2.4.9, VirtualBox 7.2.20, box `bento/rockylinux-9` 202510.26.0, già scaricata. Gli esiti segnati «verificato» sono stati provati su questo Mac il 2026-12-28.

## Da dove parto

| So già | Mi serve qui per |
|---|---|
| `vagrant up`, `ssh`, `halt`, `destroy`, `reload` visti una volta | partire dal file e non dai comandi |
| `set -euo pipefail`, codici di uscita, `$1` | scrivere il provisioning in Bash |
| `systemctl start` contro `enable` | far ripartire un servizio dopo un riavvio |
| Indirizzo di ascolto, `ss -tln`, firewalld | capire perché dal Mac non si arriva a un servizio |
| Chiavi ssh e `authorized_keys` | far parlare due nodi senza password |
| Immagini e container, `docker run`, `docker ps -a` | gestire il ciclo di vita di un container da uno script |

## La mappa

| # | Passo | Stato |
|---|---|---|
| 1 | `Vagrantfile` e `.vagrant/`: la descrizione e lo stato | ✅ |
| 2 | Leggere e scrivere un Vagrantfile | ✅ |
| 3 | Il provisioner shell: chi esegue, dove, quando | ✅ |
| 4 | Lo stesso script due volte: l'idempotenza | ⏳ |
| 5 | Quando il provisioning fallisce | — |
| 6 | Un servizio che resta: `/vagrant`, systemd, SELinux | — |
| 7 | Raggiungere il servizio dal Mac | — |
| 8 | Portabile davvero: la prova del collega | — |
| → | **Esercizio `devops_everywhere`** | — |
| 9 | Due macchine in un Vagrantfile | — |
| 10 | La rete fra i nodi | — |
| 11 | Un nodo che comanda l'altro | — |
| 12 | Docker da script: il ciclo di vita di un container | — |
| 13 | Qualcosa ogni N secondi: i timer di systemd | — |
| 14 | Progettare prima di scrivere | — |
| → | **Esercizio `ping_pong`** | — |

---

# Parte 1. Una macchina

## 1. `Vagrantfile` e `.vagrant/`: la descrizione e lo stato

**Situazione.** Nello step 5 la cartella `esercizi/track-1/5/vagrant/` conteneva un `Vagrantfile`, versionato, e una cartella `.vagrant/`, esclusa da git. È la domanda rimasta aperta nel ripasso.

**Domande**, una alla volta:

1. Un collega clona il repo: ha il `Vagrantfile` ma non `.vagrant/`. Lancia `vagrant up`: funziona? Che macchina ottiene?
2. Al contrario: resta `.vagrant/` ma il `Vagrantfile` è stato cancellato. Che cosa risponde `vagrant up`?
3. Se cancello `.vagrant/` mentre la VM esiste, che fine fa la VM in VirtualBox?

> [!example]- Comandi
> ```bash
> cd ~/github/DMGiulioRomano/formazione_sou/esercizi/track-1/5/vagrant
> cat Vagrantfile
> find .vagrant -type f
> cat .vagrant/machines/default/virtualbox/id; echo
> VBoxManage list vms          # lo stesso identificativo, visto da VirtualBox
> vagrant box list
> ```

> [!note]- Spiegazione
> - **Vagrant** in inglese è «vagabondo»: l'ambiente si sposta da un computer all'altro. Vagrant non virtualizza niente: comanda un altro programma, il **provider** («chi fornisce» le macchine), qui VirtualBox.
> - **Vagrantfile**: il *file di Vagrant*, come il Makefile per Make. È la **descrizione** della macchina voluta. È testo, si versiona.
> - **Box** («scatola»): un disco con un sistema già installato, più i metadati. Sta in `~/.vagrant.d/boxes`, una volta sola per tutti i progetti. `vagrant up` la importa e ne fa una VM.
> - **`.vagrant/`**: lo **stato** su questo computer. Contiene l'`id` della VM in VirtualBox, la chiave privata per entrarci, il segno che il provisioning è già stato fatto. Altrove non vuol dire niente, e la chiave non va pubblicata.
> - Vagrant cerca il `Vagrantfile` nella cartella corrente e poi risalendo le cartelle superiori. Senza `Vagrantfile` non sa che cosa costruire. Senza `.vagrant/` crea una macchina nuova: quella vecchia resta in VirtualBox, orfana, perché nessuno ne ricorda più l'`id`.

> **D1.** Un collega clona il repo, senza `.vagrant/`, e lancia `vagrant up`: funziona? Trova il mio `appunti.txt`?
> **R.** Funziona, e il file non c'è: ottiene una macchina nuova, fatta allo stesso modo. ✅ Avevo detto che il file sta in `.vagrant/`: no, sta nel disco della VM, un `.vmdk` in `~/VirtualBox VMs/`.

> **D2.** Quanto occupa `.vagrant/`?
> **R.** Kilobyte. ✅ 48 KB, contro 1,9 GB della cartella della VM. Contiene l'`id` della macchina e la chiave privata, non il disco.

> **D3.** Se cancello `.vagrant/` mentre la VM esiste?
> **R.** La VM resta in VirtualBox, e `vagrant up` ne crea un'altra. ✅ La prima diventa orfana: Vagrant ha perso l'`id`.

> **D4.** Resta `.vagrant/` ma manca il `Vagrantfile`: che cosa fa `vagrant up`?
> **R.** Avevo previsto che funzionasse, perché la macchina c'è già. ❌ Si rifiuta (`A Vagrant environment or target machine is required`, codice 1): manca la descrizione, cioè box e porta. `.vagrant/` lo ricrea `vagrant up`, il `Vagrantfile` no.

## 2. Leggere e scrivere un Vagrantfile

Prima di questo passo: [[lezione-ruby-vagrantfile|Ruby per leggere un Vagrantfile]].

**Situazione.** Serve una macchina con un nome e con risorse scelte, non quelle predefinite della box (3 GB di RAM e 2 CPU).

In `~/prove-vagrant/uno/Vagrantfile`:

```ruby
Vagrant.configure("2") do |config|
  config.vm.box = "bento/rockylinux-9"
  config.vm.hostname = "uno"

  config.vm.provider "virtualbox" do |vb|
    vb.memory = 1024
    vb.cpus = 1
  end
end
```

**Domande:**

1. Quali righe descrivono la macchina per qualunque provider, e quali valgono solo per VirtualBox?
2. Con la macchina accesa cambio `vb.memory`. Quale comando applica la modifica: `up`, `reload` o `destroy` seguito da `up`?

> [!example]- Comandi
> ```bash
> cd ~/prove-vagrant/uno
> vagrant validate             # controlla il file senza creare niente
> vagrant up                   # circa un minuto
> vagrant status
> vagrant ssh -c 'hostname; free -m; nproc'
> ```
> Poi porta `vb.memory` a 1536, applica la modifica e ricontrolla con `free -m`.

> [!note]- Spiegazione
> - Il file è **Ruby**, ma ne basta poco: `config.vm.box = "…"` è un'assegnazione; `do |config| … end` è un **blocco**, un pezzo di codice passato a un comando, e `config` fra le barre è il nome dell'oggetto su cui lavora. `"2"` è la versione del formato, non di Vagrant.
> - Il rientro è solo per chi legge: a chiudere è `end`, non l'indentazione come in YAML.
> - `vagrant reload` è `halt` più `up` sulla stessa VM: rilegge il file e applica memoria, reti e cartelle condivise. `vagrant up` su una macchina già accesa non lo fa. `destroy` serve solo per ripartire dalla box.
>
> | Comando | La VM | Il suo disco |
> |---|---|---|
> | `halt` | spenta | resta |
> | `suspend` | congelata, RAM salvata su disco | resta |
> | `reload` | riavviata con il file riletto | resta |
> | `destroy` | cancellata | cancellato |

> **D1.** Quali righe valgono anche per un altro provider?
> **R.** `box` e `hostname`. ✅ Il blocco `provider "virtualbox"` vale solo per VirtualBox. La box deve esistere anche per l'altro provider.

> **D2.** Dopo `vagrant validate` esiste una VM nuova?
> **R.** No. ✅ Avevo detto che controlla solo la sintassi: esegue anche il file e controlla le opzioni, quindi trova più errori di `ruby -c`. Crea però la cartella `.vagrant/`, ancora senza `id`.

> **D3.** Quale file compare in `.vagrant/` con `vagrant up`, e che cosa decide il nome della macchina?
> **R.** `id`, e `config.vm.hostname = "uno"`. ✅ Compare anche `private_key`: Vagrant sostituisce la chiave pubblica nota della box con una coppia nuova.

> **D4.** `Fixed port collision for 22 => 2222. Now on port 2200`: chi usa già la 2222 sul Mac?
> **R.** `lab-rocky`. ✅ Il suo inoltro è `127.0.0.1:2222` → 22, e su un indirizzo una porta può ascoltarla un solo processo. Vagrant usa la 2222 per abitudine; se è occupata ne prende una libera fra 2200 e 2250.

> **D5.** `uno` esiste ed è spenta: `vagrant up` importa di nuovo la box o riaccende la stessa macchina?
> **R.** Riaccende la stessa, perché in `.vagrant/` trova l'`id` di una VM che c'è già. ✅ Conta l'`id`, non la cartella: dopo `vagrant validate` la cartella c'era, ma senza `id`.

> **D6.** Che cosa stampa `vagrant ssh -c 'hostname; free -m; nproc'`?
> **R.** `uno`, circa 1024, 1. ✅ Il totale è 957. Con `lab-rocky` spenta, la porta è tornata la 2222.

> **D7.** Perché 957 e non 1024?
> **R.** Avevo pensato a unità diverse, decimali e binarie: no, 1024 MB sarebbero 977 MiB. Con un indizio: il kernel sta anche lui in RAM. ◐ La VM riceve 1048120 kB, cioè 1024 MiB (`dmesg`), ma `free` mostra `MemTotal`, che esclude il codice e le strutture del kernel: 980232 kB. Lessico: il kernel viene *caricato* in RAM, non *montato*.

> **D8.** Con `uno` accesa porto `vb.memory` a 1536: la RAM cambia subito? Con che cosa applico la modifica?
> **R.** Non lo sapevo, avevo proposto `VBoxManage modifyvm`. ◐ È il comando che lancia Vagrant, ma a VM spenta, nella fase *pre-boot*: arrivato al riavvio con l'output di `vagrant up`, e a `vagrant reload` con `vagrant --help`.

> **D9.** Basterebbe `sudo reboot` dentro la VM?
> **R.** No: deve essere Vagrant a riavviare, perché è lui che legge il `Vagrantfile`. ✅

> **D10.** Dopo il `reload`, quanto dà `free -m`, e un file nella home c'è ancora?
> **R.** Il file c'è: `reload` non tocca il disco, e lo spegnimento regolare scrive la page cache. ✅ Per la RAM avevo detto 1024, poi 1469 (1536 − 67). ◐ Il valore è 1459: la parte riservata al kernel cresce con la RAM, 67 MiB prima e 77 adesso.

> **Domanda mia.** Quali comandi lancia `vagrant up`, e in che cosa differisce dal mio Makefile?
> **R.** `VBoxManage`, come i miei script, ma ripete `modifyvm` a ogni avvio. Tabella in [[vagrant-e-makefile|Vagrant e il mio Makefile]].

> **Domanda mia.** Che cosa è già fatto e resta uguale, e che cosa posso configurare?
> **R.** Dalla box arrivano il disco con il sistema e i valori predefiniti dell'hardware, scritti in `box.ovf` (3072 MB, 2 CPU). Il `Vagrantfile` cambia ciò che nomina: RAM, CPU, rete, porte, nome host e cartelle a ogni avvio; la box e il provisioning contano alla creazione. I file che creo nella VM restano fino a `destroy`.

### Dove stanno le cose sul Mac

```mermaid
flowchart TD
    subgraph BOX["LA BOX, una per tutti i progetti<br/>~/.vagrant.d/boxes/…/virtualbox/"]
        B1["disk001.vmdk · 732,4 MB<br/>sistema già installato, compresso"]
        B2["box.ovf · 11,9 KB<br/>hardware predefinito: 3072 MB, 2 CPU"]
        B3["Vagrantfile della box · 258 byte<br/>MAC predefinito"]
    end
    subgraph PRG["IL PROGETTO<br/>~/prove-vagrant/uno/"]
        P1["Vagrantfile · 187 byte<br/>box, nome host, RAM, CPU"]
        P2[".vagrant/…/id · 36 byte<br/>quale VM è la mia"]
        P3[".vagrant/…/private_key · 400 byte<br/>chiave per vagrant ssh"]
    end
    subgraph VM["LA VM<br/>~/VirtualBox VMs/uno_default_…/"]
        V1["disk001.vmdk · 1,8 GB, 64 GiB visti dalla VM<br/>copia della box più ciò che scrivo io (prova.txt)"]
        V2["uno_default_….vbox · 7,9 KB<br/>hardware di questa VM: 1536 MB, 1 CPU"]
    end
    B1 -->|"import, solo alla creazione"| V1
    B2 -->|"import, solo alla creazione"| V2
    P1 -->|"modifyvm, a ogni up da spenta e reload"| V2
    P2 -.->|"stesso identificativo"| V2
```

`vagrant destroy` cancella il riquadro della VM, disco compreso. La box e il `Vagrantfile` restano. Dimensioni del 2026-12-30.

Che cosa c'è dentro i file (si aprono con un clic; i due lunghi scorrono nel loro riquadro):

> [!example]- `Vagrantfile` del progetto · 187 byte
> ```ruby
> Vagrant.configure("2") do |config|
>   config.vm.box="bento/rockylinux-9"
>   config.vm.hostname="uno"
> 
>   config.vm.provider "virtualbox" do |vb|
>     vb.memory=1536 
>     vb.cpus=1
>   end
> end
> ```

> [!example]- `.vagrant/machines/default/virtualbox/id` · 36 byte
> ```text
> 558f5c8a-7aa5-4620-bf3d-35060996fb0c
> ```

> [!example]- `Vagrantfile` della box · 258 byte
> ```ruby
> # The contents below were provided by the Packer Vagrant post-processor
> 
> Vagrant.configure("2") do |config|
>   config.vm.base_mac = "0800276F16B4"
> end
> 
> 
> # The contents below (if any) are custom contents provided by the
> # Packer template during image build.
> ```

> [!example]- `uno_default_1798564166403_2735.vbox`, la VM di adesso · 7,9 KB
> <div style="max-height: 320px; overflow: auto;"><pre>&lt;?xml version="1.0"?&gt;
> &lt;!--
> ** DO NOT EDIT THIS FILE.
> ** If you make changes to this file while any VirtualBox related application
> ** is running, your changes will be overwritten later, without taking effect.
> ** Use VBoxManage or the VirtualBox Manager GUI to make changes.
> **
> ** Written by VirtualBox 7.2.20 (r175154)
> --&gt;
> &lt;VirtualBox xmlns="http://www.virtualbox.org/" version="1.19-macosx"&gt;
>   &lt;Machine uuid="{558f5c8a-7aa5-4620-bf3d-35060996fb0c}" name="uno_default_1798564166403_2735" OSType="Oracle_64" snapshotFolder="Snapshots" lastStateChange="2026-12-30T15:38:16Z"&gt;
>     &lt;MediaRegistry&gt;
>       &lt;HardDisks&gt;
>         &lt;HardDisk uuid="{c65ea238-7590-445e-aed4-88825d1773c5}" location="rockylinux-9.6-amd64-disk001.vmdk" format="VMDK" type="Normal"/&gt;
>       &lt;/HardDisks&gt;
>     &lt;/MediaRegistry&gt;
>     &lt;ExtraData&gt;
>       &lt;ExtraDataItem name="VBoxInternal2/SharedFoldersEnableSymlinksCreate/vagrant" value="1"/&gt;
>     &lt;/ExtraData&gt;
>     &lt;Hardware&gt;
>       &lt;Memory RAMSize="1536"/&gt;
>       &lt;Boot&gt;
>         &lt;Order position="1" device="HardDisk"/&gt;
>         &lt;Order position="2" device="DVD"/&gt;
>         &lt;Order position="3" device="None"/&gt;
>         &lt;Order position="4" device="None"/&gt;
>       &lt;/Boot&gt;
>       &lt;Display controller="VMSVGA" VRAMSize="33"/&gt;
>       &lt;Firmware/&gt;
>       &lt;BIOS&gt;
>         &lt;IOAPIC enabled="true"/&gt;
>         &lt;SmbiosUuidLittleEndian enabled="true"/&gt;
>         &lt;AutoSerialNumGen enabled="true"/&gt;
>       &lt;/BIOS&gt;
>       &lt;Network&gt;
>         &lt;Adapter slot="0" enabled="true" MACAddress="0800276F16B4" type="82540EM"&gt;
>           &lt;NAT localhost-reachable="true"&gt;
>             &lt;DNS use-proxy="true"/&gt;
>             &lt;Forwarding name="ssh" proto="1" hostip="127.0.0.1" hostport="2222" guestport="22"/&gt;
>           &lt;/NAT&gt;
>         &lt;/Adapter&gt;
>         &lt;!-- schede 8-35, spente: tolte --&gt;
>       &lt;/Network&gt;
>       &lt;AudioAdapter driver="Null"/&gt;
>       &lt;SharedFolders&gt;
>         &lt;SharedFolder name="vagrant" hostPath="~/prove-vagrant/uno" writable="true" autoMount="false"/&gt;
>       &lt;/SharedFolders&gt;
>       &lt;Clipboard/&gt;
>       &lt;GuestProperties&gt;
>         &lt;GuestProperty name="/VirtualBox/HostInfo/GUI/LanguageID" value="en_US" timestamp="1761334711864178000" flags="RDONLYGUEST"/&gt;
>       &lt;/GuestProperties&gt;
>       &lt;StorageControllers&gt;
>         &lt;StorageController name="IDE Controller" type="PIIX4" PortCount="2" useHostIOCache="true" Bootable="true"/&gt;
>         &lt;StorageController name="SATA Controller" type="AHCI" PortCount="14" useHostIOCache="false" Bootable="true" IDE0MasterEmulationPort="0" IDE0SlaveEmulationPort="1" IDE1MasterEmulationPort="2" IDE1SlaveEmulationPort="3"&gt;
>           &lt;AttachedDevice type="HardDisk" hotpluggable="false" port="0" device="0"&gt;
>             &lt;Image uuid="{c65ea238-7590-445e-aed4-88825d1773c5}"/&gt;
>           &lt;/AttachedDevice&gt;
>         &lt;/StorageController&gt;
>       &lt;/StorageControllers&gt;
>       &lt;RTC localOrUTC="UTC"/&gt;
>       &lt;Chipset type="ICH9"/&gt;
>       &lt;CPU&gt;
>         &lt;HardwareVirtExLargePages enabled="true"/&gt;
>         &lt;PAE enabled="true"/&gt;
>         &lt;LongMode enabled="true"/&gt;
>         &lt;X2APIC enabled="true"/&gt;
>       &lt;/CPU&gt;
>     &lt;/Hardware&gt;
>   &lt;/Machine&gt;
> &lt;/VirtualBox&gt;</pre></div>

> [!example]- `box.ovf`, l'hardware di partenza · 11,9 KB
> <div style="max-height: 320px; overflow: auto;"><pre>&lt;?xml version="1.0"?&gt;
> &lt;Envelope ovf:version="1.0" xml:lang="en-US" xmlns="http://schemas.dmtf.org/ovf/envelope/1" xmlns:ovf="http://schemas.dmtf.org/ovf/envelope/1" xmlns:rasd="http://schemas.dmtf.org/wbem/wscim/1/cim-schema/2/CIM_ResourceAllocationSettingData" xmlns:vssd="http://schemas.dmtf.org/wbem/wscim/1/cim-schema/2/CIM_VirtualSystemSettingData" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:vbox="http://www.virtualbox.org/ovf/machine"&gt;
>   &lt;References&gt;
>     &lt;File ovf:id="file1" ovf:href="rockylinux-9.6-amd64-disk001.vmdk"/&gt;
>   &lt;/References&gt;
>   &lt;DiskSection&gt;
>     &lt;Info&gt;List of the virtual disks used in the package&lt;/Info&gt;
>     &lt;Disk ovf:capacity="68719476736" ovf:diskId="vmdisk1" ovf:fileRef="file1" ovf:format="http://www.vmware.com/interfaces/specifications/vmdk.html#streamOptimized" vbox:uuid="408d22cb-8e63-47c7-83d3-2b64caadd851"/&gt;
>   &lt;/DiskSection&gt;
>   &lt;NetworkSection&gt;
>     &lt;Info&gt;Logical networks used in the package&lt;/Info&gt;
>     &lt;Network ovf:name="NAT"&gt;
>       &lt;Description&gt;Logical network used by this appliance.&lt;/Description&gt;
>     &lt;/Network&gt;
>   &lt;/NetworkSection&gt;
>   &lt;VirtualSystem ovf:id="rockylinux-9.6-amd64"&gt;
>     &lt;Info&gt;A virtual machine&lt;/Info&gt;
>     &lt;OperatingSystemSection ovf:id="109"&gt;
>       &lt;Info&gt;The kind of installed guest operating system&lt;/Info&gt;
>       &lt;Description&gt;Oracle_64&lt;/Description&gt;
>       &lt;vbox:OSType ovf:required="false"&gt;Oracle_64&lt;/vbox:OSType&gt;
>     &lt;/OperatingSystemSection&gt;
>     &lt;VirtualHardwareSection&gt;
>       &lt;Info&gt;Virtual hardware requirements for a virtual machine&lt;/Info&gt;
>       &lt;System&gt;
>         &lt;vssd:ElementName&gt;Virtual Hardware Family&lt;/vssd:ElementName&gt;
>         &lt;vssd:InstanceID&gt;0&lt;/vssd:InstanceID&gt;
>         &lt;vssd:VirtualSystemIdentifier&gt;rockylinux-9.6-amd64&lt;/vssd:VirtualSystemIdentifier&gt;
>         &lt;vssd:VirtualSystemType&gt;virtualbox-2.2&lt;/vssd:VirtualSystemType&gt;
>       &lt;/System&gt;
>       &lt;Item&gt;
>         &lt;rasd:Caption&gt;2 virtual CPUs&lt;/rasd:Caption&gt;
>         &lt;rasd:Description&gt;Number of virtual CPUs&lt;/rasd:Description&gt;
>         &lt;rasd:ElementName&gt;2 virtual CPUs&lt;/rasd:ElementName&gt;
>         &lt;rasd:InstanceID&gt;1&lt;/rasd:InstanceID&gt;
>         &lt;rasd:ResourceType&gt;3&lt;/rasd:ResourceType&gt;
>         &lt;rasd:VirtualQuantity&gt;2&lt;/rasd:VirtualQuantity&gt;
>       &lt;/Item&gt;
>       &lt;Item&gt;
>         &lt;rasd:AllocationUnits&gt;MegaBytes&lt;/rasd:AllocationUnits&gt;
>         &lt;rasd:Caption&gt;3072 MB of memory&lt;/rasd:Caption&gt;
>         &lt;rasd:Description&gt;Memory Size&lt;/rasd:Description&gt;
>         &lt;rasd:ElementName&gt;3072 MB of memory&lt;/rasd:ElementName&gt;
>         &lt;rasd:InstanceID&gt;2&lt;/rasd:InstanceID&gt;
>         &lt;rasd:ResourceType&gt;4&lt;/rasd:ResourceType&gt;
>         &lt;rasd:VirtualQuantity&gt;3072&lt;/rasd:VirtualQuantity&gt;
>       &lt;/Item&gt;
>       &lt;Item&gt;
>         &lt;rasd:Address&gt;0&lt;/rasd:Address&gt;
>         &lt;rasd:Caption&gt;ideController0&lt;/rasd:Caption&gt;
>         &lt;rasd:Description&gt;IDE Controller&lt;/rasd:Description&gt;
>         &lt;rasd:ElementName&gt;ideController0&lt;/rasd:ElementName&gt;
>         &lt;rasd:InstanceID&gt;3&lt;/rasd:InstanceID&gt;
>         &lt;rasd:ResourceSubType&gt;PIIX4&lt;/rasd:ResourceSubType&gt;
>         &lt;rasd:ResourceType&gt;5&lt;/rasd:ResourceType&gt;
>       &lt;/Item&gt;
>       &lt;Item&gt;
>         &lt;rasd:Address&gt;1&lt;/rasd:Address&gt;
>         &lt;rasd:Caption&gt;ideController1&lt;/rasd:Caption&gt;
>         &lt;rasd:Description&gt;IDE Controller&lt;/rasd:Description&gt;
>         &lt;rasd:ElementName&gt;ideController1&lt;/rasd:ElementName&gt;
>         &lt;rasd:InstanceID&gt;4&lt;/rasd:InstanceID&gt;
>         &lt;rasd:ResourceSubType&gt;PIIX4&lt;/rasd:ResourceSubType&gt;
>         &lt;rasd:ResourceType&gt;5&lt;/rasd:ResourceType&gt;
>       &lt;/Item&gt;
>       &lt;Item&gt;
>         &lt;rasd:Address&gt;0&lt;/rasd:Address&gt;
>         &lt;rasd:Caption&gt;sataController0&lt;/rasd:Caption&gt;
>         &lt;rasd:Description&gt;SATA Controller&lt;/rasd:Description&gt;
>         &lt;rasd:ElementName&gt;sataController0&lt;/rasd:ElementName&gt;
>         &lt;rasd:InstanceID&gt;5&lt;/rasd:InstanceID&gt;
>         &lt;rasd:ResourceSubType&gt;AHCI&lt;/rasd:ResourceSubType&gt;
>         &lt;rasd:ResourceType&gt;20&lt;/rasd:ResourceType&gt;
>       &lt;/Item&gt;
>       &lt;Item&gt;
>         &lt;rasd:AddressOnParent&gt;0&lt;/rasd:AddressOnParent&gt;
>         &lt;rasd:Caption&gt;disk1&lt;/rasd:Caption&gt;
>         &lt;rasd:Description&gt;Disk Image&lt;/rasd:Description&gt;
>         &lt;rasd:ElementName&gt;disk1&lt;/rasd:ElementName&gt;
>         &lt;rasd:HostResource&gt;ovf:/disk/vmdisk1&lt;/rasd:HostResource&gt;
>         &lt;rasd:InstanceID&gt;6&lt;/rasd:InstanceID&gt;
>         &lt;rasd:Parent&gt;5&lt;/rasd:Parent&gt;
>         &lt;rasd:ResourceType&gt;17&lt;/rasd:ResourceType&gt;
>       &lt;/Item&gt;
>       &lt;Item&gt;
>         &lt;rasd:AutomaticAllocation&gt;true&lt;/rasd:AutomaticAllocation&gt;
>         &lt;rasd:Caption&gt;Ethernet adapter on 'NAT'&lt;/rasd:Caption&gt;
>         &lt;rasd:Connection&gt;NAT&lt;/rasd:Connection&gt;
>         &lt;rasd:ElementName&gt;Ethernet adapter on 'NAT'&lt;/rasd:ElementName&gt;
>         &lt;rasd:InstanceID&gt;7&lt;/rasd:InstanceID&gt;
>         &lt;rasd:ResourceSubType&gt;E1000&lt;/rasd:ResourceSubType&gt;
>         &lt;rasd:ResourceType&gt;10&lt;/rasd:ResourceType&gt;
>       &lt;/Item&gt;
>     &lt;/VirtualHardwareSection&gt;
>     &lt;vbox:Machine ovf:required="false" version="1.19-macosx" uuid="{16d8f4ac-d331-44cf-a72c-e0124996ed0a}" name="rockylinux-9.6-amd64" OSType="Oracle_64" snapshotFolder="Snapshots" lastStateChange="2025-10-24T19:51:27Z"&gt;
>       &lt;ovf:Info&gt;Complete VirtualBox machine configuration in VirtualBox format&lt;/ovf:Info&gt;
>       &lt;Hardware&gt;
>         &lt;Memory RAMSize="3072"/&gt;
>         &lt;Boot&gt;
>           &lt;Order position="1" device="HardDisk"/&gt;
>           &lt;Order position="2" device="DVD"/&gt;
>           &lt;Order position="3" device="None"/&gt;
>           &lt;Order position="4" device="None"/&gt;
>         &lt;/Boot&gt;
>         &lt;Display controller="VMSVGA" VRAMSize="33"/&gt;
>         &lt;Firmware/&gt;
>         &lt;BIOS&gt;
>           &lt;IOAPIC enabled="true"/&gt;
>           &lt;SmbiosUuidLittleEndian enabled="true"/&gt;
>           &lt;AutoSerialNumGen enabled="true"/&gt;
>         &lt;/BIOS&gt;
>         &lt;Network&gt;
>           &lt;Adapter slot="0" enabled="true" MACAddress="0800276F16B4" type="82540EM"&gt;
>             &lt;NAT localhost-reachable="true"/&gt;
>           &lt;/Adapter&gt;
>           &lt;!-- schede 8-35, spente: tolte --&gt;
>         &lt;/Network&gt;
>         &lt;AudioAdapter driver="Null"/&gt;
>         &lt;Clipboard/&gt;
>         &lt;GuestProperties&gt;
>           &lt;GuestProperty name="/VirtualBox/HostInfo/GUI/LanguageID" value="en_US" timestamp="1761334711864178000" flags="RDONLYGUEST"/&gt;
>         &lt;/GuestProperties&gt;
>         &lt;StorageControllers&gt;
>           &lt;StorageController name="IDE Controller" type="PIIX4" PortCount="2" useHostIOCache="true" Bootable="true"/&gt;
>           &lt;StorageController name="SATA Controller" type="AHCI" PortCount="14" useHostIOCache="false" Bootable="true" IDE0MasterEmulationPort="0" IDE0SlaveEmulationPort="1" IDE1MasterEmulationPort="2" IDE1SlaveEmulationPort="3"&gt;
>             &lt;AttachedDevice type="HardDisk" hotpluggable="false" port="0" device="0"&gt;
>               &lt;Image uuid="{408d22cb-8e63-47c7-83d3-2b64caadd851}"/&gt;
>             &lt;/AttachedDevice&gt;
>           &lt;/StorageController&gt;
>         &lt;/StorageControllers&gt;
>         &lt;RTC localOrUTC="UTC"/&gt;
>         &lt;Chipset type="ICH9"/&gt;
>         &lt;CPU count="2"&gt;
>           &lt;HardwareVirtExLargePages enabled="true"/&gt;
>           &lt;PAE enabled="true"/&gt;
>           &lt;LongMode enabled="true"/&gt;
>           &lt;X2APIC enabled="true"/&gt;
>         &lt;/CPU&gt;
>       &lt;/Hardware&gt;
>     &lt;/vbox:Machine&gt;
>   &lt;/VirtualSystem&gt;
> &lt;/Envelope&gt;</pre></div>

Nei due file XML ho tolto le schede di rete spente e il desktop remoto. Di `private_key` non c'è il contenuto: è una chiave privata. I `.vmdk` sono binari.

### Che cosa decide `vagrant up`

Fonti: il codice del provider VirtualBox di Vagrant 2.4.9 (`action.rb`) e le date di modifica dei file di `uno`, lette il 2026-12-30. I rombi sono le domande che Vagrant si fa. In ogni nodo, sotto la riga, i file che **legge**, **crea** o **modifica**; il bordo è blu se legge soltanto, verde se crea, arancione se modifica.

I riquadri grandi sono le fasi, con chi le svolge: il **provider** (VirtualBox) crea la macchina e la accende, Vagrant ci entra via ssh, il **provisioner** la configura.

```mermaid
flowchart TD
    A(["vagrant up"]) --> F{"C'è un Vagrantfile qui<br/>o in una cartella superiore?<br/>———<br/>legge: Vagrantfile"}
    F -->|no| ERR["Errore, codice 1"]
    F -->|sì| I{"C'è un id, e la VM<br/>esiste in VirtualBox?<br/>———<br/>legge: .vagrant/…/id<br/>chiede a VirtualBox: showvminfo"}

    I -->|"no: prima volta"| BX
    I -->|sì| ST{"In che stato è la VM?<br/>———<br/>chiede a VirtualBox: showvminfo"}
    ST -->|spenta| CONF
    ST -->|sospesa| RES["La risveglia dov'era,<br/>senza applicare RAM e CPU"]
    ST -->|accesa| NO["Resta com'è<br/>———<br/>.vbox non cambia: RAM, CPU e rete<br/>del Vagrantfile non applicate"]

    subgraph F1["1. CREAZIONE · provider"]
        BX{"La box è già sul Mac?<br/>———<br/>legge: ~/.vagrant.d/boxes/"}
        BX -->|no| DL["Scarica la box<br/>———<br/>crea: box.ovf, disk001.vmdk,<br/>metadata.json, Vagrantfile della box"]
        DL --> IMP
        BX -->|sì| IMP["Importa la box<br/>———<br/>legge: box.ovf, disk001.vmdk della box<br/>crea: .vbox e disk001.vmdk della VM<br/>crea: .vagrant/…/id"]
    end
    IMP --> CONF

    subgraph F2["2. HARDWARE E AVVIO · provider"]
        CONF["Applica il Vagrantfile:<br/>porte, rete, cartelle, RAM, CPU<br/>———<br/>legge: Vagrantfile<br/>modifica: .vbox"] --> BOOT["Accende la VM e aspetta ssh<br/>———<br/>legge: .vbox, private_key<br/>modifica: disk001.vmdk della VM"]
    end
    BOOT --> KEY

    subgraph F3["3. PRIMO ACCESSO E PREPARAZIONE · Vagrant, via ssh"]
        KEY{"È la prima volta?"}
        KEY -->|sì| NEW["Sostituisce la chiave ssh<br/>———<br/>crea: .vagrant/…/private_key<br/>modifica nella VM: ~/.ssh/authorized_keys"] --> HOST
        KEY -->|no| HOST["Nome host e montaggio di /vagrant<br/>———<br/>modifica nella VM: /etc/hostname e /etc/hosts,<br/>solo se il nome è cambiato; /etc/fstab<br/>modifica: .vagrant/…/synced_folders"]
    end
    HOST --> PR
    RES --> PR
    NO --> PR

    subgraph F4["4. PROVISIONING · provisioner"]
        PR{"Provisioning già fatto<br/>per questo id?<br/>———<br/>legge: .vagrant/…/action_provision"}
        PR -->|no| RUN["Per ogni riga config.vm.provision, in ordine:<br/>copia lo script nella VM e lo esegue come root<br/>———<br/>legge: Vagrantfile, provision.sh<br/>crea: .vagrant/…/action_provision<br/>modifica: disk001.vmdk della VM"]
        PR -->|sì| SKIP["Salta gli script:<br/>Machine already provisioned<br/>(tranne quelli con run: always)"]
    end
    RUN --> OK(["Macchina pronta"])
    SKIP --> OK

    classDef legge stroke:#3b82f6,stroke-width:2px
    classDef crea stroke:#22c55e,stroke-width:2px
    classDef modifica stroke:#f59e0b,stroke-width:2px
    class F,I,BX,ST,PR legge
    class DL,IMP,NEW,RUN crea
    class CONF,BOOT,HOST modifica
```

`vagrant reload` spegne la VM e riparte dal riquadro 2. `vagrant provision` va dritto al riquadro 4 ed esegue gli script senza guardare il segno.

I file «nella VM» stanno sul disco virtuale: per il Mac cambia solo `disk001.vmdk`.

### Ho cambiato qualcosa: quale comando?

```mermaid
flowchart TD
    C(["Ho modificato il progetto"]) --> Q{"Che cosa ho cambiato?"}
    Q -->|"RAM, CPU, rete, porte,<br/>nome host, cartelle"| S{"La VM è accesa?"}
    S -->|sì| R["vagrant reload<br/>———<br/>legge: Vagrantfile<br/>modifica: .vbox"]
    S -->|no| U["vagrant up<br/>———<br/>legge: Vagrantfile<br/>modifica: .vbox"]
    Q -->|"il provisioning"| P["vagrant provision, a VM accesa<br/>———<br/>legge: Vagrantfile<br/>modifica: disk001.vmdk della VM"]
    Q -->|"la box"| D["vagrant destroy, poi vagrant up<br/>———<br/>cancella: .vbox, disk001.vmdk della VM, id<br/>poi li crea di nuovo"]
```

> **D11.** Installo `nginx` a mano in `uno`: il collega che usa il mio `Vagrantfile` lo avrà?
> **R.** No, è fra le cose create da me nella VM. ✅ Sta solo sul mio disco virtuale: manca al collega, e manca anche a me dopo `destroy`.

## 3. Il provisioner shell: chi esegue, dove, quando

**Situazione.** La macchina nasce uguale alla box. Deve configurarsi da sola, senza che nessuno entri con `vagrant ssh`.

In `~/prove-vagrant/uno/provision.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail

echo "utente: $(whoami), cartella: $PWD"
echo "Macchina di prova" >> /etc/motd
```

Nel `Vagrantfile`, prima dell'ultimo `end`:

```ruby
  config.vm.provision "shell", path: "provision.sh"
```

**Domande** (previsioni):

1. Dove gira `provision.sh`: sul Mac o nella VM? E con quale utente?
2. La macchina è già accesa e creata. Un semplice `vagrant up` esegue lo script?
3. Un comando che chiede «Continuare? [s/N]» funziona in questo script?

> [!example]- Comandi
> ```bash
> vagrant up
> vagrant provision
> vagrant ssh -c 'cat /etc/motd'
> ```

> [!note]- Spiegazione
> - ***Provision*** vuol dire «rifornire, approvvigionare»: dare alla macchina ciò che le serve. Il **provider** crea la macchina, il **provisioner** la configura.
> - Il file sta sul Mac: Vagrant lo copia nella VM via ssh e lì lo esegue. L'utente è **root**, perché l'opzione `privileged` vale `true` (Vagrant entra come `vagrant` e usa `sudo`). Verificato: `utente: root, cartella: /home/vagrant`.
> - Non c'è un terminale (`tty` risponde `not a tty`), quindi nessuno può rispondere alle domande: servono le opzioni che le evitano, come `dnf -y`.
> - **Quando parte:** al primo `vagrant up`, con `vagrant provision`, con `vagrant reload --provision`. Agli `up` successivi no.
> - Invece di `path:` si può scrivere lo script nel Vagrantfile con `inline:`. Con un file separato si possono usare `bash -n` e `shellcheck`.
> - Un parametro si passa con `args: ["valore"]` e si legge con `$1`.

> **D1.** Dove gira `provision.sh`, e con quale utente?
> **R.** Nella VM, come `root`. ✅ Non perché non ho scelto un utente: Vagrant entra come `vagrant` e usa `sudo`, perché `privileged` vale `true`.

> **Domanda mia.** Che cosa vuol dire *provisioning*, e in che punto di `vagrant up` si trova?
> **R.** È la preparazione automatica della macchina appena creata. È l'ultima fase, quando ssh risponde, e può avere più provisioner, eseguiti nell'ordine del `Vagrantfile`. È il riquadro 4 del diagramma in «Che cosa decide `vagrant up`».

> **D2.** Con `uno` già creata, `vagrant up` esegue il nuovo `provision.sh`?
> **R.** No, si chiede se il provisioning è già avvenuto. ◐ Prima avevo pensato che dipendesse dalla macchina accesa o spenta. Vagrant non confronta gli script: guarda solo il segno in `.vagrant/` (`action_provision`), scritto alla creazione anche se allora non c'era nessuno script. Non è idempotenza: è un passo saltato.

> **D3.** Che cosa stampa `echo "utente: $(whoami), cartella: $PWD"` con `vagrant provision`?
> **R.** `utente: root, cartella: /home/vagrant`. ◐ Avevo previsto `/` o `/vagrant`, poi che l'utente non fosse root. Vagrant entra come `vagrant`, quindi nella sua home; `sudo` cambia l'utente ma non la cartella, che si eredita. `/vagrant` è la cartella del progetto sul Mac, montata nella VM.

> **D4.** Che cosa succede con `dnf install nginx` nello script, visto che `dnf` chiede `Is this ok [y/N]`?
> **R.** Nessuno può rispondere: serve il sì automatico, `dnf install -y nginx` (`--assumeyes`, trovato nell'help). ✅ La shell è già non interattiva, non va resa tale. Senza `-y` l'operazione viene annullata, non «negata»: lo script gira come root.

## 4. Lo stesso script due volte: l'idempotenza

**Situazione.** Lo script è cambiato e va rieseguito su una macchina già configurata.

**Domande:**

1. Dopo un secondo `vagrant provision`, che cosa c'è in `/etc/motd`?
2. Di questi comandi, quali si possono ripetere senza danni: `dnf -y install httpd`, `useradd marta`, `mkdir /srv/dati`, `systemctl enable --now httpd`, `echo x >> file`, `echo x > file`?
3. Come riscrivi la riga di `/etc/motd` perché il risultato sia lo stesso dopo una o dieci esecuzioni?

> [!example]- Comandi
> ```bash
> vagrant provision
> vagrant ssh -c 'grep -c "Macchina di prova" /etc/motd'
> ```
> Correggi lo script e verifica: `vagrant provision` due volte, poi lo stesso conteggio. Le righe già doppie vanno tolte, oppure si riparte con `vagrant destroy -f && vagrant up`.

> [!note]- Spiegazione
> - **Idempotente**, dal latino *idem* («lo stesso») e *potens*: applicare l'operazione più volte lascia lo stesso risultato di una volta sola.
> - Uno script idempotente descrive uno **stato** («l'utente esiste») e non un'azione («crea l'utente»). I modi più comuni: un comando già idempotente (`dnf -y install`, `systemctl enable --now`, `mkdir -p`), riscrivere tutto il file con `>`, oppure controllare prima (`id marta || useradd marta`).
> - Strumenti come Ansible, Puppet e Chef nascono per questo: si dichiara lo stato e il controllo lo fanno loro.
> - Con `run: "always"` un provisioner parte a ogni `up` e a ogni `reload`. Più provisioner si distinguono con un nome:
>
> ```ruby
>   config.vm.provision "saluto", type: "shell", run: "always", inline: "date"
> ```
>
> `vagrant provision --provision-with saluto` lancia solo quello. Attenzione: `--provision-with shell` vale come **tipo**, quindi li lancia tutti (verificato).

> **D1.** Dopo un secondo `vagrant provision`, che cosa c'è in `/etc/motd`? Lo script è idempotente?
> **R.** Due righe uguali, per via di `>>`: non è idempotente. ✅

> **D2.** Se cambio `>>` in `>`, che fine fa il resto del file?
> **R.** Lo perdo: il file esisteva già, con il testo della box (Bento). ✅ `>` è idempotente ma cancella ciò che non ho scritto io. Va bene solo per un file interamente mio.

> **D3.** Come riscrivo lo script perché conservi il testo della box e contenga la mia riga una volta sola?
> **R.** Prima controllo se la riga c'è, poi aggiungo. Ancora aperta: la condizione da correggere è `[[ $(grep -cF "$string" "$dest") != 1 ]]`. Gli errori finora:
> - `$(grep -F …; echo $?)` contiene anche la riga trovata, quindi il confronto con `0` non è mai vero;
> - `== 1` scrive quando la riga c'è già e non quando manca, visto con la tabella dei tre casi;
> - `!= 1` va bene con nessuna riga e con una, non con due, il caso di `uno`.

Da riprendere da qui: quante righe avrà `uno` dopo due `vagrant provision` con `!= 1`, quale numero vuol dire «non c'è», poi la verifica.

## 5. Quando il provisioning fallisce

**Situazione.** Un pacchetto ha il nome sbagliato. Il collega guarda le ultime righe di `vagrant up` e pensa che sia tutto a posto.

Aggiungi in fondo al `Vagrantfile`, prima dell'ultimo `end`:

```ruby
  config.vm.provision "senza", type: "shell", inline: <<-'SCRIPT'
    dnf -y -q install pacchetto-finto
    echo "arrivato in fondo"
  SCRIPT
```

**Domande** (previsioni):

1. Si legge «arrivato in fondo»? Che codice di uscita ha `vagrant provision --provision-with senza`?
2. E con `set -e` come prima riga dello script?
3. Su una macchina nuova il provisioning fallisce a metà. Rilancio `vagrant up`: riprova?

> [!example]- Comandi
> ```bash
> vagrant provision --provision-with senza; echo "codice: $?"
> # aggiungi set -e all'inizio dell'inline e ripeti
> vagrant destroy -f
> vagrant up; echo "codice: $?"
> vagrant up; echo "codice: $?"
> ```
> Alla fine togli il provisioner `senza`.

> [!note]- Spiegazione
> - Vagrant guarda solo il **codice di uscita dello script**. Senza `set -e` è quello dell'ultimo comando, `echo`, cioè 0: l'errore di `dnf` compare ma non conta. Con `set -e` lo script si ferma, Vagrant segnala `non-zero exit status` ed esce con 1, senza eseguire i provisioner successivi.
> - Verificato: al secondo `vagrant up` compare `Machine already provisioned` e il codice è **0**, anche se il provisioning non è mai finito. Vagrant ricorda che è stato avviato, non che è riuscito. Dopo un errore si corregge e si lancia `vagrant provision`; la prova finale si fa sempre da `destroy`.
> - `<<-'SCRIPT'` è l'here-doc di Ruby: gli apici, come in Bash, impediscono a Ruby di interpretare il contenuto.

## 6. Un servizio che resta: `/vagrant`, systemd, SELinux

**Situazione.** La macchina deve offrire qualcosa, e continuare a farlo dopo un riavvio. Come esempio, un piccolo server web con il modulo `http.server` di Python, già presente nella box.

Nella cartella del progetto crea `index.html`, con una riga a scelta, e `sito.service`:

```ini
[Unit]
Description=Sito di prova
After=network.target

[Service]
User=nobody
WorkingDirectory=/srv/sito
ExecStart=/usr/bin/python3 -m http.server 8000
Restart=on-failure

[Install]
WantedBy=multi-user.target
```

**Domande:**

1. Lo script gira nella VM, i due file stanno sul Mac. Da dove li può leggere?
2. Che cosa succede se il provisioner lancia direttamente `python3 -m http.server 8000`, senza systemd?
3. Quali comandi portano dai due file a un servizio acceso adesso e a ogni avvio? Scrivili tu in `provision.sh`, in modo idempotente.

> [!example]- Verifica
> ```bash
> vagrant provision
> vagrant ssh -c 'systemctl is-enabled sito; systemctl is-active sito; ss -tln; curl -s localhost:8000'
> vagrant reload
> vagrant ssh -c 'systemctl is-active sito'
> ```

> [!note]- Spiegazione
> - **`/vagrant`** è una *synced folder* («cartella sincronizzata»): la cartella del Vagrantfile, montata nella VM. Una modifica da un lato si vede dall'altro. È il modo più semplice per portare file nel provisioning.
> - Un comando che non termina blocca il provisioning: Vagrant aspetta che lo script finisca. Un processo mandato in background con `&` non avrebbe nessuno che lo riavvia. Per questo il lavoro passa a **systemd**.
> - **Unit** («unità»): l'oggetto che systemd gestisce, descritto da un file in `/etc/systemd/system`. `[Service]` dice che cosa lanciare, `[Install]` a quale target agganciarsi con `enable`. Dopo aver scritto o cambiato un file serve `systemctl daemon-reload`.
> - Se il servizio è già attivo, `enable --now` non lo riavvia: per caricare una configurazione cambiata serve `restart`.

**Trappola da provare, nella VM.** Uno script in `/usr/local/bin`, lanciato da systemd, funziona o no a seconda di come ci è arrivato:

```bash
printf '#!/usr/bin/env bash\necho ciao\n' > /tmp/prova.sh
chmod +x /tmp/prova.sh
sudo cp /tmp/prova.sh /usr/local/bin/copiato.sh
sudo mv /tmp/prova.sh /usr/local/bin/spostato.sh
ls -lZ /usr/local/bin/
sudo systemd-run --wait /usr/local/bin/copiato.sh
sudo systemd-run --wait /usr/local/bin/spostato.sh
```

4. I permessi `rwx` sono identici, e root può eseguire tutti e due i file. Quale altra differenza di `ls -lZ` può spiegare l'esito?

> [!note]- Spiegazione
> - **SELinux** (*Security-Enhanced Linux*) aggiunge ai permessi un'**etichetta** per ogni file, visibile con `-Z`. Systemd può eseguire ciò che è etichettato `bin_t`.
> - `cp` crea un file nuovo, che prende l'etichetta della cartella di arrivo (`bin_t`). `mv` sposta il file con la sua (`user_tmp_t`), e systemd riceve `Permission denied`, codice `203/EXEC`. Verificato; lo stesso vale per uno script lasciato in `/home/vagrant`.
> - Si ripara con `sudo restorecon -v FILE` (*restore context*). Si evita installando gli script con `cp` o `install`.

## 7. Raggiungere il servizio dal Mac

**Situazione.** Dentro la VM `curl localhost:8000` risponde. Chi valuta il progetto, però, apre il browser sul proprio computer.

Nel `Vagrantfile`:

```ruby
  config.vm.network "forwarded_port", guest: 8000, host: 8080, host_ip: "127.0.0.1"
```

**Domande** (previsioni):

1. Quale comando applica questa modifica?
2. `curl http://127.0.0.1:8080` dal Mac funziona al primo colpo? Se no, chi ferma la richiesta?
3. A che cosa serve `host_ip: "127.0.0.1"`?

> [!example]- Comandi
> ```bash
> vagrant reload
> vagrant port                             # gli inoltri attivi
> curl -m 5 http://127.0.0.1:8080
> vagrant ssh -c 'sudo firewall-cmd --list-all'
> ```
> Trova la causa, correggi nello script e non a mano nella VM, poi riprova.

> [!note]- Spiegazione
> La prima scheda della VM è in NAT: dal Mac si entra solo dalle porte inoltrate, come nello step 5. La richiesta passa da tre punti, e ogni errore ha un sintomo diverso (verificati):
>
> | Che cosa non va | `curl` dal Mac |
> |---|---|
> | firewalld nella VM non apre la 8000 | si ferma fino allo scadere del tempo (`timed out`) |
> | il servizio ascolta solo su `127.0.0.1` | `Connection reset by peer` |
> | nessun inoltro sulla porta | errore immediato, `Could not connect to server` |
>
> - Fra due VM, nello step 5, firewalld dava «No route to host». Qui in mezzo c'è il NAT di VirtualBox, che accetta la connessione al posto della VM e non riporta l'errore.
> - Per il servizio in loopback vale la stessa ragione: il pacchetto inoltrato arriva su `10.0.2.15`, non su `127.0.0.1`.
> - In firewalld `--permanent` da solo non cambia la configurazione attiva: serve anche `--reload`.
> - Senza `host_ip` l'inoltro ascolta su tutte le interfacce del Mac, e chi è nella stessa rete può entrare.

## 8. Portabile davvero: la prova del collega

**Situazione.** «Funziona sul mio computer» non basta: la consegna dice che chi valuta deve solo eseguire `vagrant up`.

**Domande:**

1. Che cosa c'è nella tua macchina che non viene dal `Vagrantfile` o dai file accanto?
2. Simuli il collega copiando il progetto in un'altra cartella, senza `.vagrant/`, con la prima macchina ancora accesa. Che cosa va storto?
3. Il collega ha già la 8080 occupata. Preferisci un errore o una porta scelta da Vagrant? Come fa a sapere quale?

> [!example]- Comandi
> ```bash
> rsync -a --exclude .vagrant ~/prove-vagrant/uno/ ~/prove-vagrant/collega/
> cd ~/prove-vagrant/collega
> vagrant up
> ```
> Risolvi e ripeti finché `vagrant up` e poi `curl` funzionano senza altri interventi. Poi `vagrant destroy -f` in `collega`.

> [!note]- Spiegazione
> Una lista di controllo per un progetto da consegnare:
>
> - tutto ciò che serve è nel repo; `.vagrant/` è nel `.gitignore`;
> - nessun percorso assoluto del mio Mac, nessuna modifica fatta a mano nella VM;
> - la prova finale parte da `vagrant destroy -f`, in una cartella clonata;
> - porte: `auto_correct: true` fa scegliere a Vagrant una porta libera e lo scrive nell'output di `up`; senza, `up` si ferma con un errore;
> - versioni: `config.vm.box_version = "202510.26.0"` fissa la box, `Vagrant.require_version ">= 2.4"` in cima al file rifiuta un Vagrant troppo vecchio;
> - architettura: una box vale per una CPU. `bento/rockylinux-9` è pubblicata per `virtualbox` sia `amd64` sia `arm64` (Mac con Apple Silicon); la seconda non l'ho potuta provare;
> - `config.vm.post_up_message = "…"` stampa un messaggio alla fine di `up`: il posto giusto per dire che cosa aprire;
> - un `README.md` dice che cosa fa la macchina, come si usa e come si smonta.

## → Esercizio `devops_everywhere`

Ora ho tutto ciò che serve. Prima di scrivere rispondo a queste domande:

1. Che cosa fa la macchina, in una frase, e come se ne accorge chi la accende?
2. Quali pacchetti, file, servizi e porte servono?
3. Come verifico da script, dal Mac, che funziona?

---

# Parte 2. Due nodi

## 9. Due macchine in un Vagrantfile

**Situazione.** Un solo `vagrant up` deve creare due macchine quasi uguali. **Nodo**: una macchina che fa parte di un gruppo.

In `~/prove-vagrant/due/Vagrantfile` (prima spegni `uno` con `vagrant halt`):

```ruby
Vagrant.configure("2") do |config|
  config.vm.box = "bento/rockylinux-9"
  config.vm.provider "virtualbox" do |vb|
    vb.memory = 1024
    vb.cpus = 1
  end

  config.vm.provision "shell", inline: "echo A"

  config.vm.define "alfa" do |nodo|
    nodo.vm.hostname = "alfa"
    nodo.vm.provision "shell", inline: "echo B"
  end

  config.vm.define "beta" do |nodo|
    nodo.vm.hostname = "beta"
  end

  config.vm.provision "shell", inline: "echo C"
end
```

**Domande** (previsioni):

1. In che ordine compaiono A, B e C su `alfa`? E su `beta`?
2. Quando gira il provisioning di `alfa`, `beta` esiste già?
3. `vagrant ssh` senza altro funziona ancora?

> [!example]- Comandi
> ```bash
> cd ~/prove-vagrant/due
> vagrant up
> vagrant status
> vagrant ssh
> vagrant ssh beta -c hostname
> ```

> [!note]- Spiegazione
> - `config.vm.define` crea una configurazione dentro la configurazione: `config` vale per tutte le macchine, `nodo` solo per una.
> - L'ordine dei provisioner va **dall'esterno all'interno**: prima quelli comuni, poi quelli della macchina. Su `alfa` A, C, B; su `beta` A, C.
> - Con VirtualBox le macchine si creano **una dopo l'altra**, nell'ordine del file: durante il provisioning di `alfa`, `beta` non c'è ancora. Conta ogni volta che un nodo ha bisogno di qualcosa dell'altro.
> - Con più macchine `ssh` vuole il nome; `up`, `halt` e `destroy` senza nome valgono per tutte.
> - Per non ripetere i blocchi si usa un ciclo Ruby. Va scritto con `.each`: con `for` tutte le macchine riceverebbero l'ultimo valore.
>
> ```ruby
>   ["alfa", "beta"].each do |nome|
>     config.vm.define nome do |nodo|
>       nodo.vm.hostname = nome
>     end
>   end
> ```

## 10. La rete fra i nodi

**Situazione.** I due nodi devono parlarsi.

**Domande:**

1. Per ora ogni nodo ha una sola scheda, in NAT. Che indirizzo hanno `alfa` e `beta`? Si possono raggiungere?
2. Aggiungi a ciascuno, con un indirizzo diverso, la riga qui sotto. Quante schede ha ora un nodo, e a che cosa serve ciascuna?
3. Da `alfa`, `ping beta` funziona? E `ping 192.168.56.12`?

```ruby
    nodo.vm.network "private_network", ip: "192.168.56.11"   # .12 per beta
```

> [!example]- Comandi
> ```bash
> for n in alfa beta; do vagrant ssh $n -c 'hostname; ip -br -4 addr'; done
> # aggiungi le due righe
> vagrant reload
> for n in alfa beta; do vagrant ssh $n -c 'hostname; ip -br -4 addr'; done
> vagrant ssh alfa -c 'ping -c1 192.168.56.12; ping -c1 beta; cat /etc/hosts'
> ```
> Scrivi un provisioner idempotente che faccia funzionare anche `ping beta`, su tutti e due i nodi.

> [!note]- Spiegazione
> - Con il NAT ogni VM ha una rete tutta sua: `10.0.2.15` su entrambe. Quella scheda resta, perché serve a Vagrant per l'ssh e alla VM per uscire su Internet.
> - **Private network** in VirtualBox diventa una rete **host-only** («solo host»): ne fanno parte le VM e il Mac, che prende `192.168.56.1`. Dal Mac si raggiungono i nodi per indirizzo, senza inoltri di porta.
> - Su macOS VirtualBox accetta per le reti host-only solo indirizzi in `192.168.56.0/21`, cioè da `192.168.56.0` a `192.168.63.255`, se non si cambia `/etc/vbox/networks.conf`. Molti esempi in rete, compresi quelli della consegna, usano altri intervalli.
> - Vagrant scrive in `/etc/hosts` solo il nome della macchina stessa (`127.0.1.1 alfa`). Il nome dell'altro nodo va aggiunto.

## 11. Un nodo che comanda l'altro

**Situazione.** Da `alfa` si vuole eseguire un comando su `beta` senza password e senza nessuno davanti: è ciò che serve a qualunque script fra macchine.

**Domande:**

1. `vagrant ssh beta` dal Mac funziona. Perché `ssh 192.168.56.12` da `alfa` no? Chi ha la chiave?
2. Che cosa deve stare su `alfa` e che cosa su `beta`? Quale delle due cose può passare da `/vagrant`?
3. Uno script non può rispondere «yes» alla domanda sull'impronta del server. Come si evita che resti fermo?

> [!example]- Comandi
> ```bash
> vagrant ssh alfa -c 'ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new 192.168.56.12 hostname'
> vagrant ssh-config beta
> ```
> Poi crea la coppia di chiavi su `alfa`, porta la parte giusta su `beta` e riprova lo stesso comando. Ti serve quello che hai fatto nello step 6.

> [!note]- Spiegazione
> - Vagrant crea una coppia di chiavi per ogni macchina, e la privata resta sul Mac in `.vagrant/machines/NOME/`. `alfa` non ne sa niente: `Permission denied (publickey, …)`.
> - La **privata** nasce su `alfa` e non si sposta. La **pubblica** va in `~/.ssh/authorized_keys` di `beta` e può passare da `/vagrant`. Tutto ciò che sta in `/vagrant` finisce nella cartella del progetto sul Mac, quindi a un passo da git: una chiave privata lì è un errore.
> - `BatchMode=yes` («modalità non interattiva»): ssh non chiede mai niente, o riesce o fallisce. `StrictHostKeyChecking=accept-new` accetta un server mai visto, ma rifiuta uno noto che ha cambiato chiave.
> - La chiave vale per l'utente che la possiede. Con `sudo ssh …`, o da un servizio di systemd senza `User=`, chi si collega è **root**, che ha un'altra `~/.ssh`: `Permission denied` (verificato).
> - **Da risolvere quando lo automatizzi:** `alfa` nasce per prima, e in quel momento `beta` non può ricevere niente (passo 9).

## 12. Docker da script: il ciclo di vita di un container

**Situazione.** Docker va installato su tutti e due i nodi dal provisioning, e i container vanno gestiti da uno script. Esempio con `nginx:alpine`, che ascolta sulla 80.

In uno script `docker.sh`, richiamato come provisioner comune, i comandi della guida ufficiale per Rocky:

```bash
#!/usr/bin/env bash
set -euo pipefail

dnf -y -q install dnf-plugins-core
dnf config-manager --add-repo https://download.docker.com/linux/rocky/docker-ce.repo
dnf -y -q install docker-ce docker-ce-cli containerd.io
systemctl enable --now docker
usermod -aG docker vagrant
```

**Domande** (previsioni, su `alfa`):

1. Lancio due volte `docker run -d --name web -p 8080:80 nginx:alpine`. Che cosa succede la seconda?
2. Dopo `docker stop web` il container esiste ancora? Il nome `web` è libero?
3. `docker rm -f web` quando `web` non esiste: che codice di uscita dà? E `docker inspect web`?
4. firewalld non ha la 8080 fra le porte aperte. Da `beta`, `curl 192.168.56.11:8080` risponde?
5. Riavvio il nodo: il container riparte?

> [!example]- Comandi
> ```bash
> vagrant provision            # qualche minuto
> vagrant ssh alfa
> ```
> Nella VM:
> ```bash
> docker run -d --name web -p 8080:80 nginx:alpine
> docker run -d --name web -p 8080:80 nginx:alpine; echo "codice: $?"
> docker stop web
> docker ps; docker ps -a
> docker start web
> docker inspect -f '{{.State.Running}}' web
> docker rm -f web; echo "codice: $?"
> docker rm -f web; echo "codice: $?"
> docker inspect web; echo "codice: $?"
> ```
> Poi due container, uno con `--restart unless-stopped` e uno senza, un `vagrant reload alfa` e `docker ps -a`.

> [!note]- Spiegazione
> - `docker run` = `pull` se l'immagine manca, più `create`, più `start`. Ripeterlo con lo stesso `--name` fallisce con codice 125: `run` non è idempotente.
> - `stop` ferma il processo (prima `SIGTERM`, dopo dieci secondi `SIGKILL`); il container resta, con il suo nome, finché non si fa `rm`. `docker ps` mostra solo quelli in esecuzione, `-a` tutti.
> - `docker rm -f` su un container assente protesta ma esce con **0**; `inspect` esce con **1**. Per sapere se un container gira davvero si guarda `.State.Running`.
> - Le porte pubblicate con `-p` rispondono anche se firewalld non le elenca: Docker aggiunge regole proprie e mette le sue interfacce nella zona `docker`. Comodo, ma `firewall-cmd --list-ports` non dice tutto ciò che è esposto.
> - **`--restart`** dice a `dockerd` che cosa fare quando il container termina o quando il demone riparte. Verificato: con `unless-stopped` dopo il riavvio è `Up`, senza è `Exited`. Se un container deve girare in un posto solo, è una scelta da fare con attenzione.
> - Scaricare un'immagine prende tempo la prima volta: `docker pull` nel provisioning toglie l'attesa dal momento in cui il container serve.
> - Il gruppo `docker` equivale a dare i permessi di root. Vale dal login successivo, come ogni gruppo.

## 13. Qualcosa ogni N secondi: i timer di systemd

**Situazione.** Un comando deve partire a intervalli regolari, da solo, anche dopo un riavvio.

Su `alfa`, `/etc/systemd/system/battito.service`:

```ini
[Service]
Type=oneshot
ExecStart=/usr/bin/date
```

e `/etc/systemd/system/battito.timer`:

```ini
[Timer]
OnActiveSec=1s
OnUnitActiveSec=15s

[Install]
WantedBy=timers.target
```

**Domande:**

1. Conosci altri modi per ripetere un comando a intervalli? Che cosa succede a ciascuno se il comando fallisce, o se la macchina si riavvia?
2. Con questo timer, a che distanza di tempo saranno le righe nel log? Esattamente quindici secondi?
3. Se il comando dura più dell'intervallo, ne partono due insieme?

> [!example]- Comandi (nella VM)
> ```bash
> sudo systemctl daemon-reload
> sudo systemctl enable --now battito.timer
> systemctl list-timers battito.timer
> sleep 90; journalctl -u battito -o cat --no-pager
> ```
> Aggiungi `AccuracySec=1s` alla sezione `[Timer]`, ricarica, riavvia il timer e confronta.

> [!note]- Spiegazione
> - Un **timer** è una unit che ne attiva un'altra con lo stesso nome: `battito.timer` avvia `battito.service`. `Type=oneshot` («un colpo solo») è un servizio che fa una cosa e finisce.
> - `OnActiveSec` conta dall'attivazione del timer, `OnUnitActiveSec` dall'ultima attivazione del servizio, `OnBootSec` dall'avvio della macchina. `OnCalendar` segue invece l'orologio.
> - **`AccuracySec`** vale **un minuto** se non lo si scrive: systemd può ritardare lo scatto fino a un minuto, per raggrupparlo con altri e risparmiare risvegli della CPU. Verificato: con un intervallo di 15 secondi gli scatti sono arrivati dopo 4, 19, 26 e 22 secondi.
> - Se il servizio è ancora in corso, il timer non ne avvia un secondo: la unit è una sola.
> - Le alternative: `cron`, che non scende sotto il minuto e avvia una nuova copia anche se la precedente non è finita; un ciclo `while` con `sleep`, che dura quanto il processo che lo esegue e accumula il ritardo di ogni giro.
> - Un orologio **monotòno** conta il tempo trascorso, uno **reale** segue data e ora. Due macchine hanno due orologi, che possono non coincidere.

## 14. Progettare prima di scrivere

**Situazione.** I pezzi ci sono tutti. `ping_pong` chiede di metterli insieme, e la consegna dice che non si valuta la sola tecnica ma la capacità di trovare una soluzione che funzioni. Qui non ci sono comandi: rispondo con uno schema e a parole.

1. **Chi decide** quando e dove si sposta il container? Quali posti sono possibili per questa logica, e che cosa succede se quel posto si spegne?
2. **Come si sa** dove si trova adesso il container: lo si ricorda da qualche parte o lo si chiede ogni volta? Che cosa succede se il ricordo è sbagliato?
3. **In che ordine** si ferma da una parte e si avvia dall'altra? Quale ordine rispetta «solamente un nodo alla volta»? Quanto dura l'interruzione?
4. **Se un passaggio fallisce** a metà, quanti container restano accesi: zero, uno o due? Come si torna alla normalità al giro dopo?
5. **Dopo un riavvio** di un nodo, o di tutti e due, che cosa succede da solo?
6. **Come lo dimostro** a chi guarda: quale comando, dal Mac, fa vedere per alcuni minuti che il container è sempre su un nodo solo e che si sposta?

> [!info] Strade possibili
> La consegna le lascia tutte aperte: script Bash, orchestratori, Jenkins, altri linguaggi. **Orchestratore**: programma che decide su quale nodo girano i container e li tiene nello stato richiesto (Docker Swarm, Kubernetes). Prima di sceglierne uno, controllo se ciò che chiede l'esercizio è ciò per cui è stato pensato.

## → Esercizio `ping_pong`

Lo svolgo con le regole di «Esercizi dei tutor», in una cartella dentro `esercizi/track-1/9/`.

## Pulizia

```bash
cd ~/prove-vagrant/uno && vagrant destroy -f
cd ~/prove-vagrant/due && vagrant destroy -f
vagrant global-status --prune
VBoxManage list vms          # restano solo le mie VM
```

## Diario

Domande e risposte, un passo alla volta.

## Sintesi

Da scrivere a lezione finita, partendo dalle mie parole.

## Fonti

Le copie scaricate il 2026-12-28 sono in `esercizi/track-1/9/documentazione/`, fuori da git perché sono materiale di terzi. I percorsi fra parentesi partono da lì.

| Passi | Fonte |
|---|---|
| 1, 2 | [Vagrantfile](https://developer.hashicorp.com/vagrant/docs/vagrantfile) (`vagrant-2.4.9/docs/vagrantfile/`), [Boxes](https://developer.hashicorp.com/vagrant/docs/boxes) |
| 3-5 | [Provisioning, uso di base](https://developer.hashicorp.com/vagrant/docs/provisioning/basic_usage) e [shell](https://developer.hashicorp.com/vagrant/docs/provisioning/shell) (`vagrant-2.4.9/docs/provisioning/`) |
| 6 | [Synced folders](https://developer.hashicorp.com/vagrant/docs/synced-folders), [systemd.service](https://www.freedesktop.org/software/systemd/man/252/systemd.service.html) (`systemd/`) |
| 7, 10 | [Forwarded ports](https://developer.hashicorp.com/vagrant/docs/networking/forwarded_ports), [private network](https://developer.hashicorp.com/vagrant/docs/networking/private_network) (`vagrant-2.4.9/docs/networking/`), [manuale di VirtualBox](https://download.virtualbox.org/virtualbox/7.2.20/UserManual.pdf), capitolo sulle reti (`virtualbox/`) |
| 9 | [Multi-machine](https://developer.hashicorp.com/vagrant/docs/multi-machine) e [Tips](https://developer.hashicorp.com/vagrant/docs/vagrantfile/tips) |
| 12 | [Docker su Rocky Linux](https://docs.docker.com/engine/install/rockylinux/), [restart policy](https://docs.docker.com/engine/containers/start-containers-automatically/), [firewall](https://docs.docker.com/engine/network/firewall-iptables/) (`docker/`) |
| 13 | [systemd.timer](https://www.freedesktop.org/software/systemd/man/252/systemd.timer.html), versione 252 come nella box (`systemd/`) |
| 14 | [Echo-Server](https://github.com/Ealenn/Echo-Server) (`echo-server/`), l'immagine di `ping_pong` |

Gli esempi citati dalla consegna sono in `esempi-della-consegna/`. Sono del 2016-2018, con box e indirizzi che oggi non vanno più bene: servono per vedere come è organizzato un progetto, non da copiare.
