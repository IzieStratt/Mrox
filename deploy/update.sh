#!/usr/bin/env bash
# Pull the latest commit and restart mrox-rust when its binary or config.yaml changed.
# Run by mrox-update.timer; safe to run by hand.
set -euo pipefail
cd "$(dirname "$0")/.."

git fetch --quiet origin
LOCAL=$(git rev-parse HEAD)
REMOTE=$(git rev-parse '@{u}')
[ "$LOCAL" = "$REMOTE" ] && exit 0

echo "Updating $LOCAL -> $REMOTE"
changed() { ! git diff --quiet "$LOCAL" "$REMOTE" -- "$@"; }
git pull --ff-only --quiet

restart=0
changed config.yaml && restart=1
if out=$(./deploy/fetch-binary.sh 2>&1); then
  [ "$out" = updated ] && restart=1
else
  echo "could not fetch a verified binary; keeping the running binary: $out"
fi

if [ "$restart" = 1 ]; then
  systemctl restart mrox-rust
  echo "Restarted mrox-rust at $(git rev-parse --short HEAD)"
else
  echo "Pulled $(git rev-parse --short HEAD); nothing mrox-rust uses changed, not restarting"
fi
