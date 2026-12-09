#!/usr/bin/env bash
# Prepara un container nuovo per la review della PR 6 (rilanciabile).
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq --no-install-recommends -o Dpkg::Options::=--force-confold \
  shellcheck iproute2 tcpdump make git curl bzip2 jq python3 \
  iputils-ping openssh-client openssh-server netcat-openbsd \
  qemu-system-x86 qemu-utils cloud-image-utils genisoimage \
  bridge-utils procps psmisc xz-utils file poppler-utils original-awk zsh
mkdir -p /var/tmp/review-pr6-v2
# NEWS e COMPAT di bash, NEWS di GNU Make: il container li esclude da /usr/share/doc
for p in bash make; do
  d=/var/tmp/review-pr6-v2/${p}doc
  mkdir -p "$d"
  (cd "$d" && apt-get download -qq "$p" && dpkg-deb -x "${p}"_*.deb x)
done
zcat /var/tmp/review-pr6-v2/bashdoc/x/usr/share/doc/bash/NEWS.gz > /var/tmp/review-pr6-v2/bashdoc/NEWS
zcat /var/tmp/review-pr6-v2/bashdoc/x/usr/share/doc/bash/COMPAT.gz > /var/tmp/review-pr6-v2/bashdoc/COMPAT
zcat /var/tmp/review-pr6-v2/makedoc/x/usr/share/doc/make/NEWS.gz > /var/tmp/review-pr6-v2/makedoc/NEWS
# Versioni
{
  shellcheck --version | sed -n 2p
  ip -V
  tcpdump --version 2>&1 | head -1
  qemu-system-x86_64 --version | head -1
  make --version | head -1
  bash --version | head -1
  original-awk -version
} | tee /var/tmp/review-pr6-v2/versioni.txt
