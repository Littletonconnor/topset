#!/usr/bin/env bash
# Runs a command that talks to Apple, and runs it again when Apple's servers did not answer.
#
#   scripts/past-timeouts.sh <command> [arguments]
#
# Ends as the command did, or with 75 when the network failed every time. Xcode words a lost connection as a missing
# certificate and profile too, so a line about the network says what really happened. PAUSE is the seconds before the
# second try; the third waits three times as long.
set -uo pipefail

pause="${PAUSE:-60}"
said=$(mktemp)
trap 'rm -f "$said"' EXIT

for wait in "$pause" $((pause * 3)) none; do
  "$@" 2>&1 | tee "$said"
  status=${PIPESTATUS[0]}
  ((status == 0)) && exit 0
  grep -qE "The request timed out|The network connection was lost|appears to be offline" "$said" || exit "$status"
  [[ "$wait" == none ]] && exit 75
  echo "::warning::Apple's servers did not answer. Trying again in $wait seconds."
  sleep "$wait"
done
