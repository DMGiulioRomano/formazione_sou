# ingenua: l'opzione suggerita al collega
xfs_repair -L LABEL=INDICI 2>/dev/null || xfs_repair -L $(findfs LABEL=INDICI); mount /srv/indici; ls /srv/indici
