#!/usr/bin/env bash
# T502 — Lezione 01, «Prima di cominciare» e passi 1-4, in network namespace.
# Il banco lo prepara il kit della PR (simulatore, VBOXSIM_NETNS=1); il
# namespace radice fa da Mac. Passo 1: un sshd per VM (banco/sshd-vm.sh, con
# il nome della VM in un namespace UTS a parte) e i due cicli della lezione
# lanciati così come sono scritti. Passo 4: gli indirizzi con `ip addr add`,
# al posto di systemd-networkd e NetworkManager (che qui non girano).
# Serve root. Crea l'utente locale `remoto` se manca. Uso: banco/prova-lezione01-1a4.sh
set -uo pipefail
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim-t502 VBOXSIM_NETNS=1 \
  VBOXSIM_ACPI_DELAY=0 VBOXSIM_LINKUP_DELAY=1
PR="${PR:-/home/user/pr6}"
OUT=/var/tmp/review-pr6-v2/t502
mkdir -p "$OUT"
ok=0; ko=0
t() { if eval "$2" >/dev/null 2>&1; then echo "ok   $1"; ((ok++)); else echo "FAIL $1"; ((ko++)); fi; }
m() { local c="$1"; shift; (cd "$PR" && env "$@" make "${MK[@]}" </dev/null) >"$OUT/$c.txt" 2>&1; echo $? >"$OUT/$c.rc"; }
rc() { cat "$OUT/$1.rc"; }
[[ $EUID -eq 0 ]] || { echo "serve root" >&2; exit 2; }

pulisci() {
  pkill -f 'sshd -D -o PidFile=/run/sshd-net-' 2>/dev/null
  [[ -n "${MON:-}" ]] && kill "$MON" 2>/dev/null
  VBoxManage _sim reset >/dev/null 2>&1
}
trap pulisci EXIT

# Il «Mac»: utente remoto con una chiave, HOME a parte per ssh
id remoto >/dev/null 2>&1 || useradd -m -s /bin/bash remoto
MACHOME="$OUT/mac-home"; rm -rf "$MACHOME"; mkdir -p "$MACHOME/.ssh"
ssh-keygen -q -t ed25519 -N '' -f "$MACHOME/.ssh/id_ed25519"
install -d -m 700 -o remoto -g remoto ~remoto/.ssh
install -m 600 -o remoto -g remoto "$MACHOME/.ssh/id_ed25519.pub" ~remoto/.ssh/authorized_keys
printf 'Host 192.168.56.*\n  IdentityFile %s/.ssh/id_ed25519\n  UserKnownHostsFile %s/.ssh/known_hosts\n  StrictHostKeyChecking accept-new\n  LogLevel ERROR\n' \
  "$MACHOME" "$MACHOME" > "$MACHOME/.ssh/config"
mkdir -p /run/sshd
# ssh legge ~/.ssh dalla cartella di /etc/passwd, non da $HOME: un ssh nel
# PATH del «Mac» che aggiunge -F, così i comandi della lezione restano com'erano
mkdir -p "$MACHOME/bin"
printf '#!/bin/sh\nexec /usr/bin/ssh -F %s/.ssh/config "$@"\n' "$MACHOME" > "$MACHOME/bin/ssh"
chmod +x "$MACHOME/bin/ssh"

# ── Stato di partenza: preparazione fatta, istantanea pronto ─────────
VBoxManage _sim reset; VBoxManage _sim seed
MK=(rete-crea); m crea
VBoxManage _sim guest net-arch enp0s8 192.168.56.10/24
VBoxManage _sim guest net-rocky enp0s8 192.168.56.20/24
VBoxManage _sim guest net-debian enp0s8 192.168.56.30/24
MK=(rete-pronto); m pronto
t "partenza: rete-crea e rete-pronto rc=0" '[[ $(rc crea)$(rc pronto) == 00 ]]'

