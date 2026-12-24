#!/usr/bin/env bash
set -euo pipefail

TARGET="x86_64-unknown-none"
BIN="target/${TARGET}/release/aether-kernel"

cargo +nightly build \
  -Z build-std=core,compiler_builtins \
  -Z build-std-features=compiler-builtins-mem \
  --target "${TARGET}" \
  --release \
  -p aether-kernel

mkdir -p target
sha256sum "${BIN}" > target/aether-kernel.sha256
echo "Built: ${BIN}"
