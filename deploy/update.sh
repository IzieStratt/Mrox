#!/usr/bin/env bash
# Pull the latest commit and restart Mrox only if something the live bot uses changed.
# Run by mrox-update.timer; safe to run by hand.
# Live Rust unit (mrox-rust): restarts when rust/ changed and the rebuilt binary differs, or config.yaml changed.
# Live TypeScript unit (mrox): restarts when test.ts, package files or config.yaml changed.
set -euo pipefail
cd "$(dirname "$0")/.."

git fetch --quiet origin
LOCAL=$(git rev-parse HEAD)
REMOTE=$(git rev-parse '@{u}')
[ "$LOCAL" = "$REMOTE" ] && exit 0

echo "Updating $LOCAL -> $REMOTE"
changed() { ! git diff --quiet "$LOCAL" "$REMOTE" -- "$@"; }
git pull --ff-only --quiet

if systemctl is-active --quiet mrox-rust; then
  unit=mrox-rust
  restart=0
  changed config.yaml && restart=1
  # The release binary is built by .github/workflows/build-mrox-rust.yml and published to the
  # rust-latest release. The server downloads it and checks the sha256 instead of compiling.
  bin=rust/target/release/mrox
  base=https://github.com/IzieStratt/Mrox/releases/download/rust-latest
  tmp=$(mktemp -d)
  before=$(sha256sum "$bin" 2>/dev/null | cut -d' ' -f1 || true)
  if curl -fsSL -o "$tmp/mrox-linux-x86_64" "$base/mrox-linux-x86_64" \
     && curl -fsSL -o "$tmp/mrox-linux-x86_64.sha256" "$base/mrox-linux-x86_64.sha256" \
     && (cd "$tmp" && sha256sum -c --quiet mrox-linux-x86_64.sha256); then
    mkdir -p "$(dirname "$bin")"
    install -m 755 "$tmp/mrox-linux-x86_64" "$bin"
    [ "$(sha256sum "$bin" | cut -d' ' -f1)" != "$before" ] && restart=1
  else
    echo "could not fetch a verified binary from $base; keeping the running binary"
  fi
  rm -rf "$tmp"
else
  unit=mrox
  restart=0
  if changed package-lock.json; then
    npm ci --no-audit --no-fund
    restart=1
  fi
  changed test.ts package.json config.yaml && restart=1
fi

if [ "$restart" = 1 ]; then
  sudo -n systemctl restart "$unit"
  echo "Restarted $unit at $(git rev-parse --short HEAD)"
else
  echo "Pulled $(git rev-parse --short HEAD); nothing $unit uses changed, not restarting"
fi
