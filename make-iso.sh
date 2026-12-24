#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

./scripts/build.sh

KERNEL_BIN="target/x86_64-unknown-none/release/aether-kernel"
ISO_STAGE="target/iso-stage"
ESP_IMG="target/esp.img"
OUT_ISO="target/aether-os-phase0.iso"

rm -rf "$ISO_STAGE" "$ESP_IMG" "$OUT_ISO"
mkdir -p "$ISO_STAGE/EFI/BOOT" "$ISO_STAGE/AETHER"

cp "$KERNEL_BIN" "$ISO_STAGE/AETHER/kernel.elf"
cp target/aether-kernel.sha256 "$ISO_STAGE/AETHER/kernel.sha256"

# اگر شیم UEFI واقعی در مسیر UEFI_SHIM قرار داده شده باشد، به عنوان BOOTX64.EFI کپی می‌شود
if [ -n "${UEFI_SHIM:-}" ] && [ -f "$UEFI_SHIM" ]; then
    cp "$UEFI_SHIM" "$ISO_STAGE/EFI/BOOT/BOOTX64.EFI"
else
    echo "[AETHER] WARN: UEFI_SHIM not set; ISO will lack a real BOOTX64.EFI shim."
fi

# ساخت ایمیج FAT32 برای EFI System Partition (در صورت وجود ابزارها)
if command -v mkfs.vfat >/dev/null 2>&1; then
    dd if=/dev/zero of="$ESP_IMG" bs=1M count=16 status=none
    mkfs.vfat -F 32 "$ESP_IMG" >/dev/null
    if command -v mmd >/dev/null 2>&1 && command -v mcopy >/dev/null 2>&1; then
        mmd -i "$ESP_IMG" ::/EFI ::/EFI/BOOT ::/AETHER
        mcopy -i "$ESP_IMG" "$ISO_STAGE/AETHER/kernel.elf" ::/AETHER/kernel.elf
        mcopy -i "$ESP_IMG" "$ISO_STAGE/AETHER/kernel.sha256" ::/AETHER/kernel.sha256
        if [ -f "$ISO_STAGE/EFI/BOOT/BOOTX64.EFI" ]; then
            mcopy -i "$ESP_IMG" "$ISO_STAGE/EFI/BOOT/BOOTX64.EFI" ::/EFI/BOOT/BOOTX64.EFI
        fi
    fi
fi

if command -v xorriso >/dev/null 2>&1; then
    XORRISO_ARGS=(
        -as mkisofs
        -R -J
        -V "AETHER_OS_P0"
        -o "$OUT_ISO"
    )
    if [ -f "$ESP_IMG" ]; then
        cp "$ESP_IMG" "$ISO_STAGE/esp.img"
        XORRISO_ARGS+=(
            -e esp.img
            -no-emul-boot
            -isohybrid-gpt-basdat
        )
    fi
    XORRISO_ARGS+=("$ISO_STAGE")
    xorriso "${XORRISO_ARGS[@]}"
    sha256sum "$OUT_ISO" > "${OUT_ISO}.sha256"
    echo "[AETHER] Built ISO: $OUT_ISO"
    cat "${OUT_ISO}.sha256"
else
    echo "[AETHER] xorriso not found; install xorriso to generate ISO."
    exit 1
fi
