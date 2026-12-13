#!/bin/bash
# Compiles a program with CP/M Turbo Pascal 3 under tnylpo.
#
# usage: tools/tp3c.sh <dir> <main> [<builddir>]   (main without .pas)
#
# The sources are copied into the build directory (default <dir>/build-tp3)
# with CRLF line endings and a ^Z appended, which TP3 needs. The .COM file ends
# up there, too. Prints the compiler summary or the error message with file
# and line number.
#
# TP3END sets the end address of the program (hex, e.g. E400). By default TP3
# uses the one of the system it runs on, which under tnylpo is close to 64K.
#
# Uses TPC.COM, the command line variant of TURBO.COM, if it's in TP3DIR.
# Otherwise it remote-controls the TURBO.COM menu (adapted from
# AdvPas500/tools/tp3c.sh), which is much slower.

set -e
TP3DIR=${TP3DIR:-$HOME/Retro/tp3cpm}
SRC=$(cd "$1" && pwd)
MAIN=$(echo "$2" | tr 'A-Z' 'a-z')
BUILD=${3:-$SRC/build-tp3}

rm -rf "$BUILD"
mkdir -p "$BUILD"
for f in turbo.com turbo.msg turbo.ovr tpc.com; do
  [ -e "$TP3DIR/$f" ] && cp "$TP3DIR/$f" "$BUILD/"
done
for f in "$SRC"/*.pas; do
  b=$(basename "$f" | tr 'A-Z' 'a-z')
  perl -pe 's/\r?\n/\r\n/' "$f" > "$BUILD/$b"
  printf '\032' >> "$BUILD/$b"
done

cd "$BUILD"
if [ -e tpc.com ]; then
  # The line counter is updated with CRs, so only the last state remains.
  if tnylpo tpc "$MAIN" $TP3END > tp3.log 2>&1; then
    tr '\r' '\n' < tp3.log | grep -a -E 'lines|Code|Free|Data'
  else
    tr '\r' '\n' < tp3.log | grep -a -E 'Error|Syntax|Invalid|not found' || cat tp3.log
    exit 1
  fi
  exit 0
fi

# Y = load error messages, O C [E addr] Q = compile to .COM file (with end
# address), M = main file,
# C = compile; on error: ESC, ^K^D leaves the editor; Q = quit.
( printf 'Y'; sleep 1
  printf 'O'; sleep 0.3; printf 'C'; sleep 0.3
  [ -n "$TP3END" ] && { printf 'E%s\r' "$TP3END"; sleep 0.3; }
  printf 'Q'; sleep 0.3
  printf 'M%s\r' "$MAIN"; sleep 0.5
  printf 'C'; sleep "${TP3WAIT:-20}"
  printf '\033'; sleep 0.5; printf '\013\004'; sleep 0.5
  printf 'Q'; sleep 1 ) | tnylpo -b turbo > tp3.log 2>&1 || true

if grep -a -q 'Error [0-9]*:' tp3.log; then
  grep -a -o 'Error [0-9]*: [^.]*\.' tp3.log | head -1
  # Status line: line number printed at row 0, column 11 (ESC Y space +).
  LINE=$(perl -ne 'print "$1\n" if /\eY \+(\d+)/' tp3.log | head -1)
  FILE=$(perl -ne 'print "$1\n" if /\eY J([A-Z]:[A-Z0-9.]+)/' tp3.log | head -1)
  echo "File: $FILE  Line: $LINE"
  perl -ne 'print "> $1\n" if /\eE\eY.(.*?)\e/' tp3.log | head -1
  exit 1
else
  tr -d '\r' < tp3.log | grep -a -A8 'Compiling' | grep -a -v '^$'
  [ -e "$MAIN.com" ] || { echo "no .COM produced"; exit 1; }
fi
