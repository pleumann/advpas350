#!/bin/bash
# Plays the 350 point walkthrough with the CP/M version under tnylpo (random
# seed 1234) and compares the transcript with tests/expected.txt.
# -> build/test/tp-cpm.*
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../tools/common.sh"
need_build "$BUILD/tp-cpm"
mkdir -p "$BUILD/test"
# A copy, so the game starts with a fresh ADVWIZ.DTA (no saved games).
TMP=$(mktemp -d)
cp "$BUILD"/tp-cpm/* "$TMP/"
(cd "$TMP" && tnylpo -b advent $SEED < "$WALK" > "$BUILD/test/tp-cpm.txt")
rm -rf "$TMP"
check tp-cpm
