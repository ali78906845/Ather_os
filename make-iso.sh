#!/usr/bin/env bash
set -euo pipefail

KERNEL_BIN="target/x86_64-unknown-none/release/aether-kernel"
ISO_OUT="aether-os-phase0.iso"
WORK_DIR="target/iso-work"

test -s "${KERNEL_BIN}"

rm -rf "${WORK_DIR}"
mkdir -p "${WORK_DIR}/iso/boot"
cp "${KERNEL_BIN}" "${WORK_DIR}/iso/boot/aether-kernel.elf"

xorriso -as mkisofs \
  -R -J \
  -V "AETHER_OS_P0" \
  -o "${ISO_OUT}" \
  "${WORK_DIR}/iso"

ls -lh "${KERNEL_BIN}" "${ISO_OUT}"
xorriso -indev "${ISO_OUT}" -find

SIZE_BYTES=$(stat -c%s "${ISO_OUT}")
if [ "${SIZE_BYTES}" -lt 102400 ]; then
  echo "ERROR: ISO is too small (${SIZE_BYTES} bytes); kernel missing!" >&2
  exit 1
fi

sha256sum "${ISO_OUT}" > "${ISO_OUT}.sha256"
