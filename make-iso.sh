#!/usr/bin/env bash
set -euo pipefail

KERNEL_BIN="target/x86_64-unknown-none/release/aether-kernel"
ISO_OUT="aether-os-phase0.iso"
WORK_DIR="target/iso-work"

if [ ! -f "${KERNEL_BIN}" ]; then
  if [ -x "./build.sh" ]; then
    ./build.sh
  elif [ -x "./scripts/build.sh" ]; then
    ./scripts/build.sh
  else
    echo "Kernel binary missing and build.sh not found" >&2
    exit 1
  fi
fi

rm -rf "${WORK_DIR}"
mkdir -p "${WORK_DIR}/iso/boot"
cp "${KERNEL_BIN}" "${WORK_DIR}/iso/boot/aether-kernel.elf"

xorriso -as mkisofs \
  -R -J \
  -V "AETHER_OS_P0" \
  -o "${ISO_OUT}" \
  "${WORK_DIR}/iso"

sha256sum "${ISO_OUT}" > "${ISO_OUT}.sha256"
echo "ISO created: ${ISO_OUT}"
