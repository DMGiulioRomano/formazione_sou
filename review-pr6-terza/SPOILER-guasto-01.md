# SPOILER — guasto della lezione 01 (terza review)

**Da leggere solo dopo aver fatto la lezione 01.** Qui stanno i dettagli che
gli altri file della review non possono contenere.

## 1. T103 — R10: perché il ramo «in pausa» regge

`guasti/01.sh` (testa `6502079`) cambia la rete interna della scheda 3 di
`net-rocky` da `lan` a `srv`: con `controlvm … nic3 intnet` a VM accesa o in
pausa, con `modifyvm --intnet3` a VM spenta o `aborted`.

Sorgente 7.2.22: `controlvm nicN` passa dai setter di `INetworkAdapter`
(`setAttachmentType` e `setInternalNetwork`,
`src/VBox/Main/src-server/NetworkAdapterImpl.cpp:449-452` e `:685-688`), che
vogliono `AutoMutableOrSavedOrRunningStateDependency`. `MachineImpl.cpp:8034-8049`
ammette gli stati online (`Global::IsOnline`, `Main/include/Global.h:142-146`),
fra cui `Paused`. Il ramo `running|paused` è quindi giusto.
