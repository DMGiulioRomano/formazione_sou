#!/usr/bin/env bash
# C02 — autoverifica del simulatore contro banco/formati.md (livello 2, senza namespace)
# Niente pipefail: i controlli fanno «VBoxManage … | grep -q», e grep -q chiude
# la pipe alla prima riga; sotto carico VBoxManage prende SIGPIPE e la pipe
# fallirebbe anche con la riga trovata (T806b).
set -u
B="$(cd "$(dirname "$0")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-test VBOXSIM_NETNS=0
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }
VBoxManage _sim reset; VBoxManage _sim seed
t "list vms: riga \"nome\" {uuid}"            '[[ $(VBoxManage list vms | grep -cE "^\"(lab-arch|lab-rocky|deb-base)\" \{[0-9a-f-]{36}\}$") == 3 ]]'
t "list runningvms vuota a VM spente"           '[[ -z $(VBoxManage list runningvms) ]]'
t "showvminfo: VMState=\"poweroff\""            'VBoxManage showvminfo lab-arch --machinereadable | grep -qx "VMState=\"poweroff\""'
t "showvminfo: scheda 1 NAT, 4 none"            'i=$(VBoxManage showvminfo lab-arch --machinereadable); grep -qx "nic1=\"nat\"" <<<"$i" && grep -qx "nic4=\"none\"" <<<"$i" && grep -qx "natnet1=\"nat\"" <<<"$i"'
t "showvminfo: macaddressN 12 cifre maiuscole"  'VBoxManage showvminfo lab-arch --machinereadable | grep -qE "^macaddress1=\"080027[0-9A-F]{6}\"$"'
t "showvminfo: Forwarding(0)=\"ssh,tcp,...\""   'VBoxManage showvminfo lab-arch --machinereadable | grep -qx "Forwarding(0)=\"ssh,tcp,127.0.0.1,2222,,22\""'
t "showvminfo: DVD con ISO e IsEjected"         'i=$(VBoxManage showvminfo deb-base --machinereadable); grep -q "^\"SATA-1-0\"=\"/Users" <<<"$i" && grep -qx "\"SATA-IsEjected-1-0\"=\"off\"" <<<"$i"'
t "showvminfo: DVD vuoto emptydrive+IsEjected"  'i=$(VBoxManage showvminfo lab-arch --machinereadable); grep -qx "\"SATA-1-0\"=\"emptydrive\"" <<<"$i" && grep -qx "\"SATA-IsEjected-1-0\"=\"off\"" <<<"$i"'
t "snapshot list senza istantanee: stdout+1"    'o=$(VBoxManage snapshot lab-arch list --machinereadable 2>/dev/null); rc=$?; [[ $rc == 1 && $o == "This machine does not have any snapshots" ]]'
VBoxManage snapshot lab-arch take a >/dev/null; VBoxManage snapshot lab-arch take b >/dev/null; VBoxManage snapshot lab-arch restore a >/dev/null; VBoxManage snapshot lab-arch take c >/dev/null
t "snapshot list: albero SnapshotName-1 e -2"   'o=$(VBoxManage snapshot lab-arch list --machinereadable); grep -qx "SnapshotName=\"a\"" <<<"$o" && grep -qx "SnapshotName-1=\"b\"" <<<"$o" && grep -qx "SnapshotName-2=\"c\"" <<<"$o" && grep -qx "CurrentSnapshotName=\"c\"" <<<"$o"'
t "showvminfo: CurrentSnapshotName"             'VBoxManage showvminfo lab-arch --machinereadable | grep -qx "CurrentSnapshotName=\"c\""'
t "hostonlynet add + list hostonlynets"         'VBoxManage hostonlynet add --name=g --netmask=255.255.255.0 --lower-ip=192.168.56.1 --upper-ip=192.168.56.9 --enable && o=$(VBoxManage list hostonlynets) && grep -qx "Name:            g" <<<"$o" && grep -qx "LowerIP:         192.168.56.1" <<<"$o" && grep -qx "VBoxNetworkName: hostonly-g" <<<"$o"'
t "hostonlynet add senza --upper-ip: errore"    '! VBoxManage hostonlynet add --name=h --netmask=255.255.255.0 --lower-ip=192.168.57.1'
t "modifyvm hostonlynet: chiavi"                'VBoxManage modifyvm lab-rocky --nic3 hostonlynet --host-only-net3 g && i=$(VBoxManage showvminfo lab-rocky --machinereadable) && grep -qx "hostonly-network3=\"g\"" <<<"$i" && grep -qx "nic3=\"hostonlynetwork\"" <<<"$i"'
t "modifyvm natpf delete + add"                 'VBoxManage modifyvm lab-rocky --natpf1 delete http && ! VBoxManage showvminfo lab-rocky --machinereadable | grep -q http'
t "modifyvm natpf nome doppio: errore"          '! VBoxManage modifyvm lab-rocky --natpf1 "ssh,tcp,127.0.0.1,3000,,22"'
t "modifyvm natpf delete inesistente: errore"   '! VBoxManage modifyvm lab-rocky --natpf1 delete nessuna'
t "clonevm link da istantanea"                  'VBoxManage clonevm lab-arch --snapshot=a --options=link --name=cl --register && VBoxManage list vms | grep -q "^\"cl\" "'
t "clonevm: MAC nuovi"                          '[[ $(VBoxManage showvminfo cl --machinereadable | grep macaddress1) != $(VBoxManage showvminfo lab-arch --machinereadable | grep macaddress1) ]]'
t "clonevm istantanea inesistente: errore"      '! VBoxManage clonevm lab-arch --snapshot=zz --options=link --name=cl2 --register'
VBoxManage startvm cl --type headless >/dev/null
t "runningvms elenca la VM accesa"              'VBoxManage list runningvms | grep -q "^\"cl\" "'
t "modifyvm a VM accesa: errore di lock"        '! VBoxManage modifyvm cl --memory 512'
t "startvm a VM accesa: errore"                 '! VBoxManage startvm cl --type headless'
t "controlvm setlinkstate1 off → cableconnected" 'VBoxManage controlvm cl setlinkstate1 off && VBoxManage showvminfo cl --machinereadable | grep -qx "cableconnected1=\"off\""'
t "controlvm nic2 intnet x → intnet2 (S8)"      'VBoxManage controlvm cl nic2 intnet x && VBoxManage showvminfo cl --machinereadable | grep -qx "intnet2=\"x\""'
t "snapshot restore a VM accesa: errore"        '! VBoxManage snapshot cl restore a 2>/dev/null; ! VBoxManage snapshot cl restore a'
t "controlvm pause → paused, in runningvms"     'VBoxManage controlvm cl pause && VBoxManage list runningvms | grep -q cl && VBoxManage showvminfo cl --machinereadable | grep -qx "VMState=\"paused\""'
VBoxManage controlvm cl resume
t "acpipowerbutton: subito running, poi poweroff" 'VBOXSIM_ACPI_DELAY=1 VBoxManage controlvm cl acpipowerbutton && VBoxManage showvminfo cl --machinereadable | grep -qx "VMState=\"running\"" && sleep 1.2 && VBoxManage showvminfo cl --machinereadable | grep -qx "VMState=\"poweroff\""'
t "S8: cambio controlvm resta dopo lo spegnimento" 'VBoxManage showvminfo cl --machinereadable | grep -qx "intnet2=\"x\""'
VBoxManage _sim state cl saved
t "saved: --memory rifiutato, --cable ammesso"  '! VBoxManage modifyvm cl --memory 512 && VBoxManage modifyvm cl --cable-connected1 on'
t "controlvm a VM spenta: errore"               '! VBoxManage controlvm cl setlinkstate1 on'
t "storageattach emptydrive"                    'VBoxManage storageattach deb-base --storagectl SATA --port 1 --device 0 --type dvddrive --medium emptydrive && VBoxManage showvminfo deb-base --machinereadable | grep -qx "\"SATA-1-0\"=\"emptydrive\""'
t "unregistervm --delete: dischi tolti (S9)"    'VBoxManage _sim state cl poweroff; VBoxManage snapshot cl take s1 >/dev/null; u=$(VBoxManage showvminfo cl --machinereadable | sed -n "s/^UUID=\"\(.*\)\"/\1/p"); d=$(ls /var/tmp/review-pr6-v2/sim-test/disks | grep -c "^$u"); n=$(ls /var/tmp/review-pr6-v2/sim-test/disks | wc -l); [[ $d == 2 ]] && VBoxManage unregistervm cl --delete && [[ $(ls /var/tmp/review-pr6-v2/sim-test/disks | wc -l) == $((n-2)) ]]'
t "VM inesistente: errore VBOX_E_OBJECT_NOT_FOUND" 'o=$(VBoxManage showvminfo nessuna 2>&1); [[ $? == 1 ]] && grep -q "Could not find a registered machine named" <<<"$o"'
t "fail iniettato su snapshot take"             'VBoxManage _sim fail "snapshot take" lab-rocky && ! VBoxManage snapshot lab-rocky take z && VBoxManage snapshot lab-rocky take z >/dev/null'
# T302: hostonlynet modify, VM inaccessibile, dischi dei cloni collegati
t "T302 hostonlynet modify cambia l'intervallo"  'VBoxManage hostonlynet modify --name=g --netmask=255.255.255.0 --lower-ip=192.168.56.1 --upper-ip=192.168.56.20 && VBoxManage list hostonlynets | grep -qx "UpperIP:         192.168.56.20"'
t "T302 hostonlynet modify su rete assente: errore" '! VBoxManage hostonlynet modify --name=nessuna --netmask=255.255.255.0'
t "T302 clone collegato: il disco è figlio di quello dell'istantanea" 'VBoxManage snapshot lab-rocky take r >/dev/null && VBoxManage clonevm lab-rocky --snapshot=r --options=link --name=cr --register >/dev/null && VBoxManage _sim dump | python3 -c "import json,sys; s=json.load(sys.stdin); v=[x for x in s[\"vms\"].values() if x[\"name\"]==\"cr\"][0]; p=s[\"media\"][v[\"cur_disk\"]][\"parent\"]; b=[x for x in s[\"vms\"].values() if x[\"name\"]==\"lab-rocky\"][0]; sys.exit(0 if p==[y for y in b[\"snapshots\"] if y[\"name\"]==\"r\"][0][\"disk\"] else 1)"'
t "T302 unregistervm --delete del padre: deregistrato, errore, figlio intatto" 'o=$(VBoxManage unregistervm lab-rocky --delete 2>&1); rc=$?; [[ $rc == 1 ]] && grep -q "because it has 1 child media" <<<"$o" && ! VBoxManage list vms | grep -q "^\"lab-rocky\" " && VBoxManage showvminfo cr --machinereadable >/dev/null'
t "T302 VM inaccessibile: list vms senza nome, showvminfo per nome fallisce" 'VBoxManage _sim inaccessible cr && VBoxManage list vms | grep -q "^\"<inaccessible>\" {" && ! VBoxManage list vms | grep -q "^\"cr\" " && ! VBoxManage showvminfo cr --machinereadable'
echo "ok=$ok fail=$ko"
[[ $ko == 0 ]]
