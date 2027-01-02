#!/bin/bash
# prova.sh NN P: prova un problema del kit nella VM di banco/crea.sh, partendo da «pulita».
#   1. la correzione sullo stato iniziale deve uscire 1;
#   2. ogni prove/SPOILER/NN_P_g_* deve uscire 0, ogni NN_P_i_* 1, sempre dallo stesso stato iniziale;
#   3. dopo una soluzione giusta, azzera deve riportare la macchina com'era prima di prepara.
# Stampa una riga per prova; i dettagli, con le soluzioni, in log/SPOILER/NN_P.log. Esce 1 se qualcosa non torna.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
[[ ${1:-} =~ ^[0-9]{2}$ && ${2:-} =~ ^[0-9]+$ ]] || { echo "Uso: $0 NN P   (es. $0 01 1)" >&2; exit 2; }
n=$1 p=$2 VM=banco/vm.sh L=log/SPOILER/$1_$2.log male=0
giuste=(prove/SPOILER/"${n}_${p}"_g_*.sh) ingenue=(prove/SPOILER/"${n}_${p}"_i_*.sh)
[[ -f ${giuste[0]} && -f ${ingenue[0]} ]] || { echo "Mancano le soluzioni di $n $p in prove/SPOILER/" >&2; exit 2; }
$VM acceso || { echo "La VM è spenta: lancia banco/crea.sh" >&2; exit 2; }
mkdir -p log/SPOILER; : >"$L"

# Il pezzo su stdin gira da root nella VM, dopo gli aiuti. L'orologio torna indietro con l'istantanea.
nella_vm() {
    { cat prove/aiuti.sh prove/impronta.sh; cat; } |
        timeout 900 $VM ssh "cat >/tmp/pezzo.sh; sudo date -s @$(date +%s) >/dev/null; sudo -i bash /tmp/pezzo.sh"
}
torna() { $VM mon loadvm "$1" >>"$L"; $VM attendi 60; }
valore() { sed -n "s/^@$1=//p" <<<"$uscita" | tail -1; }
riga() {  # riga NOME ATTESO AVUTO SECONDI NOTA
    local e=ok; [[ $2 == "$3" ]] || { e=NO; male=1; }
    printf '%-3s %-16s uscita %s (attesa %s) %4ds  %s\n' "$e" "$1" "${3:-?}" "$2" "$4" "$5"
}
gira() { echo "######## $1" >>"$L"; uscita=$(nella_vm 2>&1) || uscita+=$'\n@rotto=1'; printf '%s\n' "$uscita" >>"$L"; }

inizio=$SECONDS
torna pulita
t=$SECONDS
gira "prepara $n $p" <<E1
impronta /root/impronte/prima
prepara $n $p; echo "@prepara=\$?"
sync
E1
riga prepara 0 "$(valore prepara)" $((SECONDS - t)) "compresa l'impronta «prima»"
[[ $(valore prepara) == 0 ]] || exit 1
t=$SECONDS
gira "correzione sullo stato iniziale" <<E1
verifica $n $p --dettagli; echo "@verifica=\$?"
E1
riga iniziale 1 "$(valore verifica)" $((SECONDS - t)) "$(grep -c '^  NO' <<<"$uscita" || true) controlli falliti"
$VM mon savevm prep >>"$L"

# Prima le ingenue: alla fine resta nella VM una soluzione giusta, su cui si prova azzera.
for s in "${ingenue[@]}" "${giuste[@]}"; do
    nome=$(basename "$s" .sh); nome=${nome#"${n}_${p}_"}
    [[ $nome == g_* ]] && atteso=0 || atteso=1
    t=$SECONDS
    torna prep
    gira "$nome" <<E1
soluzione() (
$(cat "$s")
)
cd /root; soluzione; echo "@soluzione=\$?"
verifica $n $p --dettagli; echo "@verifica=\$?"
E1
    nota="$(grep -c '^  NO' <<<"$uscita" || true) controlli falliti"
    # Una soluzione che si rompe a metà sarebbe bocciata per il motivo sbagliato.
    [[ $(valore soluzione) == 0 ]] || { nota+=", la soluzione è uscita $(valore soluzione)"; male=1; }
    riga "$nome" $atteso "$(valore verifica)" $((SECONDS - t)) "$nota"
done

t=$SECONDS
gira "azzera e confronto" <<'E1'
cd /root/impronte
diff_impronte() { diff -r -U0 -x REGISTRI prima "$1" | grep '^[-+][^-+]'; }
impronta /root/impronte/durante
echo "@durante=$(diff_impronte durante | wc -l)"
prepara azzera; echo "@azzera=$?"
udevadm settle
impronta /root/impronte/dopo
echo "== differenze prima/dopo"; diff_impronte dopo
echo "== registri del kit, prima/dopo"; diff -U0 prima/REGISTRI dopo/REGISTRI | grep '^[-+][^-+]'
echo "@dopo=$(diff_impronte dopo | wc -l)"
echo "@registri=$(diff -U0 prima/REGISTRI dopo/REGISTRI | grep -c '^[-+][^-+]')"
E1
riga azzera 0 "$(valore azzera)" $((SECONDS - t)) "comprese le impronte «durante» e «dopo»"
residui=$(valore dopo) durante=$(valore durante)
e=ok; [[ $residui == 0 && ${durante:-0} -gt 0 ]] || { e=NO; male=1; }
printf '%-3s %-16s %s differenze dopo azzera (prima di azzera: %s); registri del kit: %s\n' "$e" confronto "${residui:-?}" "${durante:-?}" "$(valore registri)"
$VM mon delvm prep >>"$L"
torna pulita
printf 'totale %ds, log in %s\n' $((SECONDS - inizio)) "$L"
exit $male
