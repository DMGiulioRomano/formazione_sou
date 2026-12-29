#!/usr/bin/env bash
# prepara-07.sh: dalla fine della lezione 05 (prepara-banco.sh) all'inizio della 07, con i comandi della lezione 06.
# Si saltano le osservazioni e il trasloco: del passo 7 serve solo il riquadro 6, che lascia nomi.conf nella forma finale.
# Alla fine: VM spente e istantanea banco-07. inizio-07 la fa la lezione.
cd "$(dirname "$0")"; . ./amb.sh; export LOG=../log/prepara; mkdir -p "$LOG"
L=$KIT/studio/lezioni/networking/06-dns.md
b() { ./blocchi.py "$L" "$(./blocchi.py "$L" | awk -F' [|] ' -v s="$1" -v t="$2" -v n="${3:-1}" 'index($2,s)==1 && index($3,t)==1 && ++c==n {print $1+0}')"; }
./lez06.sh inizio p3
D "$(b 4. 'Sulla Debian')"; A "$(b 4. 'Sulla Arch')"
D "$(b 5. 'Sulla Debian: dove')"; R "$(b 5. 'Sulla Rocky')"
D "$(b 7. '6. ')"
./lez06.sh stato nomi
k rete-spegni; spente net-debian net-arch net-rocky; NOME=banco-07 k rete-istantanea; k rete-stato
