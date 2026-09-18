#!/bin/sh
set -eu

# CompCert's OCaml frontend can exhaust the default container stack while
# compiling MIRATH's large signing translation unit.
ulimit -s unlimited 2>/dev/null || true

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
parameter_request=${1:-all}
commit_request=${2:-all}

rounds=${ROUNDS:-15}
warmups=${WARMUPS:-1}
iterations=${ITERATIONS:-1}
clang=${CLANG:-clang}
ccomp=${CCOMP:-ccomp}
variants=${VARIANTS:-all}

case "$parameter_request" in
    all) parameters="1b_fast 3b_fast" ;;
    1b_fast|mirath_tcith_1b_fast) parameters="1b_fast" ;;
    3b_fast|mirath_tcith_3b_fast) parameters="3b_fast" ;;
    *) echo "unknown parameter: $parameter_request" >&2; exit 2 ;;
esac

case "$commit_request" in
    all) commits="default sha3" ;;
    default|sha3) commits="$commit_request" ;;
    *) echo "unknown commit mode: $commit_request" >&2; exit 2 ;;
esac

for parameter in $parameters; do
    for commit in $commits; do
        # VARIANTS is intentionally split into build variant arguments.
        # shellcheck disable=SC2086
        "$script_dir/build_variants.py" \
            --parameter "$parameter" \
            --commit "$commit" \
            --variants $variants \
            --clang "$clang" \
            --ccomp "$ccomp"

        set -- \
            "$script_dir/run_matrix.py" \
            --parameter "$parameter" \
            --commit "$commit" \
            --variants $variants \
            --rounds "$rounds" \
            --warmups "$warmups" \
            --iterations "$iterations"

        if [ -n "${CPU:-}" ]; then
            set -- "$@" --cpu "$CPU"
        fi
        "$@"
    done
done
