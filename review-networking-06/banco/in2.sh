#!/usr/bin/env bash
# in2.sh <log> <comando...>: come banco2.sh, dentro il secondo banco già acceso da secondo-banco.sh (che tiene viva una sleep 100000)
cd "$(dirname "$0")"; p=$(pgrep -fx 'sleep 100000' | head -1); [ -n "$p" ] || { echo "il secondo banco non è acceso" >&2; exit 1; }
export VBOXSIM_DIR=${LAV:?}/rete-b
exec nsenter -t "$p" -n -p -m --wd="$PWD" ./banco2.sh "$@"
