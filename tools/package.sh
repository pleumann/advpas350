#!/bin/bash
# Packs builds into zip files for a release, each with the game, its data
# files and a short README.txt.  -> build/release/
#
# usage: tools/package.sh [<target>...]   (after the builds, ideally tested)
#
# The targets are named after the compiler and the platform:
#
#   tp-cpm       CP/M, Turbo Pascal 3            -> advpas350-tp-cpm.zip
#   tp-dos       MS-DOS, Turbo Pascal 5.5        -> advpas350-tp-dos.zip
#   pasta-agon   Agon Light, PASTA/80            -> advpas350-pasta-agon.zip
#   pasta-next   ZX Spectrum Next, PASTA/80      -> advpas350-pasta-next.zip
#   pasta-cpm    CP/M, PASTA/80                  -> advpas350-pasta-cpm.zip
#   pasta-msx1   MSX with MSX-DOS 1, PASTA/80    -> advpas350-pasta-msx1.zip
#   pasta-msx2   MSX2 with MSX-DOS 2, PASTA/80   -> advpas350-pasta-msx2.zip
#   fpc          the host, Free Pascal           -> advpas350-fpc-<system>.zip
#
# The default is all of them. <system> depends on the system the fpc version
# was built on: macos (universal binary) or macos-arm64, linux-x86_64,
# linux-arm64 or windows.

set -e
. "$(dirname "$0")/common.sh"
OUT="$BUILD/release"
mkdir -p "$OUT"

URL=https://github.com/pleumann/advpas350

# Zips a directory inside $OUT (zip isn't available everywhere, e.g. not in
# Git Bash on Windows, so Python's zipfile is the fallback).
makezip() {
  rm -f "$OUT/$1.zip"
  if command -v zip > /dev/null; then
    (cd "$OUT" && zip -qr "$1.zip" "$1")
  else
    (cd "$OUT" && "$PYTHON" -m zipfile -c "$1.zip" "$1")
  fi
}

# package <build dir> <name> <system> <compiler> <files> <how to run>
package() {
  local dir="$OUT/advpas350-$2"
  [ -d "$BUILD/$1" ] || { echo "build/$1 not found, run its build.sh first"; exit 1; }
  rm -rf "$dir"
  mkdir -p "$dir"
  cp -R $5 "$dir/"
  {
    echo "Colossal Cave Adventure (350 points) for $3"
    echo
    echo "Barry C. Breen's \"Adventures in Pascal\" (OMSI Pascal, RSX-11M," \
      "1980-1983), ported to $3 and compiled with $4. Sources, documentation" \
      "and versions for other platforms and compilers:" |
      fold -s -w 76 | sed 's/ *$//'
    cat <<EOF

  $URL

$6

An optional number on the command line is used as the random seed, so the
same number gives the same game (e.g. "advent 1234"). The game keeps up to
three suspended games in ADVWIZ.DTA.
EOF
  } > "$dir/README.txt"
  perl -pi -e 's/\r?\n/\r\n/' "$dir/README.txt"
  makezip "advpas350-$2"
  rm -rf "$dir"
  echo "build/release/advpas350-$2.zip"
}

package_fpc() {
  local arch name system how
  arch=$(uname -m)
  [ "$arch" = aarch64 ] && arch=arm64
  case $(uname -s) in
    Darwin)
      if [ "$(lipo -archs "$BUILD/fpc/advent" 2>/dev/null | wc -w)" -gt 1 ]; then
        name=macos
        system="macOS (Apple Silicon and Intel)"
      else
        name=macos-$arch
        system="macOS ($arch)"
      fi
      how="Unzip, open a terminal in the directory and type \"./advent\". The
program isn't signed or notarized, so macOS may refuse to run it at first.
Then remove the quarantine flag with \"xattr -d com.apple.quarantine advent\"
or allow it under System Settings, Privacy & Security."
      ;;
    Linux)
      name=linux-$arch
      system="Linux ($arch)"
      how="Unzip, open a terminal in the directory and type \"./advent\"."
      ;;
    MINGW*|MSYS*|CYGWIN*)
      name=windows
      system="Windows"
      how="Unzip, open a command prompt in the directory and type \"advent\"."
      ;;
    *)
      echo "Unknown system $(uname -s), fpc not packaged"
      return
      ;;
  esac
  package fpc "fpc-$name" "$system" "Free Pascal" "$BUILD/fpc/advent* $BUILD/fpc/*.DTA" "$how
