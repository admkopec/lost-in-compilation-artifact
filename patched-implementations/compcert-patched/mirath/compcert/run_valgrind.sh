#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
case ${1:-1b_fast} in
    1b_fast) parameter=mirath_tcith_1b_fast ;;
    3b_fast) parameter=mirath_tcith_3b_fast ;;
    mirath_tcith_1b_fast|mirath_tcith_3b_fast) parameter=$1 ;;
    *)
        echo "invalid parameter: $1" >&2
        exit 2
        ;;
esac
commit=${2:-default}
variant=${3:-ref-compcert}
binary="$script_dir/build/$parameter/$commit/$variant/mirath-sign-valgrind"

ulimit -s unlimited 2>/dev/null || true

if [ ! -x "$binary" ]; then
    echo "missing binary: $binary" >&2
    echo "build that variant with build_variants.py first" >&2
    exit 2
fi

if command -v nm >/dev/null 2>&1; then
    if ! nm "$binary" 2>/dev/null | grep -q 'mirath_timecop_unpoison'; then
        echo "stale Valgrind binary without MIRATH declassification hooks: $binary" >&2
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
    --max-stackframe=9544720 \
    --error-exitcode=99 \
    -s \
    "$binary"
