#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source script/env.sh
if [[ $OSTYPE == linux* ]]; then
  cargo_local fetch --locked --target "$(rustc -vV | awk '/^host:/ {print $2}')"
  exit
fi
mkdir -p .tools
if [[ ! -x "$CARGO_HOME/bin/rustup" ]]; then
  url=https://static.rust-lang.org/rustup/archive/1.29.3/aarch64-apple-darwin/rustup-init
  sha256=63752a1919a3a4793173ec70f8f212621a7ce38ba6a246095984482f4de20f9f
  curl --proto '=https' --proto-redir '=https' -fsSL "$url" -o .tools/rustup-init
  printf '%s  %s\n' "$sha256" .tools/rustup-init | shasum -a 256 -c -
  chmod +x .tools/rustup-init
  .tools/rustup-init -y --no-modify-path --profile minimal --default-toolchain "$RUSTUP_TOOLCHAIN"
fi
"$CARGO_HOME/bin/rustup" which rustc >/dev/null || "$CARGO_HOME/bin/rustup" toolchain install "$RUSTUP_TOOLCHAIN" --profile minimal --no-self-update
cargo_local fetch --locked --target aarch64-apple-darwin
