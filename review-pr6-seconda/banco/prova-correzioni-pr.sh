#!/usr/bin/env bash
# Le correzioni dei reperti applicate al branch della PR, provate sul simulatore.
# Ogni verifica controlla il comportamento corretto (le prove T3xx controllano
# invece i difetti della testa 7e01a60).
# Uso: PR=<worktree del branch corretto> banco/prova-correzioni-pr.sh
# Niente pipefail: i controlli fanno «VBoxManage … | grep -q» (T806b).
set -u
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-corr VBOXSIM_NETNS=0 VBOXSIM_ACPI_DELAY=1
PR="${PR:-/home/user/pr6}"
OUT=/var/tmp/review-pr6-v2/corr
mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }
m() { local c="$1" tg="$2"; shift 2; (cd "$PR" && env "$@" make "$tg") >"$OUT/$c.txt" 2>&1 < /dev/null; echo $? >"$OUT/$c.rc"; }
d() { local c="$1" r="$2"; shift 2; (cd "$PR" && echo "$r" | env "$@" make rete-distruggi) >"$OUT/$c.txt" 2>&1; echo $? >"$OUT/$c.rc"; }
rc() { cat "$OUT/$1.rc"; }
st() { VBoxManage showvminfo "$1" --machinereadable | sed -n 's/^VMState="\(.*\)"$/\1/p'; }
esiste() { VBoxManage list vms | cut -d'"' -f2 | grep -Fqx "$1"; }
ha() { VBoxManage snapshot "$1" list --machinereadable 2>/dev/null | grep -qE "^SnapshotName(-[0-9]+)*=\"$2\"$"; }
nuovo() { VBoxManage _sim reset >/dev/null; VBoxManage _sim seed >/dev/null; }

# ── R01: MAC_PREFISSO si sovrascrive da ambiente ─────────────────────
t "R01 MAC_PREFISSO da ambiente" '[[ "$(MAC_PREFISSO=0a0027 bash -c "source \"$PR/lab/networking/config.sh\"; echo \$MAC_PREFISSO")" == 0a0027 ]]'
t "R01 senza ambiente resta 080027" '[[ "$(bash -c "unset MAC_PREFISSO; source \"$PR/lab/networking/config.sh\"; echo \$MAC_PREFISSO")" == 080027 ]]'

# ── R04: regola di inoltro su una scheda NAT diversa dalla 1 ─────────
nuovo
VBoxManage modifyvm deb-base --nic2 nat >/dev/null
VBoxManage modifyvm deb-base --natpf2 "web,tcp,127.0.0.1,8080,,80" >/dev/null
m r04 rete-crea
t "R04 rete-crea finisce: rc=0 e tre cloni" '[[ $(rc r04) == 0 ]] && esiste net-debian && esiste net-arch && esiste net-rocky'

# ── R05: manca una VM di partenza che non è Debian ───────────────────
nuovo
VBoxManage unregistervm lab-arch >/dev/null 2>&1
m r05 rete-crea
t "R05 manca lab-arch: rimanda al port scanner, non a Debian" '[[ $(rc r05) == 2 ]] && grep -q "laboratorio port scanner" "$OUT/r05.txt" && ! grep -qi "debian" "$OUT/r05.txt"'

# ── R16: riga finale neutra con un clone salvato ─────────────────────
nuovo; m r16a rete-crea
VBoxManage _sim state net-arch saved
m r16 rete-crea
t "R16 riga finale neutra, senza «spegnili»" '[[ $(rc r16) == 2 ]] && grep -q "fai quello che è scritto sopra" "$OUT/r16.txt" && ! grep -q "spegnili" "$OUT/r16.txt"'
VBoxManage discardstate net-arch >/dev/null 2>&1 || VBoxManage _sim state net-arch poweroff

# ── R19, R07, R06: rete-avvia e rete-spegni ──────────────────────────
nuovo; m c rete-crea
m p0 rete-avvia QUALI=net-debian
VBoxManage controlvm net-debian pause
m p1 rete-avvia
t "R19 rete-avvia riprende la VM in pausa e accende le altre" '[[ $(rc p1) == 0 ]] && grep -q "net-debian: era in pausa, ripresa" "$OUT/p1.txt" && [[ "$(st net-debian)$(st net-arch)$(st net-rocky)" == runningrunningrunning ]]'
VBoxManage controlvm net-debian pause
m p2 rete-spegni
sleep 2
t "R19 rete-spegni riprende e spegne anche la VM in pausa" '[[ $(rc p2) == 0 ]] && [[ "$(st net-debian)$(st net-arch)$(st net-rocky)" == poweroffpoweroffpoweroff ]]'
VBoxManage _sim state net-arch saved
m s1 rete-avvia
t "R07 rete-avvia non riprende la VM salvata: avviso e make 2" '[[ $(rc s1) == 2 ]] && grep -q "VBoxManage discardstate net-arch" "$OUT/s1.txt" && [[ "$(st net-arch)" == saved ]]'
t "R07 le altre si accendono lo stesso" '[[ "$(st net-debian)$(st net-rocky)" == runningrunning ]]'
m s2 rete-spegni
sleep 2
t "R06 rete-spegni dice della VM salvata ed esce con make 2" '[[ $(rc s2) == 2 ]] && grep -q "VBoxManage discardstate net-arch" "$OUT/s2.txt"'
VBoxManage discardstate net-arch >/dev/null 2>&1 || VBoxManage _sim state net-arch poweroff

