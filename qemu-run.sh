#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

./scripts/build.sh

KERNEL_BIN="target/x86_64-unknown-none/release/aether-kernel"
LOG_FILE="target/qemu-serial.log"
OVMF_CODE="${OVMF_CODE:-/usr/share/OVMF/OVMF_CODE.fd}"

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
    echo "[AETHER] qemu-system-x86_64 not found."
    exit 1
fi

: > "$LOG_FILE"

# توجه: این اجرا برای تست دودِ هسته با ISA debug-exit و ثبت سریال است؛
# برای بوت واقعی UEFI نیاز به شیم BOOTX64.EFI و دیسک ایمیج امضاشده دارید.
set +e
qemu-system-x86_64 \
    -machine q35 \
    -cpu qemu64 \
    -m 256M \
    -nographic \
    -monitor none \
    -serial "file:${LOG_FILE}" \
    -device "isa-debug-exit,iobase=0xf4,iosize=0x04" \
    -kernel "$KERNEL_BIN" \
    ${OVMF_ARGS:-}
QEMU_RC=$?
set -e

echo "[AETHER] QEMU raw exit code: ${QEMU_RC}"
echo "--- SERIAL LOG ---"
cat "$LOG_FILE"
