#!/bin/bash
# crea.sh: dalla VM cloud vuota a una Rocky 9 accesa, con il kit lab/linux e l'istantanea «pulita».
# Ogni passo guarda prima se è già fatto: rilanciato, riprende da dove manca. Tutto sta in banco/vm/
# (fuori da git); per rifare da zero: banco/vm.sh spegni; rm -rf banco/vm
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
KIT=${KIT:-b18e3a70888070edfc6b47c93c75c488865dd457}  # testa di ccr-3fb0cb12-u6ejlf (PR 4) il 2027-01-02
URL=https://dl.rockylinux.org/pub/rocky/9/images/x86_64
IMG=Rocky-9-GenericCloud-LVM-9.9-20261112.0.x86_64.qcow2
SHA=8550b1a1b6cda61becae2ab3baa3d2f3f01c7c0be4b6ac5bbc398cfcd2b2a252
CA=${CA:-/root/.ccr/agent-proxy-ca.crt}
SERIALI=VB11111111-aaaa1111,VB22222222-bbbb2222,VB33333333-cccc3333
mkdir -p vm
exec 9>vm/blocco; flock -n 9 || { echo "crea.sh è già al lavoro" >&2; exit 2; }

passo() {  # passo NOME FUNZIONE: una riga con esito e secondi, il resto in vm/crea.log
    local t=$SECONDS
    echo "=== $(date -u +%T) $1" >>vm/crea.log
    # Una sottoshell a parte: dentro un || bash ignorerebbe set -e.
    set +e; (set -e; "$2") >>vm/crea.log 2>&1 9>&-; local r=$?; set -e
    printf '%-34s %5ds  %s\n' "$1" $((SECONDS - t)) "$([[ $r = 0 ]] && echo fatto || echo "ERRORE $r: vedi banco/vm/crea.log")"
    [[ $r = 0 ]] || exit 1
}
salto() { printf '%-34s %6s  %s\n' "$1" - "già fatto"; }
istantanea() { [[ -f vm/sys.qcow2 ]] && qemu-img snapshot -U -l vm/sys.qcow2 | awk '{print $2}' | grep -qx "$1"; }

pacchetti() {
    apt-get update -qq
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends qemu-system-x86 qemu-utils genisoimage openssh-client
}
scarica() {
    # Il proxy può troncare i trasferimenti lunghi: si riprende da dove era arrivato.
    local k
    for k in 1 2 3 4 5 6 7 8; do
        curl -fsS -C - -o vm/base.parziale "$URL/$IMG" && break
        sleep 2
    done
    echo "$SHA  vm/base.parziale" | sha256sum -c
    mv vm/base.parziale vm/base.qcow2
}
dischi() {
    [[ -f vm/id ]] || ssh-keygen -q -t ed25519 -N '' -C banco -f vm/id
    cat >vm/user-data <<EOF
#cloud-config
users:
  - {name: pino, groups: wheel, sudo: "ALL=(ALL) NOPASSWD:ALL", shell: /bin/bash, ssh_authorized_keys: ["$(cat vm/id.pub)"]}
bootcmd:
  - [systemctl, mask, --now, --no-block, kdump.service]
write_files:
  - {path: /etc/pki/ca-trust/source/anchors/proxy.pem, encoding: b64, content: $(base64 -w0 "$CA")}
runcmd: [[update-ca-trust]]
EOF
    echo 'instance-id: banco-1' >vm/meta-data
    genisoimage -quiet -o vm/seed.iso -V cidata -J -r vm/user-data vm/meta-data
    local d
    for d in d1 d2 d3; do qemu-img create -q -f qcow2 vm/$d.qcow2 2G; done
    qemu-img create -q -f qcow2 -b base.qcow2 -F qcow2 vm/sys.qcow2 20G
}
rocky() {
    ./vm.sh accendi -drive if=none,id=cd,media=cdrom,readonly=on,format=raw,file=seed.iso -device ide-cd,drive=cd,bus=ahci.5
    ./vm.sh attendi 1200
    ./vm.sh ssh 'cloud-init status --wait' || [[ $? = 2 ]]  # 2: finito con avvisi
    local porta=${HTTPS_PROXY##*:}
    ./vm.sh ssh "cat >/tmp/p.sh && sudo bash /tmp/p.sh ${porta%/}" <prepara-rocky.sh
    ./vm.sh ssh 'sudo systemctl poweroff' || true
    local t=$((SECONDS + 300))
    while ./vm.sh acceso; do ((SECONDS < t)) || { echo "non si spegne"; return 1; }; sleep 2; done
    touch vm/rocky.fatta
}
kit() {
    ./vm.sh accendi
    ./vm.sh attendi 900
    git cat-file -e "$KIT^{commit}" 2>/dev/null || git fetch -q origin "$KIT"
    git -C "$(git rev-parse --show-toplevel)" archive "$KIT" lab/linux | ./vm.sh ssh 'mkdir -p formazione_sou && tar -xC formazione_sou'
    ./vm.sh ssh "sudo formazione_sou/lab/linux/prepara.sh dischi --seriali=$SERIALI"
    ./vm.sh ssh 'sudo systemctl is-system-running --wait; systemctl --failed --no-legend; sync'
    echo "$KIT" >vm/kit.sha
    ./vm.sh mon savevm pulita
    istantanea pulita
}
riaccendi() { ./vm.sh accendi -loadvm pulita; ./vm.sh attendi 120; }

inizio=$SECONDS
if command -v qemu-system-x86_64 qemu-img genisoimage ssh >/dev/null; then salto "pacchetti del container"; else passo "pacchetti del container" pacchetti; fi
if [[ -f vm/base.qcow2 ]]; then salto "immagine Rocky 9"; else passo "immagine Rocky 9" scarica; fi
if [[ -f vm/sys.qcow2 ]]; then salto "dischi, chiave, cloud-init"; else passo "dischi, chiave, cloud-init" dischi; fi
if [[ -f vm/rocky.fatta ]]; then salto "Rocky pronta (pacchetti, swap)"; else passo "Rocky pronta (pacchetti, swap)" rocky; fi
if istantanea pulita; then
    [[ $(cat vm/kit.sha) == "$KIT" ]] || { echo "«pulita» contiene il kit $(cat vm/kit.sha), non $KIT: rifai da zero" >&2; exit 2; }
    salto "kit, inventario, «pulita»"
else passo "kit, inventario, «pulita»" kit; fi
if ./vm.sh acceso; then salto "VM accesa"; else passo "VM accesa" riaccendi; fi
printf '%-34s %5ds\n' "totale crea.sh" $((SECONDS - inizio))
