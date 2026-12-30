---
tags:
  - virtualizzazione
  - vagrant
  - nota
aliases:
  - Vagrant e il mio Makefile
---
# Vagrant e il mio Makefile

Per le VM del laboratorio uso un `Makefile` che lancia gli script di `lab/vm/`. Vagrant fa in parte lo stesso lavoro. In tutti e due i casi le VM le crea VirtualBox: i miei script chiamano `VBoxManage`, e Vagrant fa lo stesso attraverso il suo provider.

## Istruzioni e descrizione

`crea-lab.sh` è una sequenza di comandi: crea la VM, imposta RAM e CPU, crea il disco, lo attacca, avvia. L'ordine l'ho deciso io, e se la VM esiste già lo script si ferma con un errore.

Nel `Vagrantfile` scrivo invece come deve essere la macchina. I comandi e il loro ordine li decide Vagrant, che con `vagrant up` crea la VM se manca e la accende se è spenta. Il primo approccio si chiama imperativo, il secondo dichiarativo.

## Le differenze

| | Makefile e script | Vagrant |
|---|---|---|
| Punto di partenza | una ISO: il sistema lo installo a mano | una box: un disco con il sistema già installato |
| Dove sta la configurazione | `config.sh`, i profili `.mk` e le variabili (`VM=…`) | `Vagrantfile` |
| Creare | `make lab-crea` | `vagrant up` |
| Accendere | `make start` | `vagrant up` |
| Entrare | `make ssh`, con la porta letta da VirtualBox; utente e chiavi li preparo io | `vagrant ssh`, con utente, chiave e porta già pronti |
| Configurare il sistema | a mano, dopo l'installazione | uno script lanciato alla creazione (*provisioning*) |
| Cancellare | `make lab-distruggi` | `vagrant destroy` |
| Programma di virtualizzazione | solo VirtualBox | VirtualBox o altri, cambiando provider |

La differenza che pesa di più è la prima. `make lab-crea` mi dà una macchina vuota con il DVD inserito, e l'installazione resta da fare. `vagrant up` mi dà un sistema in cui si può già entrare.

## Quali comandi lancia `vagrant up`

Con il provider VirtualBox, Vagrant 2.4.9 lancia `VBoxManage` come i miei script. La documentazione lo dice solo per `vb.memory`, `vb.cpus` e `vb.customize`; il resto viene dal codice del provider (`plugins/providers/virtualbox`). `ID` è l'identificativo in `.vagrant/`. Mancano i comandi di sola lettura (`showvminfo`, `list`).

| Fase | Vagrant | `crea-lab.sh` |
|---|---|---|
| Creare, solo la prima volta | `import box.ovf --vsys 0 --vmname …` | `createvm`, `createmedium`, `storagectl`, `storageattach` |
| Nome e MAC, solo la prima volta | `modifyvm ID --name …`, `modifyvm ID --macaddress1 …` | il nome è in `createvm`, il MAC lo sceglie VirtualBox |
| Cartella condivisa | `sharedfolder add ID --name vagrant --hostpath …` | — |
| Rete | `modifyvm ID --nic1 nat …` | `modifyvm --nic1` |
| Porta per ssh | `modifyvm ID --natpf1 ssh,tcp,127.0.0.1,2222,,22` | — |
| RAM e CPU | `modifyvm ID --memory 1024`, `modifyvm ID --cpus 1` | `modifyvm --memory --cpus` |
| Accendere | `startvm ID --type headless` | `startvm --type` |
| Dopo l'avvio | via ssh: chiave nuova (la prima volta), nome host, montaggio di `/vagrant`, provisioning | — |

Rete, porte, RAM e CPU vengono riapplicate a ogni avvio: per questo una modifica al `Vagrantfile` arriva alla VM con `vagrant reload`. Nei miei script `modifyvm` sta solo in `crea-lab.sh`: se cambio `RAM_MB` in `config.sh`, `make start` accende la VM con la RAM di prima.

## Quando uso quale

I miei script servono quando voglio vedere i passaggi: installare Rocky o Arch da zero, aggiungere dischi per provare LVM, costruire il banco di networking con i cloni collegati. Vagrant serve quando la macchina è solo il posto in cui far girare qualcosa e un'altra persona deve poterla ricreare, come nello step 9.

Il `Makefile` non è un concorrente di Vagrant: Make lancia comandi, e un target potrebbe lanciare anche `vagrant up`. A sovrapporsi a Vagrant sono gli script in `lab/vm/`.

Lezioni: [[lezione-vagrant|Vagrant]] e [[lezione-ruby-vagrantfile|Ruby per leggere un Vagrantfile]].

---

↑ [[mappa-virtualizzazione-cloud|Virtualizzazione e cloud]]
