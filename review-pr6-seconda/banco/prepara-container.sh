#!/usr/bin/env bash
# Prepara un container nuovo per la review della PR 6 (rilanciabile).
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq --no-install-recommends \
  shellcheck iproute2 tcpdump make git curl bzip2 jq python3 \
  iputils-ping openssh-client openssh-server netcat-openbsd \
  qemu-system-x86 qemu-utils cloud-image-utils genisoimage \
  bridge-utils procps psmisc xz-utils file poppler-utils
mkdir -p /var/tmp/review-pr6-v2
# Versioni
{
  shellcheck --version | sed -n 2p
  ip -V
  tcpdump --version 2>&1 | head -1
  qemu-system-x86_64 --version | head -1
  make --version | head -1
  bash --version | head -1
} | tee /var/tmp/review-pr6-v2/versioni.txt
