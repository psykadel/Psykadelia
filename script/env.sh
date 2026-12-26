# Source from the project root. No changes to shell profiles.
export RUSTUP_TOOLCHAIN=1.100.1
cargo_local() {
  local subcommand=$1
  shift
  "$cargo_bin" "$subcommand" --manifest-path engine/Cargo.toml "$@"
}

if [[ $OSTYPE == linux* ]]; then
  # Cloud images may prewarm a shared Rust cache beside the checkout.
  if [[ -x ../.cargo/bin/cargo && -d ../.rustup/toolchains ]]; then
    export CARGO_HOME="${CARGO_HOME:-$(dirname "$PWD")/.cargo}"
    export RUSTUP_HOME="${RUSTUP_HOME:-$(dirname "$PWD")/.rustup}"
  fi
  export PATH="${CARGO_HOME:-$HOME/.cargo}/bin:$PATH"
  command -v cargo >/dev/null || { echo "Cloud development requires Rust $RUSTUP_TOOLCHAIN." >&2; exit 1; }
  # A headless cloud image can have a Vulkan loader but no registered driver.
  # Use the installed SwiftShader ICD only when no driver has been selected.
  if [[ -z "${VK_DRIVER_FILES:-}${VK_ICD_FILENAMES:-}" && -r /usr/lib/chromium/vk_swiftshader_icd.json ]] &&
     ! compgen -G '/usr/share/vulkan/icd.d/*.json' >/dev/null &&
     ! compgen -G '/etc/vulkan/icd.d/*.json' >/dev/null; then
    export VK_DRIVER_FILES=/usr/lib/chromium/vk_swiftshader_icd.json
  fi
  cargo_bin=cargo
  return
fi

export CARGO_HOME="$PWD/.tools/cargo" RUSTUP_HOME="$PWD/.tools/rustup"
export MACOSX_DEPLOYMENT_TARGET=14.2
export RUSTC="$CARGO_HOME/bin/rustc" RUSTDOC="$CARGO_HOME/bin/rustdoc"
cargo_bin="$CARGO_HOME/bin/cargo"

# Keep the build machine's home directory out of Rust panic locations.
# Encoded flags keep paths with spaces intact.
export CARGO_ENCODED_RUSTFLAGS="--remap-path-prefix=$PWD=."
