# source banco/env.sh: il kit della PR gira sul simulatore, con la rete in namespace
B="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$B/sim:$PATH" VBOXSIM_DIR=/var/tmp/review-pr6/sim VBOXSIM_NETNS=1
export PR=/home/user/pr6
