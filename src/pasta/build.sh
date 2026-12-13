#!/bin/bash
# Builds the PASTA/80 versions, all with overlays:
#
#   Agon             -> build/pasta-agon/
#   ZX Spectrum Next -> build/pasta-next/advent.run/
#   CP/M             -> build/pasta-cpm/
#   MSX (MSX-DOS 1)  -> build/pasta-msx1/
#   MSX2 (MSX-DOS 2) -> build/pasta-msx2/
#
# The data files (*.DTA) are created by ADVFLS, compiled for CP/M and run
# under tnylpo, and checked against the original 1983 RSX files. All versions
# use the same data files.
#
# Needs pasta80 (PASTA) and tnylpo.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../tools/common.sh"
DTA="$BUILD/pasta-dta"
rm -rf "$BUILD"/pasta-*
mkdir -p "$DTA"

echo "=== PASTA/80: data files"
TMP=$(mktemp -d)
compile --cpm --release "$HERE/advfls.pas"
mv "$HERE/advfls.com" "$TMP/"
cp "$DAT" "$TMP/adventur.dat"
(cd "$TMP" && tnylpo advfls > advfls.log)
"$PYTHON" "$ROOT/tools/verify-data.py" "$ROOT/original/files" "$TMP"
cp "$TMP"/*.dta "$DTA/"
rm -rf "$TMP"

# game <dir> <description> <options>...: compiles the game into
# build/<dir>, together with the data files.
game() {
  local dir="$BUILD/$1"
  echo "=== $2 (PASTA/80): game"
  shift 2
  mkdir -p "$dir"
  compile "$@" --release "$HERE/advent.pas"
  # advent.bin and advent.ovr (Agon) or advent.com and advent.o00 etc.
  for f in "$HERE"/advent.bin "$HERE"/advent.ovr "$HERE"/advent.com \
           "$HERE"/advent.o[0-9][0-9]; do
    if [ -e "$f" ]; then mv "$f" "$dir/"; fi
  done
  cp "$DTA"/*.dta "$dir/"
}

game pasta-agon "Agon" --agon --ovr

# The Next's resident part only fits if the program starts at $6000. The
# .run directory gets the data files, since the game opens them without a
# path.
echo "=== Spectrum Next (PASTA/80): game"
mkdir -p "$BUILD/pasta-next"
compile --zxnext --ovr --dir --start 0x6000 --release "$HERE/advent.pas"
mv "$HERE/advent.run" "$BUILD/pasta-next/"
cp "$DTA"/*.dta "$BUILD/pasta-next/advent.run/"

# On CP/M the overlays are loaded from disk into the 8K below the end
# address. The game needs about 25K of code, 7.2K of heap and 1K of stack,
# so with an end address of $AFFF it also runs on systems with a TPA of only
# 44K.
game pasta-cpm "CP/M" --cpm --ovr --end 0xAFFF

# MSX-DOS 1 loads the overlays from disk like CP/M, MSX-DOS 2 keeps them in
# RAM segments of the memory mapper.
game pasta-msx1 "MSX" --msx1 --ovr
game pasta-msx2 "MSX2" --msx2 --ovr

rm -rf "$DTA"