# ── Prima di cominciare (righe 37-42) ────────────────────────────────
MK=(rete-stato); m stato
MK=(rete-istantanea); m ist QUALI="net-arch net-rocky" NOME=inizio-01
MK=(rete-avvia); m avvia QUALI="net-arch net-rocky"
sleep 1
t "prima di cominciare: i tre comandi rc=0" '[[ $(rc stato)$(rc ist)$(rc avvia) == 000 ]]'
t "accese solo net-arch e net-rocky; net-debian spenta" '
  ip netns list | grep -q "^net-arch" && ip netns list | grep -q "^net-rocky" && ! ip netns list | grep -q "^net-debian"'
t "stato di partenza: nessun indirizzo su enp0s9" '
  [[ -z "$(ip -n net-arch -4 -br addr show enp0s9 | awk "{print \$3}")" && -z "$(ip -n net-rocky -4 -br addr show enp0s9 | awk "{print \$3}")" ]]'

# ── Passo 1 ──────────────────────────────────────────────────────────
"$B/sshd-vm.sh" net-arch; "$B/sshd-vm.sh" net-rocky
for _ in 1 2 3 4 5 6 7 8 9 10; do nc -z -w1 192.168.56.20 22 2>/dev/null && nc -z -w1 192.168.56.10 22 2>/dev/null && break; sleep 0.5; done
MAC_NOME="$(hostname)"
# I due cicli come nella lezione (righe 78 e 84)
HOME="$MACHOME" PATH="$MACHOME/bin:$PATH" bash -c 'for h in 10 20; do ssh remoto@192.168.56.$h "echo $h: $(hostname)"; done' >"$OUT/p1-a.txt" 2>&1
HOME="$MACHOME" PATH="$MACHOME/bin:$PATH" bash -c "for h in 10 20; do ssh remoto@192.168.56.\$h 'hostname; ip -br link'; done" >"$OUT/p1-b.txt" 2>&1
# Sul Mac la shell predefinita è zsh: gli stessi due cicli con zsh -c
if command -v zsh >/dev/null; then
  HOME="$MACHOME" PATH="$MACHOME/bin:$PATH" zsh -f -c 'for h in 10 20; do ssh remoto@192.168.56.$h "echo $h: $(hostname)"; done' >"$OUT/p1-a.zsh.txt" 2>&1
  HOME="$MACHOME" PATH="$MACHOME/bin:$PATH" zsh -f -c "for h in 10 20; do ssh remoto@192.168.56.\$h 'hostname; ip -br link'; done" >"$OUT/p1-b.zsh.txt" 2>&1
  t "passo 1: con zsh, la shell del Mac, gli stessi due cicli stampano lo stesso" 'cmp -s "$OUT/p1-a.txt" "$OUT/p1-a.zsh.txt" && diff -q <(sed "s/@if[0-9]*//" "$OUT/p1-b.txt") <(sed "s/@if[0-9]*//" "$OUT/p1-b.zsh.txt")'
fi
t "passo 1, primo ciclo: «10: $MAC_NOME» e «20: $MAC_NOME», il nome del Mac" '[[ "$(cat "$OUT/p1-a.txt")" == "$(printf "10: %s\n20: %s" "$MAC_NOME" "$MAC_NOME")" ]]'
t "passo 1, secondo ciclo: net-arch, poi net-rocky, ognuna con 4 righe di schede" '
  [[ $(grep -nx "net-arch" "$OUT/p1-b.txt" | cut -d: -f1) == 1 && $(grep -nx "net-rocky" "$OUT/p1-b.txt" | cut -d: -f1) == 6 && $(wc -l < "$OUT/p1-b.txt") == 10 ]]'

