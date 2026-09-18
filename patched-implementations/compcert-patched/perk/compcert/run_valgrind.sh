#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
parameter=${1:-perk-3-short}
backend=${2:-aes_keccak}
variant=${3:-ref-compcert-O}
binary="$script_dir/build/$backend/$parameter/$variant/perk-sign-valgrind"

if ! ulimit -s unlimited 2>/dev/null; then
    echo "warning: could not raise the process stack limit" >&2
fi

if [ ! -x "$binary" ]; then
    echo "missing binary: $binary" >&2
    echo "build that variant with build_variants.py first" >&2
    exit 2
fi

if command -v nm >/dev/null 2>&1; then
    if ! nm "$binary" 2>/dev/null | grep -q 'perk_timecop_unpoison'; then
        echo "stale Valgrind binary without PERK declassification hooks: $binary" >&2
        echo "rebuild that variant with the current build_variants.py" >&2
        exit 2
    fi
fi

exec valgrind \
    --tool=memcheck \
    --track-origins=yes \
    --read-var-info=yes \
    --leak-check=no \
    --num-callers=50 \
    --max-stackframe=13743760 \
    --main-stacksize=18388608 \
    --error-exitcode=99 \
    -s \
    "$binary"
