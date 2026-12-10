#!/usr/bin/env bash
# T309 — make rete-distruggi sul simulatore, e cosa resta fuori dal banco.
# Uso: banco/prova-rete-distruggi.sh   (una riga per prova e ok=N fail=M)
# Niente pipefail: i controlli fanno «VBoxManage … | grep -q», e grep -q chiude
# la pipe alla prima riga; sotto carico VBoxManage prende SIGPIPE e la pipe
# fallirebbe anche con la riga trovata (T806b).
set -u
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-t309 VBOXSIM_NETNS=0 VBOXSIM_ACPI_DELAY=1
PR="${PR:-/home/user/pr6}"
OUT=/var/tmp/review-pr6-v2/t309
mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }
m() { local c="$1" tg="$2"; shift 2; (cd "$PR" && env "$@" make "$tg") >"$OUT/$c.txt" 2>&1; echo $? >"$OUT/$c.rc"; }
# d <caso> <risposta> [VAR=val ...]: rete-distruggi con la risposta sullo stdin
d() { local c="$1" r="$2"; shift 2; (cd "$PR" && printf '%s\n' "$r" | env "$@" make rete-distruggi) >"$OUT/$c.txt" 2>&1; echo $? >"$OUT/$c.rc"; }
rc() { cat "$OUT/$1.rc"; }
c() { VBoxManage list vms | grep -c '^"net-'; }
esiste() { VBoxManage list vms | grep -q "^\"$1\" "; }
dischi() { ls /var/tmp/review-pr6-v2/sim-t309/disks | wc -l; }
VBoxManage _sim reset; VBoxManage _sim seed

d a1 y
t "A senza banco: rc=0, nulla da fare" '[[ $(rc a1) == 0 ]] && ! grep -q "eliminata" "$OUT/a1.txt"'

m crea rete-crea; m pronto rete-pronto
m ist rete-istantanea "QUALI=net-arch net-rocky" NOME=inizio-01
n_prima=$(dischi)
d b1 n
t "B risposta n: «Annullato.», i tre cloni restano" '[[ $(rc b1) == 0 ]] && grep -q "Annullato." "$OUT/b1.txt" && [[ $(c) == 3 ]]'
d b2 ""
t "B risposta vuota: «Annullato.»" 'grep -q "Annullato." "$OUT/b2.txt" && [[ $(c) == 3 ]]'

# ── C: cloni in stati diversi, e una VM fuori dal banco accesa ──────
m c0 rete-avvia "QUALI=net-debian net-arch"
VBoxManage controlvm net-arch pause
VBoxManage _sim state net-rocky saved
VBoxManage _sim state lab-arch running
d c1 y "QUALI=net-arch"
t "C rc=0 e tre «eliminata» (QUALI ignorato: R09)" '[[ $(rc c1) == 0 ]] && [[ $(grep -c " eliminata.$" "$OUT/c1.txt") == 3 ]]'
t "C nessun clone rimasto (accesa, in pausa, salvata)" '[[ $(c) == 0 ]]'
t "C VM di partenza intatte, con base-rete" 'for b in lab-arch lab-rocky deb-base; do esiste $b && VBoxManage snapshot $b list --machinereadable | grep -qx "SnapshotName=\"base-rete\"" || exit 1; done'
t "C lab-arch, fuori dal banco e accesa, non è stata toccata" '[[ "$(VBoxManage showvminfo lab-arch --machinereadable | sed -n "s/^VMState=\"\(.*\)\"$/\1/p")" == running ]]'
t "C la rete gestione resta" 'VBoxManage list hostonlynets | grep -qx "Name:            gestione"'
t "C i dischi dei cloni e delle loro istantanee sono cancellati" '[[ $(dischi) -lt $n_prima ]] && ! VBoxManage _sim dump | grep -q "clone.vdi"'
VBoxManage _sim state lab-arch poweroff

# ── D: dopo, rete-crea riparte ───────────────────────────────────────
m d1 rete-crea
t "D rete-crea dopo rete-distruggi: rc=0, base-rete riusata" '[[ $(rc d1) == 0 ]] && [[ $(c) == 3 ]] && ! grep -q "Snapshot taken" "$OUT/d1.txt"'

# ── E: se il lock restasse più di un secondo (sospetto S-01) ─────────
# Il simulatore tiene la VM bloccata per VBOXSIM_UNLOCK_DELAY secondi dopo il
# poweroff. Con 3 s il secondo d'attesa del kit non basta: è l'effetto che
# S-01 teme, non la prova che succeda su VirtualBox vero.
m e0 rete-avvia QUALI=net-arch
d e1 y VBOXSIM_UNLOCK_DELAY=3
t "E S-01 simulato: errore «locked», make 2" '[[ $(rc e1) == 2 ]] && grep -q "Cannot unregister the machine '\''net-arch'\'' while it is locked" "$OUT/e1.txt"'
t "E banco a metà: router eliminato, client e server ancora registrati" '! esiste net-debian && esiste net-arch && esiste net-rocky'
sleep 3
d e2 y
t "E rilanciato dopo qualche secondo, finisce il lavoro" '[[ $(rc e2) == 0 ]] && [[ $(c) == 0 ]]'

echo "ok=$ok fail=$ko"
[[ $ko == 0 ]]
