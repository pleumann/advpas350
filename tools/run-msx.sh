#!/bin/bash
# Runs an MSX build of the game headless in openMSX, with the given input file
# redirected to it, and prints the printer output. The game has to be
# compiled with --printer, since there is no other way to get the screen
# output out of openMSX.
#
# usage: tools/run-msx.sh <com-file> <input-file> [<arguments>...]
#
# The overlays (.o00 etc.) and .DTA files are taken from the directory of the
# .COM file. The disk is a directory with Nextor (NEXTOR.SYS, COMMAND2.COM),
# the game and an AUTOEXEC.BAT that starts it with the input redirected and
# then quits openMSX with a write to port $2E (QUIT.COM). A fresh copy of
# ADVWIZ.DTA is used for every run, so there are no saved games around unless
# the input creates them.
#
# The game reads its input through MSX-DOS, so it isn't echoed to the
# printer. Use tools/echo-input.py to insert it into the transcript.

. "$(dirname "$0")/common.sh"
COM=$1
INPUT=$2
shift 2
DIR=$(dirname "$COM")
NAME=$(basename "$COM" .com | tr a-z A-Z)
DISK=$(mktemp -d)
LOG=$(mktemp)

cp "$NEXTOR/NEXTOR.SYS" "$NEXTOR/COMMAND2.COM" "$DISK/"
# openMSX shows the directory as a disk with upper case 8.3 names.
for f in "$COM" "$DIR"/*.o[0-9][0-9] "$DIR"/*.dta; do
  [ -e "$f" ] && cp "$f" "$DISK/$(basename "$f" | tr a-z A-Z)"
done
crlf "$INPUT" "$DISK/INPUT.TXT"
printf '\xd3\x2e\xc9' > "$DISK/QUIT.COM"   # out ($2e),a; ret
printf '%s %s <INPUT.TXT\r\nQUIT\r\n' "$NAME" "$*" > "$DISK/AUTOEXEC.BAT"

# Without throttling and rendering, the walkthrough takes a few seconds. The
# timeout ends a run that got stuck.
# shellcheck disable=SC2086
"$OPENMSX" $MSXARGS -diska "$DISK" \
  -command 'set renderer none' \
  -command 'set throttle off' \
  -command 'set fullspeedwhenloading on' \
  -command 'debug watchpoint create -type write_io -address 0x2e -command exit' \
  -command 'after realtime 300 exit' \
  -command "set printerlogfilename {$LOG}" \
  -command 'plug printerport logger' > /dev/null 2>&1

cat "$LOG"
rm -f "$LOG"
rm -rf "$DISK"
