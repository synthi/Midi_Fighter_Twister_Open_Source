#!/bin/sh
# Build MFT firmware on Linux/macOS with avr-gcc (tested: gcc-avr 7.3.0 on Ubuntu).
# Usage: ./build_firmware.sh <path-to-firmware-repo-root> [outdir]
# Needs: gcc-avr avr-libc binutils-avr  (brew: avr-gcc)
set -e
REPO="$1"; OUT="${2:-build}"; SRC="$REPO/src"; mkdir -p "$OUT/obj" "$OUT/shim"
# Source uses #include <ASF.H> (Windows is case-insensitive): shim it.
ln -sf "$(cd "$SRC" && pwd)/asf.h" "$OUT/shim/ASF.H"
cd "$SRC"
INC=$(find ASF/common ASF/xmega LUFA -type d | sed 's/^/-I/' | tr '\n' ' ')
FL="-I../$OUT/shim -DF_USB=48000000UL -DF_CPU=32000000UL -DBOARD=USER_BOARD -DUSE_LUFA_CONFIG_HEADER -DARCH=ARCH_XMEGA -I. -Iconfig -IASF/common/boards -IASF/common/boards/user_board $INC -Os -ffunction-sections -fdata-sections -mmcu=atxmega128a4u -mrelax -std=gnu99 -fno-strict-aliasing -w"
rm -f "../$OUT"/obj/*.o
for f in $(find . -name "*.c"); do avr-gcc $FL -c "$f" -o "../$OUT/obj/$(echo "$f" | tr '/.' '__').o"; done
for f in $(find . -name "*.s"); do avr-gcc -x assembler-with-cpp -c -mmcu=atxmega128a4u -mrelax -DBOARD=USER_BOARD -I. -Iconfig $INC "$f" -o "../$OUT/obj/$(echo "$f" | tr '/.' '__')_s.o"; done
avr-gcc -mmcu=atxmega128a4u -Wl,--gc-sections -mrelax "../$OUT"/obj/*.o -o "../$OUT/mft.elf"
avr-objcopy -O ihex -R .eeprom -R .fuse -R .lock -R .signature -R .user_signatures "../$OUT/mft.elf" "../$OUT/mft.hex"
avr-size "../$OUT/mft.elf"
echo "RAM limit 8192 B (data+bss), flash 131072 B. Baseline 20261001: text 50402 data 286 bss 7230."
