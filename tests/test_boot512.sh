#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
mkdir -p build

# 1. Assemble 16-bit bare-metal boot sector at 0x7C00
as --32 boot/sector.s -o build/sector.o
ld -m elf_i386 -Ttext 0x7c00 -e _boot512_entry --nmagic build/sector.o -o build/sector.elf
objcopy -O binary -j .text build/sector.elf build/sector.bin
CODE_SZ=$(stat -c%s build/sector.bin)
echo "Raw 16-bit boot sector code: ${CODE_SZ} bytes (limit: 510)"

# 2. Build & stamp 512-byte bootable image via pure-asm boot512
./build/boot512 build/sector.bin build/boot512.img

# 3. Verify exact 512-byte size and 0x55AA BIOS boot signature
IMG_SZ=$(stat -c%s build/boot512.img)
test "$IMG_SZ" -eq 512
SIG=$(od -An -tx1 -j 510 -N 2 build/boot512.img | tr -d ' \n')
test "$SIG" = "55aa"
echo "✓ Image size = 512 bytes, tail signature = 0x55AA"

# 4. Verify strict >510 byte overflow rejection
dd if=/dev/zero of=build/too_big.bin bs=1 count=511 2>/dev/null
if ./build/boot512 build/too_big.bin build/bad.img 2>/dev/null; then
  echo "ERROR: expected rejection of 511-byte boot sector!"
  exit 1
fi
echo "✓ Overflow rejection verified (511 bytes rejected)"

# 5. Live bare-metal BIOS boot in QEMU (if qemu-system-x86_64 is installed)
if command -v qemu-system-x86_64 >/dev/null 2>&1; then
  QEMU_OUT=$(timeout 4 qemu-system-x86_64 \
    -drive format=raw,file=build/boot512.img \
    -display none -serial stdio -no-reboot 2>/dev/null || true)
  echo "$QEMU_OUT" | grep -q "boot512: pure GAS bare-metal BIOS boot OK!"
  echo "✓ Live QEMU BIOS boot verified: 'boot512: pure GAS bare-metal BIOS boot OK!'"
else
  echo "⚠ qemu-system-x86_64 not installed; skipped live QEMU boot check"
fi
