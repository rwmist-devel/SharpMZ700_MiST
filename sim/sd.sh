#!/bin/bash
# The Quick Disk, the floppy drives and user_io_sd with a model of the firmware, at random: programs that
# write, resets and disks that change at any moment. No write can go to the card, to an image without a
# file, or to another disk.
#   DSK=disk.dsk sim/sd.sh /tmp/sd [seeds]
set -e
cd "$(dirname "$0")/.."
OUT="${1:-$(mktemp -d)}"; mkdir -p "$OUT"; P="$PWD"
sed "s/1'bZ/1'b1/" rtl/user_io_sd.v > "$OUT/user_io_sd.v"
verilator --cc --exe --build -j 2 -O3 --x-assign unique --x-initial unique -Wno-fatal -Wno-lint -Wno-style \
    -Wno-MULTIDRIVEN -Wno-BLKANDNBLK -Wno-COMBDLY --top-module sd_tb --Mdir "$OUT/obj" -CFLAGS "-O3 -march=native" \
    "$P/sim/sd_tb.sv" "$OUT/user_io_sd.v" rtl/quickdisk.sv rtl/floppy.sv rtl/sd_mux.sv "$P/sim/sd_tb.cpp" > "$OUT/log" 2>&1
for s in $(seq ${2:-3}); do "$OUT/obj/Vsd_tb" $s 30 releases/BASIC.QD "${DSK:?a DSK image of a floppy disk}"; done
