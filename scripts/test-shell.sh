#!/bin/bash

set -euo pipefail

cd "$(dirname "$0")/.."

bash -n scripts/compare-versions.sh

assert_compare() {
    local expected=$1
    shift
    local actual
    actual=$(scripts/compare-versions.sh "$@")
    [ "$actual" = "$expected" ] || {
        printf 'expected: %s\nactual:   %s\n' "$expected" "$actual" >&2
        exit 1
    }
}

assert_compare '1.11.5.1 > 1.11.5' 1.11.5.1 1.11.5
assert_compare '1.11.5 = 1.11.5.0' 1.11.5 1.11.5.0
assert_compare '1.10.17.4.1 > 1.10.17.4' 1.10.17.4.1 1.10.17.4
assert_compare '0001.011.005 = 1.11.5' 0001.011.005 1.11.5
assert_compare '18446744073709551616 > 9999999999999999999' 18446744073709551616 9999999999999999999

if scripts/compare-versions.sh 'v1.11.5.1' 1.11.5 >/dev/null 2>&1; then
    echo 'prefixed version unexpectedly accepted' >&2
    exit 1
fi

if scripts/compare-versions.sh '1 2' 1.2 >/dev/null 2>&1; then
    echo 'split version unexpectedly accepted' >&2
    exit 1
fi

echo 'Shell checks passed.'