# ── R08: rete-nat su una VM in pausa ─────────────────────────────────
m n0 rete-avvia QUALI=net-arch
VBoxManage controlvm net-arch pause
m n1 rete-nat NODO=net-arch CAVO=on
t "R08 rete-nat su una VM in pausa: rc=0, cavo attaccato" '[[ $(rc n1) == 0 ]] && VBoxManage showvminfo net-arch --machinereadable | grep -qx "cableconnected1=\"on\""'
VBoxManage controlvm net-arch resume >/dev/null; VBoxManage controlvm net-arch poweroff >/dev/null
m n2 rete-nat NODO=net-arch CAVO=off

# ── R11: un punto nel nome non è un carattere qualsiasi ──────────────
m i1 rete-istantanea "QUALI=net-arch net-rocky" NOME=pronto-1
m i2 rete-istantanea "QUALI=net-arch net-rocky" NOME=pronto.1
t "R11 NOME=pronto.1 con pronto-1 presente: istantanea fatta" '[[ $(rc i2) == 0 ]] && ha net-arch "pronto\\.1" && ha net-rocky "pronto\\.1"'
m i3 rete-nat NODO=net.arch CAVO=on
t "R11 NODO=net.arch: messaggio del kit, non l'errore di VirtualBox" '[[ $(rc i3) == 2 ]] && grep -q "non è una VM del banco" "$OUT/i3.txt" && ! grep -q "Could not find" "$OUT/i3.txt"'

# ── R17: take fallito a metà, il rilancio stampa il rimedio ──────────
VBoxManage _sim fail "snapshot take" net-rocky
m k1 rete-istantanea "QUALI=net-arch net-rocky" NOME=prova-b
m k2 rete-istantanea "QUALI=net-arch net-rocky" NOME=prova-b
t "R17 il rilancio dice dove e stampa il delete" '[[ $(rc k2) == 2 ]] && grep -q "c.è già su: net-arch." "$OUT/k2.txt" && grep -qx "  VBoxManage snapshot net-arch delete prova-b" "$OUT/k2.txt"'
VBoxManage snapshot net-arch delete prova-b >/dev/null
m k3 rete-istantanea "QUALI=net-arch net-rocky" NOME=prova-b
t "R17 seguendo il rimedio, il rilancio passa" '[[ $(rc k3) == 0 ]]'

# ── R10: lo script del guasto, in forma neutra ───────────────────────
nuovo
m g1 rete-guasto LEZIONE=01
t "R10 senza banco: messaggio del kit sul banco, nessun nome di VM" '[[ $(rc g1) == 2 ]] && grep -q "Il banco non c.è ancora" "$OUT/g1.txt" && ! grep -q "net-" "$OUT/g1.txt"'
m g2 rete-crea
m g3 rete-avvia
for v in net-debian net-arch net-rocky; do VBoxManage controlvm "$v" pause >/dev/null; done
m g4 rete-guasto LEZIONE=01
t "R10 con tutto il banco in pausa: rc=0" '[[ $(rc g4) == 0 ]]'
for v in net-debian net-arch net-rocky; do VBoxManage controlvm "$v" resume >/dev/null; done

# ── R09: rete-distruggi e QUALI ──────────────────────────────────────
# (read -p stampa la domanda solo da un terminale: qui non si vede)
m g5 rete-spegni; sleep 2
d x1 y QUALI=net-arch
t "R09 QUALI=net-arch: cancella solo net-arch" '[[ $(rc x1) == 0 ]] && ! esiste net-arch && esiste net-rocky && esiste net-debian'
d x2 y
t "R09 senza QUALI, con un clone già mancante: cancella il resto" '[[ $(rc x2) == 0 ]] && ! esiste net-rocky && ! esiste net-debian'

# ── R20: VM vuota in lab-clona ───────────────────────────────────────
nuovo
m v1 lab-clona VM= SORGENTE=lab-arch
t "R20 VM= sulla riga di comando: rifiuto, nessun lab-test" '[[ $(rc v1) == 2 ]] && grep -q "Manca VM" "$OUT/v1.txt" && ! esiste lab-test'
m v2 lab-clona VM=c4 SORGENTE=lab-arch
t "R20 con VM=c4 il clone si fa" '[[ $(rc v2) == 0 ]] && esiste c4'

printf '\nok=%d fail=%d\n' "$ok" "$ko"
[[ $ko -eq 0 ]]
