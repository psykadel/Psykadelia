# Source from the project root. No changes to shell profiles or PATH.
export CARGO_HOME="$PWD/.tools/cargo" RUSTUP_HOME="$PWD/.tools/rustup"
export MACOSX_DEPLOYMENT_TARGET=14.2
export RUSTC="$CARGO_HOME/bin/rustc" RUSTDOC="$CARGO_HOME/bin/rustdoc"
cargo_local() { "$CARGO_HOME/bin/cargo" "$@" --manifest-path engine/Cargo.toml; }
export RUSTUP_TOOLCHAIN=1.100.1

# Keep the build machine's home directory out of Rust panic locations.
# Encoded flags keep paths with spaces intact.
export CARGO_ENCODED_RUSTFLAGS="--remap-path-prefix=$PWD=."
