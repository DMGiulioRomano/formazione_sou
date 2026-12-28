#!/usr/bin/env bash
# giro-review.sh <parte>...: il giro della review. Come giro-finale.sh, ma con le conferme di SSH ai loro posti
# (passi 5 e 6) e le due misure di tempi.sh. Un log per parte in ../log/giro.
cd "$(dirname "$0")"; export KIT=${KIT:-/home/user/pr21} VECCHIO=${VECCHIO:-/home/user/formazione_sou}
O=${O:-../log/giro}; mkdir -p $O; KH=/tmp/kh-review
conferme5() { rm -f $KH; ./ssh-conferma.exp $KH 22 192.168.56.10 hostname; echo "=========== la quarta, passo 5"; ./ssh-conferma.exp $KH 22 192.168.56.40 hostname; }
conferme6() { echo "=========== dopo il passo 6"; ./ssh-conferma.exp $KH 22 192.168.56.40 'cat /etc/hostname'; echo "=========== ssh-keygen -R"; ssh-keygen -f $KH -R 192.168.56.40; ./ssh-conferma.exp $KH 22 192.168.56.40 'cat /etc/hostname'; }
for p in "$@"; do i=$(date +%s)
  case $p in banco) ./prepara-banco.sh > $O/$p.log 2>&1 ;;
    conferme5|conferme6) $p > $O/$p.log 2>&1 ;;
    nak|senza_reconf) ./tempi.sh $p > $O/tempi-$p.log 2>&1 ;;
    rifai) (. ./amb.sh; ./guasto.exp 05 remoto) > $O/$p.log 2>&1 ;;
    SPOILER-soluzione) ./SPOILER-guasto05-soluzione.sh > $O/$p.log 2>&1 ;;
    SPOILER-riparazioni) ./SPOILER-guasto05-riparazioni.sh corretta tolta numero zero etichetta spostata forzata identita > $O/$p.log 2>&1 ;;
    SPOILER-caso-*) ./SPOILER-guasto05-casi.sh ${p#SPOILER-caso-} > $O/$p.log 2>&1 ;;
    SPOILER-*) ./SPOILER-guasto05-review.sh ${p#SPOILER-} > $O/$p.log 2>&1 ;;
    *) ./lez05.sh $p > $O/$p.log 2>&1 ;; esac
  echo "$p rc $? in $(( $(date +%s)-i )) s, finito $(date +%T)" >> $O/avanzamento
done