The game opens its data files without a path, so it must be started from
that directory."
}

TARGETS="tp-cpm tp-dos pasta-agon pasta-next pasta-cpm pasta-msx1 pasta-msx2 fpc"

for t in ${*:-$TARGETS}; do
  case $t in
    tp-cpm)
      package tp-cpm tp-cpm "CP/M (Z80)" "Turbo Pascal 3" \
        "$BUILD/tp-cpm/advent.com $BUILD/tp-cpm/*.dta" \
"Copy all files to a CP/M disk and type \"advent\". Needs a Z80 and a TPA up
to at least \$E800 (Turbo Pascal 3 end address)."
      ;;
    tp-dos)
      package tp-dos tp-dos "MS-DOS" "Turbo Pascal 5.5" \
        "$BUILD/tp-dos/advent.exe $BUILD/tp-dos/*.dta" \
"Copy all files into one directory, change into it and type \"advent\"."
      ;;
    pasta-agon)
      package pasta-agon pasta-agon "the Agon Light" "PASTA/80" \
        "$BUILD/pasta-agon/advent.bin $BUILD/pasta-agon/advent.ovr $BUILD/pasta-agon/*.dta" \
"Copy all files into one directory on the SD card, change into it and type
\"advent\". The game opens its data files without a path, so it must be
started from that directory. Needs MOS 3."
      ;;
    pasta-next)
      package pasta-next pasta-next "the ZX Spectrum Next" "PASTA/80" \
        "$BUILD/pasta-next/advent.run" \
"Copy the directory advent.run (including all files in it) to the SD card and
select it in the Next's file browser. A directory ending in .run starts its
BASIC loader automatically (press Symbol Shift + Enter to see its contents
instead). The data files (*.DTA) must stay in advent.run, since the game
opens them without a path. The game runs at 28 MHz and uses the Next's extra
RAM for overlays. There is no command line on the Next, so the random seed
below doesn't apply there."
      ;;
    pasta-cpm)
      package pasta-cpm pasta-cpm "CP/M (Z80)" "PASTA/80" \
        "$BUILD/pasta-cpm/advent.com $BUILD/pasta-cpm/advent.o?? $BUILD/pasta-cpm/*.dta" \
"Copy all files to a CP/M disk and type \"advent\". Needs a Z80 and a TPA up
to at least \$B000. The overlays (ADVENT.O00 to ADVENT.O07) are loaded from
the current drive whenever they are needed."
      ;;
    pasta-msx1)
      package pasta-msx1 pasta-msx1 "MSX with MSX-DOS 1" "PASTA/80" \
        "$BUILD/pasta-msx1/advent.com $BUILD/pasta-msx1/advent.o?? $BUILD/pasta-msx1/*.dta" \
"Copy all files into one directory of a disk, change into it and type
\"advent\". Runs on any MSX with MSX-DOS 1, MSX-DOS 2 or Nextor. The overlays
(ADVENT.O00 to ADVENT.O07) are loaded from disk whenever they are needed.
The texts are wrapped at word boundaries to the current screen width (as set
with WIDTH or MODE). On an MSX2 with MSX-DOS 2, \"MODE 80\" before starting
the game shows them as they are."
      ;;
    pasta-msx2)
      package pasta-msx2 pasta-msx2 "MSX2 with MSX-DOS 2" "PASTA/80" \
        "$BUILD/pasta-msx2/advent.com $BUILD/pasta-msx2/advent.o?? $BUILD/pasta-msx2/*.dta" \
"Copy all files into one directory of a disk, change into it and type
\"advent\". Needs an MSX2 with MSX-DOS 2 or Nextor and a memory mapper with
enough free RAM, since all overlays (ADVENT.O00 to ADVENT.O07) are loaded into
RAM when the game starts. The game switches to 80 columns."
      ;;
    fpc)
      package_fpc
      ;;
    *)
      echo "Unknown target $t ($TARGETS)"
      exit 1
      ;;
  esac
done
