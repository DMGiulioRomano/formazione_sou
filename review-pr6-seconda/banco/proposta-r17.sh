#!/usr/bin/env bash
set -euo pipefail
istantanea_esiste() { [[ " $HA " == *" $1 "* ]]; }
nome_libero() {
  local v con=()
  for v in "${scelte[@]}"; do
    istantanea_esiste "$v" "$1" && con+=("$v")
  done
  (( ${#con[@]} == 0 )) && return 0
  echo "Un'istantanea '$1' c'è già su: ${con[*]}." >&2
  echo "Se è di un tentativo fallito, toglila e rilancia:" >&2
  for v in "${con[@]}"; do
    echo "  VBoxManage snapshot $v delete $1" >&2
  done
  return 1
}
scelte=(net-arch net-rocky)
nome_libero prova
echo "passato con HA='$HA'"
