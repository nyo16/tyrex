#!/bin/bash
set -euo pipefail

# Build a Linux NIF with the V8 archive selected by Cargo.lock.
TARGET="${1:?Usage: $0 <target>}"
PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

case "$TARGET" in
  x86_64-unknown-linux-gnu)  PLATFORM="linux/amd64" ;;
  aarch64-unknown-linux-gnu) PLATFORM="linux/arm64" ;;
  *) echo "Unsupported target: $TARGET"; exit 1 ;;
esac

OUTPUT_DIR="/tmp/tyrex-nif-output"
mkdir -p "$OUTPUT_DIR"

docker run --rm \
  --platform "$PLATFORM" \
  -v "$PROJECT_DIR/native/tyrex":/build:ro \
  -v "$OUTPUT_DIR":/output \
  -v "tyrex-cargo-${TARGET}":/usr/local/cargo/registry \
  -e TARGET="$TARGET" \
  -e CARGO_TARGET_DIR=/work/target \
  -w /build \
  rust:1.98.1-bookworm bash -euc '
    apt-get update
    apt-get install -y --no-install-recommends libclang-dev pkg-config libglib2.0-dev
    cargo build --locked --release --target "$TARGET"
    cp "$CARGO_TARGET_DIR/$TARGET/release/libtyrex.so" "/output/libtyrex_${TARGET}.so"
  '

echo "Built $OUTPUT_DIR/libtyrex_${TARGET}.so"
