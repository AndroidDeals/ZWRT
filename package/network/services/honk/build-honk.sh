#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
set -euo pipefail

package_dir=$(cd "$(dirname "$0")" && pwd)
cd "$1"
jobs=${HONK_BUILD_JOBS:-3}
export PATH="${CARGO_HOME:-$HOME/.cargo}/bin:$PATH"

stable=$(sed -n 's/^channel = "\([^"]*\)"/\1/p' rust-toolchain.toml)
nightly=$(sed -n 's/^channel = "\([^"]*\)"/\1/p' crates/honk-ebpf/rust-toolchain.toml)
target=aarch64-unknown-linux-musl
if ! rustup target list --toolchain "$stable" --installed | grep -Fx "$target" >/dev/null; then
    rustup toolchain install "$stable" --profile minimal --target "$target"
fi
if ! components=$(rustup component list --toolchain "$nightly" --installed) ||
    ! grep -qx rust-src <<< "$components" || ! grep -q '^llvm-tools-' <<< "$components"; then
    rustup toolchain install "$nightly" --profile minimal --component rust-src,llvm-tools
fi

source .github/ci/pins.env
host_arch=$(uname -m)
case $host_arch in
    x86_64) linker_sha=$BPF_LINKER_SHA256 ;;
    aarch64) linker_sha=d09ddd83303e9ab1443f51e0e284680154009646a3ce141c63d838ee61b73eb9 ;;
    *) echo 'Honk build requires a Linux x86_64 or AArch64 host' >&2; exit 1 ;;
esac
tools=$(mktemp -d)
trap 'rm -rf "$tools"' EXIT
curl -fsSL --retry 3 -o "$tools/bpf-linker.tar.zst" \
    "https://github.com/aya-rs/bpf-linker/releases/download/v$BPF_LINKER_VERSION/bpf-linker-$host_arch-unknown-linux-musl.tar.zst"
printf '%s  %s\n' "$linker_sha" "$tools/bpf-linker.tar.zst" | sha256sum -c -
zstd -dc "$tools/bpf-linker.tar.zst" | tar -xf - -C "$tools"
export PATH="$tools:$PATH"

export CARGO_BUILD_JOBS="$jobs" CMAKE_BUILD_PARALLEL_LEVEL="$jobs"
(
    cd crates/honk-ebpf
    cargo +"$nightly" build --locked --release -Zbuild-std=core --target bpfel-unknown-none
    ebpf=target/bpfel-unknown-none/release/honk-ebpf
    readelf -SW "$ebpf" > "$tools/ebpf-sections"
    grep -qE '[[:space:]]\.BTF[[:space:]]' "$tools/ebpf-sections"
    printf '%s' "$nightly" > "$ebpf.toolchain"
)

HONK_DOONA_DIR=$(bash ci/fetch-doona.sh)
export HONK_DOONA_DIR
export CC_aarch64_unknown_linux_musl="${HONK_TARGET_CROSS}gcc"
export CXX_aarch64_unknown_linux_musl="${HONK_TARGET_CROSS}g++"
export AR_aarch64_unknown_linux_musl="${HONK_TARGET_CROSS}ar"
export CARGO_TARGET_AARCH64_UNKNOWN_LINUX_MUSL_LINKER="$CC_aarch64_unknown_linux_musl"
export CMAKE_TOOLCHAIN_FILE_aarch64_unknown_linux_musl="$package_dir/musl-toolchain.cmake"
# Use the target musl headers for C bindings, even on x86_64 build hosts.
export BINDGEN_EXTRA_CLANG_ARGS_aarch64_unknown_linux_musl="--target=$target -nostdlibinc -isystem '$HONK_TOOLCHAIN_DIR/include'"
export CARGO_TARGET_AARCH64_UNKNOWN_LINUX_MUSL_RUSTFLAGS='-C target-feature=+crt-static -C link-self-contained=no -C link-arg=-static-libstdc++'
sysroot=$(rustc +"$stable" --print sysroot)
# Use the target's unwind archive without affecting host build-script linking.
unwind_dir="$sysroot/lib/rustlib/$target/lib/self-contained"
export GITHUB_REF="refs/tags/${HONK_BUILD_VERSION}"
export GIT_CEILING_DIRECTORIES="$(dirname "$PWD")"

# Keep the full Honk feature set while overriding upstream's speed-oriented
# package settings for the router image. Leave the eBPF build profile alone.
size_config=()
for crate in honk-netstack honk-io honk-xsk honk-datapath quiche honk-matcher honk-dns honk-core; do
    size_config+=(--config "profile.release-musl.package.$crate.opt-level=\"s\"")
done
cargo +"$stable" rustc --locked -p honk-core --bin honk-core --profile release-musl \
    --features ebpf,native-ui --target "$target" \
    --config 'profile.release-musl.lto="thin"' \
    --config 'profile.release-musl.codegen-units=8' \
    "${size_config[@]}" -- -L "native=$unwind_dir"
binary="target/$target/release-musl/honk-core"
readelf -l -d "$binary" > "$tools/honk-elf"
if grep -Eq 'INTERP|\(NEEDED\)' "$tools/honk-elf"; then
    echo 'Expected a statically linked Honk binary' >&2
    exit 1
fi
