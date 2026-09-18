#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
parameter=${1:-perk-3-short}
backend=${2:-aes_keccak}

rounds=${ROUNDS:-15}
warmups=${WARMUPS:-1}
iterations=${ITERATIONS:-1}
variants=${VARIANTS:-all}
clang=${CLANG:-clang}
ccomp=${CCOMP:-ccomp}
ccomp_ct=${CCOMP_CT:-ccomp-ct}

# Some PERK parameter sets use large automatic objects during signing.
if ! ulimit -s unlimited 2>/dev/null; then
    echo "warning: could not raise the process stack limit" >&2
fi

# VARIANTS is intentionally word-split so callers can request explicit names.
# shellcheck disable=SC2086
"$script_dir/build_variants.py" \
    --backend "$backend" \
    --parameter "$parameter" \
    --variants $variants \
    --clang "$clang" \
    --ccomp "$ccomp" \
    --ccomp-ct "$ccomp_ct"

# shellcheck disable=SC2086
set -- \
    "$script_dir/run_matrix.py" \
    --backend "$backend" \
    --parameter "$parameter" \
    --variants $variants \
    --rounds "$rounds" \
    --warmups "$warmups" \
    --iterations "$iterations"

if [ -n "${CPU:-}" ]; then
    set -- "$@" --cpu "$CPU"
fi

exec "$@"
