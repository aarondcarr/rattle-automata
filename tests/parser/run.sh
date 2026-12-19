#!/bin/bash
# Runs the parser cases of anthropics/rattle#53 through a Rattle compiler.
#
#   tests/parser/run.sh PATH/TO/rattle/rattle
#
# Each .rt file here is one crate. The `mir` step parses it, bodies included. A file named
# *.control.rt has to be accepted. The other three are the issue's cases: expected.txt records
# what this compiler does with each today, and the run fails if that changes, either way.

set -euo pipefail
rattle_folder=$(realpath "${1:?give the path of the rattle/ folder of a Rattle checkout}")
compiler=$rattle_folder/build/rattle
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# The cases name `char`, `Copy` and `u8`, so they need core's interface.
"$compiler" interface --crate-name core --library-crates core \
  --output "$work/core.rti" --codegen-output "$work/core.rtc" "$rattle_folder/library/core/src/lib.rt"

failed=0
for file in *.rt; do
  if message=$("$compiler" mir --crate-name case --interface "$work/core.rti" \
      --codegen-interface "$work/core.rtc" --output "$work/case.rtm" "$file" 2>&1); then
    got=accepted
  else
    got="rejected: $(grep -m1 '^error' <<< "$message")"
  fi
  want=$(sed -n "s/^$file: //p" expected.txt)
  if [ "$got" = "$want" ]; then
    echo "ok    $file: $got"
  else
    echo "FAIL  $file: got '$got', expected '$want'"
    failed=1
  fi
done
exit $failed
