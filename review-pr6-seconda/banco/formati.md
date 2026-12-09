# Formati di VBoxManage 7.2.22 letti dal kit (specifica del simulatore)

Sorgente: `VirtualBox-7.2.22/src/VBox/Frontends/VBoxManage/` (abbreviato `FE/`) e `src/VBox/Main/`.

## Chiamate del kit e della lezione

| Chiamata | Dove | Cosa legge il kit |
|---|---|---|
| `list vms` | crea-banco, rete.sh, lab.sh | riga che inizia con `"<nome>" ` |
| `list runningvms` | rete.sh avvia, lab.sh running | righe che iniziano con `"` (conteggio), nome fra virgolette |
| `list hostonlynets` | crea-banco, rete.sh stato | `^Name: +<nome>$`, `^LowerIP: +<rete>.N$` |
| `showvminfo <vm> --machinereadable` | ovunque | `VMState`, `CurrentSnapshotName`, `nicN`, `intnetN`, `hostonly-networkN`, `cableconnectedN`, `macaddressN`, `Forwarding(i)`, `"<ctl>-IsEjected-<p>-<d>"` |
| `snapshot <vm> list --machinereadable` | crea-banco, rete.sh, lab.sh | `SnapshotName(-N)*="<nome>"`; codice di uscita ignorato |
| `snapshot <vm> take/restore <nome>`, `--description` | rete.sh, lab.sh | codice di uscita |
| `modifyvm --memory --cpus`, `--nicN`, `--cable-connectedN`, `--mac-addressN`, `--natpf1 delete/<regola>`, `--host-only-netN`, `--intnetN` | crea-banco, rete.sh, guasto | codice di uscita |
| `storageattach --storagectl --port --device --type dvddrive --medium emptydrive` | crea-banco | codice di uscita |
| `hostonlynet add --name= --netmask= --lower-ip= --upper-ip= --enable` | crea-banco | codice di uscita |
| `clonevm <src> --snapshot= --options=link --name= --register` | lab.sh clona | codice di uscita |
| `startvm <vm> --type headless` | rete.sh avvia | codice di uscita |
| `controlvm <vm> acpipowerbutton / poweroff / setlinkstateN on/off / nicN intnet <rete>` | rete.sh, guasto, lezione | codice di uscita |
| `unregistervm <vm> --delete` | rete.sh distruggi | codice di uscita |

## Uscite

### `list vms` / `list runningvms` (`FE/VBoxManageList.cpp`, `listVMs`/`kListRunningVMs` → `showVMInfo(..., VMINFO_COMPACT)`)
```
"lab-arch" {uuid}
```
`runningvms` elenca gli stati Running, Teleporting, LiveSnapshotting, **Paused**, TeleportingPausedVM (`VBoxManageList.cpp` ~2355). Non elenca Saved, Aborted, Stopping.

### `list hostonlynets` (`FE/VBoxManageList.cpp`, `listHostOnlyNetworks`)
```
Name:            gestione
GUID:            <uuid>

State:           Enabled
NetworkMask:     255.255.255.0
LowerIP:         192.168.56.1
UpperIP:         192.168.56.9
VBoxNetworkName: hostonly-gestione

```
Le etichette passano da `List::tr`: VBoxManage ha traduzioni solo `ca` e `ru` (`FE/nls/`), non `it`.

### `showvminfo --machinereadable` (`FE/VBoxManageInfo.cpp`, `showVMInfo`)
- `VMState="poweroff|running|paused|saved|aborted|..."` (riga 1487, da `machineStateToName(..., fShort = true)`, riga 1477: nomi brevi come `aborted-saved` e `gurumeditation`; correzione di T301).
- Schede (righe ~1660-2025), per ogni scheda N da 1 a 8:
  - disattivata: solo `nicN="none"`;
  - attiva: prima la riga del tipo — `natnetN="..."` per NAT; `intnetN="<nome>"`; `hostonlyadapterN="<if>"`; `hostonly-networkN="<nome>"`; poi `macaddressN="080027000A03"` (12 cifre esadecimali maiuscole, senza `:`), `cableconnectedN="on|off"`, `nicN="nat|intnet|hostonly|hostonlynetwork|bridged|natnetwork|generic|cloud|null"`, poi `nictypeN`, `nicspeedN`, ... e, per NAT, le regole `Forwarding(i)="nome,tcp,127.0.0.1,2210,,22"` (i da 0, per scheda).
