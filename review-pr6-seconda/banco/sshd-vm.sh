#!/usr/bin/env bash
# Avvia, dentro il namespace della VM $1, un sshd con il nome di macchina $1 (namespace UTS a parte)
ip netns exec "$1" unshare --uts sh -c "hostname $1; exec /usr/sbin/sshd -D -o PidFile=/run/sshd-$1.pid -o ListenAddress=0.0.0.0" >/dev/null 2>&1 &