# ── Passo 2 ──────────────────────────────────────────────────────────
ip -n net-arch -br link > "$OUT/p2-arch.txt"; ip -n net-rocky -br link > "$OUT/p2-rocky.txt"
t "passo 2: ip -br link stampa 4 righe (lo, enp0s3, enp0s8, enp0s9)" '[[ $(wc -l < "$OUT/p2-arch.txt") == 4 && $(wc -l < "$OUT/p2-rocky.txt") == 4 ]]'
t "passo 2: enp0s3 senza portante (NO-CARRIER), cavo staccato" 'grep "^enp0s3" "$OUT/p2-arch.txt" | grep -q NO-CARRIER && grep "^enp0s3" "$OUT/p2-rocky.txt" | grep -q NO-CARRIER'
t "passo 2, Verifica: ultimo byte = scheda, penultimo 0a sulla Arch e 14 sulla Rocky" '
  grep "^enp0s3" "$OUT/p2-arch.txt" | grep -q "08:00:27:00:0a:01" && grep "^enp0s9" "$OUT/p2-arch.txt" | grep -q "08:00:27:00:0a:03" &&
  grep "^enp0s3" "$OUT/p2-rocky.txt" | grep -q "08:00:27:00:14:01" && grep "^enp0s9" "$OUT/p2-rocky.txt" | grep -q "08:00:27:00:14:03"'

# ── Passo 3 ──────────────────────────────────────────────────────────
ip -n net-rocky monitor link dev enp0s9 > "$OUT/p3-monitor.txt" 2>&1 & MON=$!
sleep 0.5
VBoxManage controlvm net-rocky setlinkstate3 off; echo $? > "$OUT/p3-off.rc"
sleep 0.5
ip -n net-arch -br link show enp0s9 > "$OUT/p3-arch.txt"
ip -n net-rocky -br link show enp0s9 > "$OUT/p3-rocky-off.txt"
VBoxManage controlvm net-rocky setlinkstate3 on; echo $? > "$OUT/p3-on.rc"
sleep 2
kill "$MON" 2>/dev/null; wait "$MON" 2>/dev/null; MON=
ip -n net-rocky -br link show enp0s9 > "$OUT/p3-rocky-on.txt"
t "passo 3: setlinkstate3 off e on, rc=0" '[[ $(cat "$OUT/p3-off.rc")$(cat "$OUT/p3-on.rc") == 00 ]]'
t "passo 3: a cavo staccato la Rocky perde la portante" 'grep -q NO-CARRIER "$OUT/p3-rocky-off.txt"'
t "passo 3: la Arch no: è collegata allo switch, non alla Rocky" 'grep -q LOWER_UP "$OUT/p3-arch.txt" && ! grep -q NO-CARRIER "$OUT/p3-arch.txt"'
t "passo 3: ip monitor vede lo stacco e il riattacco" 'grep -q NO-CARRIER "$OUT/p3-monitor.txt" && grep -q LOWER_UP "$OUT/p3-monitor.txt"'
t "passo 3, Verifica: a cavo riattaccato UP con LOWER_UP" 'grep -q "UP.*LOWER_UP" "$OUT/p3-rocky-on.txt"'

# ── Passo 4 ──────────────────────────────────────────────────────────
ip -n net-arch addr add 192.168.10.10/24 dev enp0s9
ip -n net-rocky addr add 192.168.10.20/24 dev enp0s9
ip -n net-arch -br addr show enp0s9 > "$OUT/p4-arch-addr.txt"; ip -n net-arch route > "$OUT/p4-arch-route.txt"
ip -n net-rocky -br addr show enp0s9 > "$OUT/p4-rocky-addr.txt"; ip -n net-rocky route > "$OUT/p4-rocky-route.txt"
t "passo 4, Verifica: 192.168.10.10/24 e 192.168.10.20/24" 'grep -q "192.168.10.10/24" "$OUT/p4-arch-addr.txt" && grep -q "192.168.10.20/24" "$OUT/p4-rocky-addr.txt"'
t "passo 4, previsione: la riga nuova la mette il kernel (proto kernel scope link)" '
  grep -qE "^192\.168\.10\.0/24 dev enp0s9 proto kernel scope link src 192\.168\.10\.10 *$" "$OUT/p4-arch-route.txt"'
t "passo 4, Verifica: nessuna riga default" '! grep -q ^default "$OUT/p4-arch-route.txt" && ! grep -q ^default "$OUT/p4-rocky-route.txt"'

echo "ok=$ok fail=$ko"
(( ko == 0 ))