- Lettori DVD (righe ~960-1004), nome fra virgolette: con supporto `"SATA-1-0"="<file>"`, `"SATA-ImageUUID-1-0"=...`, `"SATA-tempeject-1-0"="off"`, `"SATA-IsEjected-1-0"="off"`; vuoto `"SATA-1-0"="emptydrive"`, `"SATA-IsEjected-1-0"="off"`. Porta e unità nel nome dal 7.0.
- Istantanee (`showSnapshots`, righe ~263-325): `SnapshotName="..."`, `SnapshotUUID=...`, figli `SnapshotName-1`, `SnapshotName-1-1`...; `CurrentSnapshotName="..."`, `CurrentSnapshotUUID`, `CurrentSnapshotNode`. Senza istantanee: nessuna riga.

### `snapshot <vm> list --machinereadable` (`FE/VBoxManageSnapshot.cpp`, `handleSnapshotList`)
Stesse righe di `showSnapshots`. Senza istantanee stampa **su stdout** `This machine does not have any snapshots` ed esce con **1**.

## B03 — sintassi e semantica dal sorgente

| Voce | Esito | Riferimento |
|---|---|---|
| `modifyvm --nicN`, `--cable-connectedN`, `--host-only-netN`, `--intnetN`, `--natpfN`, `--mac-addressN` | esistono (anche con la forma senza trattino) | `FE/VBoxManageModifyVM.cpp`, tabella delle opzioni, righe ~363-390 |
| `--natpfN delete <nome>` | il valore `delete` fa leggere un argomento in più, il nome; `RemoveRedirect` | `VBoxManageModifyVM.cpp`, `case MODIFYVM_NATPF` ~2205-2265 |
| `--natpfN "<nome>,tcp,127.0.0.1,<porta>,,22"` | `AddRedirect`; un nome o una porta già usati fanno fallire `modifyvm` (niente `SaveSettings`) | idem |
| `modifyvm` in generale | errori raccolti in `hrc`; `SaveSettings` solo se tutto è riuscito; esce con 1 | `handleModifyVM`, fine funzione |
| `hostonlynet add --name= --netmask= --lower-ip= --upper-ip= --enable` | opzioni giuste; le quattro sono obbligatorie | `FE/VBoxManageHostonly.cpp` ~323-429 |
| Indirizzi di una host-only network | nessun controllo in Main (né `networks.conf`); l'host prende `LowerIP` (`getHostIP` restituisce `strIPLower`) | `Main/src-server/HostOnlyNetworkImpl.cpp` |
| `hostonlynet` su macOS | compilato con `VBOX_WITH_VMNET` (Config.kmk:1059); il manuale (§9.7, p. 154) dice che i macOS recenti non supportano le *host-only adapter* | Config.kmk; manuale |
| `controlvm setlinkstateN`, `controlvm nicN intnet <rete>` | cambiano la scheda della VM accesa e mettono `fNeedsSaving`: a fine comando `SaveSettings()`. Il cambio resta nella configurazione e si vede in `showvminfo` subito e dopo lo spegnimento (S8) | `FE/VBoxManageControlVM.cpp` ~800-832, ~1129-1233, 2300 |
| `controlvm nicN` su scheda disattivata | stampa un errore ma non mette `hrc` in errore | idem ~1236 |
| Stati in cui si cambia una scheda | `setEnabled`, `setMACAddress`: solo VM spenta (Mutable); `setAttachmentType`, `setInternalNetwork`, `setCableConnected`: anche `saved` e accesa | `Main/src-server/NetworkAdapterImpl.cpp` ~321, 416, 452, 688, 885 |
| `modifyvm --memory` | solo VM spenta | `MachineImpl.cpp`, `setMemorySize` |
| `snapshot restore` | rifiutato se la VM è accesa o in pausa; ammesso a `saved` (scarta lo stato salvato) | `Main/src-server/SnapshotImpl.cpp` ~2240-2245 |
| `unregistervm --delete` | `Unregister(DetachAllReturnHardDisksOnly)`: «delete all snapshots, detach all media and return hard disks», poi `DeleteConfig` li cancella: anche i differenziali delle istantanee del clone, non il disco della sorgente (S9). Fallisce se la VM ha ancora una sessione aperta | `FE/VBoxManageMisc.cpp` ~180-240; `VirtualBox.xidl` `CleanupMode` |
| `list runningvms` | conta anche le VM in pausa | `VBoxManageList.cpp` ~2355 |
