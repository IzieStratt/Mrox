#!/usr/bin/env bash
# Install the latest Mrox Rust release binary. The binary is built by
# .github/workflows/build-mrox-rust.yml and published to the rust-latest release.
# Prints "updated" when rust/target/release/mrox changed, "unchanged" otherwise.
# Exits non-zero (and leaves the existing binary alone) if no verified binary could be fetched.
set -euo pipefail
cd "$(dirname "$0")/.."

bin=rust/target/release/mrox
asset=mrox-linux-$(uname -m)
base=https://github.com/IzieStratt/Mrox/releases/download/rust-latest
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

before=$(sha256sum "$bin" 2>/dev/null | cut -d' ' -f1 || true)
curl -fsSL -o "$tmp/$asset" "$base/$asset"
curl -fsSL -o "$tmp/$asset.sha256" "$base/$asset.sha256"
(cd "$tmp" && sha256sum -c --quiet "$asset.sha256")

mkdir -p "$(dirname "$bin")"
install -m 755 "$tmp/$asset" "$bin"
[ "$(sha256sum "$bin" | cut -d' ' -f1)" != "$before" ] && echo updated || echo unchanged
