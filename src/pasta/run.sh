#!/bin/bash
# Runs a PASTA/80 version in its build directory, so saved games are kept
# there. Further arguments are passed to the game, e.g. a random seed.
#
# usage: src/pasta/run.sh [agon|cpm|msx1|msx2] [<seed>]   (default: agon)
#
#   agon   in the Fab Agon CLI emulator, leave it with Ctrl-C
#   cpm    under tnylpo
#   msx1   in openMSX, with the build directory as disk (Nextor is copied
#   msx2   into it, and an AUTOEXEC.BAT that starts the game)
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../tools/common.sh"
T=agon
case $1 in agon|cpm|msx1|msx2) T=$1; shift ;; esac
DIR="$BUILD/pasta-$T"
need_build "$DIR"
case $T in
  agon)
    { echo "advent $*"; cat; } |
      "$AGON_CLI" --mos "$FAB/firmware/mos_platform.bin" --sdcard "$DIR" -u
    ;;
  cpm)
    cd "$DIR" && exec tnylpo advent "$@"
    ;;
  msx*)
    cp "$NEXTOR/NEXTOR.SYS" "$NEXTOR/COMMAND2.COM" "$DIR/"
    printf 'ADVENT %s\r\n' "$*" > "$DIR/AUTOEXEC.BAT"
    # shellcheck disable=SC2086
    exec "$OPENMSX" $MSXARGS -diska "$DIR"
    ;;
esac
