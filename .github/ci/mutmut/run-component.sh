#!/usr/bin/env bash
#
# This file is part of the Valkyrja Framework package.
#
# Copyright (c) 2016-present Melech Mizrachi
#
# Released under the MIT License. See LICENSE.md for details.
#
# ---------------------------------------------------------------------------
# Mutation test one component.
#
# mutmut changes the code of the component one small step at a time, and runs
# the tests that cover the changed function. A change that no test notices
# survives. The script exits 0 whatever the score, and fails only when mutmut
# itself fails.
#
# Writes three files to `build/<component>/` beside this script:
#
# - `mutmut.log` holds the output of the run.
# - `results.txt` holds the status of each change.
# - `unnoticed.diff` holds the diff of each change that no test noticed.
#
# Usage:
#
#     .github/ci/mutmut/run-component.sh container
# ---------------------------------------------------------------------------

set -euo pipefail

component="${1:?Usage: run-component.sh <component>}"

mutmut_dir="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$mutmut_dir/../../.." && pwd)"

if [[ ! "$component" =~ ^[a-z_]+$ || ! -d "$root/src/valkyrja/$component" ]]; then
  echo "$component is not a component of src/valkyrja."
  exit 1
fi

build="$mutmut_dir/build/$component"
mutmut=(uv run -q --project .github/ci/mutmut mutmut)

cd "$root"
rm -rf "$build" mutants
mkdir -p "$build"
touch "$build/unnoticed.diff"

status=0
"${mutmut[@]}" run "valkyrja.$component.*" 2>&1 | tee "$build/mutmut.log" || status=$?
"${mutmut[@]}" results --all true | sed -n "/valkyrja\.$component\./p" > "$build/results.txt"

if [[ "$status" -ne 0 ]]; then
  # mutmut fails as well when it read the code and the component holds nothing to change
  if grep -q "files mutated" "$build/mutmut.log" && [[ ! -s "$build/results.txt" ]]; then
    echo "$component holds no code to mutate."
    exit 0
  fi

  exit "$status"
fi

while IFS=: read -r name status; do
  case "$status" in
    " survived" | " no tests") "${mutmut[@]}" show "${name// /}" >> "$build/unnoticed.diff" ;;
    *) ;;
  esac
done < "$build/results.txt"
