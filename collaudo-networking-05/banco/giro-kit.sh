#!/usr/bin/env bash
# I tre stati del banco insieme, ognuno nella sua rete. BIN32=1: con bash 3.2
cd "$(dirname "$0")"; s=${BIN32:+-bash32}
for t in assente lez04 arch2; do ( VBOXSIM_DIR=/var/tmp/kit05$s-$t timeout 110 unshare -mn sh -c 'mkdir -p /run/netns; mount -t tmpfs t /run/netns; ip link set lo up; exec ./kit.sh $0' $t > ../log/kit-$t$s.log 2>&1; echo "rc $?" >> ../log/kit-$t$s.log ) & done; wait; wc -l ../log/kit-*$s.log
