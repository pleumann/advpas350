#!/bin/bash
# Plays the 350 point walkthrough with the PASTA/80 versions (random seed
# 1234) and compares the transcripts with tests/expected.txt.
# -> build/test/pasta-*.*
#
# usage: src/pasta/test.sh [agon] [cpm] [msx1] [msx2]   (default: all)
#
#   agon   in the Fab Agon CLI emulator
#   cpm    under tnylpo
#   msx1   in openMSX (skipped if openMSX or Nextor aren't found)
#   msx2   the same
#
# There is no automatic test for the Next (no command line for the seed, no
# way to feed input to CSpect).
#
# The MSX tests compile the game once more with --printer, since openMSX can
# only capture printer output. With --printer, the game writes its texts as
# they are, without the word wrap for narrow screens.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../tools/common.sh"
mkdir -p "$BUILD/test"
FAILED=0

# msx <target>: tests the --<target> version in openMSX.
msx() {
  if [ -z "$OPENMSX" ] || [ ! -e "$NEXTOR/NEXTOR.SYS" ]; then
    echo "pasta-$1: openMSX or Nextor not found, skipped"
    return
  fi
  local tmp
  tmp=$(mktemp -d)
  cp "$HERE"/*.pas "$BUILD/pasta-$1"/*.dta "$tmp/"
  compile --$1 --ovr --printer --release "$tmp/advent.pas" > /dev/null
  "$ROOT/tools/run-msx.sh" "$tmp/advent.com" "$WALK" $SEED |
    "$PYTHON" "$ROOT/tools/echo-input.py" "$WALK" > "$BUILD/test/pasta-$1.txt"
  rm -rf "$tmp"
  check "pasta-$1" || FAILED=1
}

for t in ${*:-agon cpm msx1 msx2}; do
  need_build "$BUILD/pasta-$t"
  case $t in
    agon)
      "$ROOT/tools/run-agon.sh" "$BUILD/pasta-agon/advent.bin" "$WALK" $SEED \
        > "$BUILD/test/pasta-agon.txt"
      check pasta-agon || FAILED=1
      ;;
    cpm)
      # A copy, so the game starts with a fresh ADVWIZ.DTA (no saved games).
      TMP=$(mktemp -d)
      cp "$BUILD"/pasta-cpm/* "$TMP/"
      (cd "$TMP" && tnylpo -b advent $SEED < "$WALK" > "$BUILD/test/pasta-cpm.txt")
      rm -rf "$TMP"
      check pasta-cpm || FAILED=1
      ;;
    msx1|msx2)
      msx $t
      ;;
    *)
      echo "Unknown target $t (agon, cpm, msx1, msx2)"
      exit 1
      ;;
  esac
done
exit $FAILED
