#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source script/env.sh
mkdir -p .tools
if ! test -x "$CARGO_HOME/bin/rustup"; then
  url=https://static.rust-lang.org/rustup/dist/aarch64-apple-darwin/rustup-init
  curl -fsSL "$url" -o .tools/rustup-init
  curl -fsSL "$url.sha256" -o .tools/rustup-init.sha256
  (cd .tools && shasum -a 256 -c rustup-init.sha256)
  chmod +x .tools/rustup-init
  .tools/rustup-init -y --no-modify-path --profile minimal --default-toolchain 1.100.1
fi
"$CARGO_HOME/bin/rustup" which rustc >/dev/null || "$CARGO_HOME/bin/rustup" toolchain install 1.100.1 --profile minimal --no-self-update
cargo_local fetch --locked --target aarch64-apple-darwin
