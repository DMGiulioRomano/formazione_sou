#!/usr/bin/env bash
# SPOILER. Lo script corretto (KIT=la copia con le proposte) sul mini-banco, con bash 3.2 dal lato del Mac: casi, registro, riparazioni.
# Prima parte: il guasto finisce nel registro del server? Seconda: gli stati di partenza che contano. Terza: ^C e doppio lancio.
cd "$(dirname "$0")"; export PATH="$LAV/vm/bin32:$PATH"; . ./SPOILER-m.sh; bash --version | head -1; echo "script: $KIT"
registro() { echo "== cosa mostra il registro dopo il guasto (parole della causa, contate)"; T 'S=$(date +%s); echo $S > /tmp/da'; G
  for c in 'journalctl -n 60 --no-pager' 'journalctl -xe --no-pager' 'journalctl --since @$(cat /tmp/da) --no-pager' 'tail -n 40 /var/log/secure'; do echo "$c: $(T "$c" | grep -ciE 'trova presa|sito06=|rifiutata: codice 7|I file e i servizi|di_chi: le unit') righe con la spiegazione"; done; }
for c in "$@"; do case $c in registro) registro;; i_*) ./SPOILER-interruzioni07.sh ${c#i_};; *) ./SPOILER-casi07.sh $c;; esac; done; echo "FINE CORRETTO [$(date +%T)]"
