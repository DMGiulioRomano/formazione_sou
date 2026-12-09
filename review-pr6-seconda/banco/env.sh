# source banco/env.sh — seconda review: il kit della PR gira sul simulatore
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6-v2/sim VBOXSIM_NETNS=1
export PR=/home/user/pr6
