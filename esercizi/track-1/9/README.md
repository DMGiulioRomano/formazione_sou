# Track 1, step 9: DevOps Contest

Link utili della consegna:

- https://www.vagrantup.com/
- https://www.vagrantup.com/intro/getting-started/project_setup.html
- https://www.vagrantup.com/docs/provisioning/shell.html («Se già usate Bash potete utilizzare un provisioning bastato su shell scripting»)
- https://github.com/sourcesense/demo-liferay
- https://github.com/patrickdlee/vagrant-examples
- https://github.com/lucky-sideburn/chef_training

Preparazione: [lezione su Vagrant](../../../studio/lezioni/lezione-vagrant.md).

## Stato

| # | Punto | Stato |
|---|---|---|
| 1 | `devops_everywhere` | — |
| 2 | `ping_pong` | — |

## devops_everywhere

### Consegna

Difficoltà: semplice

Creare un progetto Vagrant. Tramite un provisioner a vostra scelta (shell scripting, Puppet, Ansible, Chef, ecc...) configurate una macchina Linux ( nessuna preferenza sulla distribuzione ). Sarete liberi di decidere cosa far fare alla macchina. L'importante è che sia portabile. Colui che analizzerà il vostro progetto dovrà eseguire 'vagrant up' e utilizzarla.

Se non conoscete Vagrant, questo è il momento giusto!!!.

Il progetto deve veramente essere di base. Date spazio alla fantasia, potete configurare anche una web radio per quanto mi riguarda. L’aspetto fantasioso sarà un dato preferenziale.

### Implementazione

### Resoconto

## ping_pong

### Consegna

Difficoltà: difficile

Creare un progetto Vagrant a due nodi Linux con dentro Docker.

Solamente un nodo alla volta deve girare il container https://hub.docker.com/r/ealen/echo-server Ogni 60 secondi, il container deve migrare sul nodo "scarico". Questo significa che il container è come se facesse ping pong da un nodo all'altro.

Potete utilizzare quello che volete, soluzioni particolari con Bash, orchestratori di container, Jenkins, linguaggi vari. Lo scopo dell'attività non è puramente tecnico.

Si vuole testare la capacità di trovare soluzione anche temporanee ma funzionanti.

### Implementazione

### Resoconto
