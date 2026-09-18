#!/usr/bin/env bash
set -u

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
machine="$(uname -m)"

case "$machine" in
  x86_64|amd64)
    arch="amd64"
    default_implementations=(ref)
    if grep -q -m1 -w avx2 /proc/cpuinfo 2>/dev/null; then
      default_implementations+=(avx2)
    fi
    ;;
  aarch64|arm64)
    arch="arm64"
    default_implementations=(ref)
    ;;
  *)
    arch="$machine"
    default_implementations=(ref)
    ;;
esac

read -r -a compilers <<< "${CC_MATRIX:-gcc clang}"
read -r -a optimizations <<< "${OPT_MATRIX:--O0 -O1 -O2 -O3 -Os}"
read -r -a modes <<< "${MODE_MATRIX:-2 3 5}"
read -r -a tests <<< "${TEST_MATRIX:-keypair sign}"

if [[ -n "${IMPLEMENTATION_MATRIX:-}" ]]; then
  read -r -a implementations <<< "$IMPLEMENTATION_MATRIX"
else
  implementations=("${default_implementations[@]}")
fi

if ! command -v valgrind >/dev/null 2>&1; then
  echo "error: valgrind is required" >&2
  exit 2
fi

for implementation in "${implementations[@]}"; do
  if [[ "$implementation" != "ref" && "$implementation" != "avx2" ]]; then
    echo "error: unknown implementation '$implementation'" >&2
    exit 2
  fi
  if [[ "$implementation" == "avx2" && "$arch" != "amd64" ]]; then
    echo "error: avx2 is only supported on x86_64" >&2
    exit 2
  fi
done

ref_sources=(
  sign.c packing.c polyvec.c poly.c ntt.c reduce.c rounding.c
  fips202.c symmetric-shake.c randombytes.c
)
avx2_sources=(
  sign.c packing.c polyvec.c poly.c ntt.S invntt.S pointwise.S
  shuffle.S consts.c rejsample.c rounding.c fips202.c fips202x4.c
  f1600x4.S symmetric-shake.c randombytes.c
)

build_root="${BUILD_ROOT:-$root_dir/build_ctgrind_$arch}"
log_root="${LOG_ROOT:-$root_dir/valgrind_logs_$arch}"
mkdir -p "$build_root" "$log_root"

clean_count=0
finding_count=0
failure_count=0
skipped_count=0

for compiler in "${compilers[@]}"; do
  if ! command -v "$compiler" >/dev/null 2>&1; then
    echo "SKIP compiler=$compiler (not found)"
    skipped_count=$((skipped_count + 1))
    continue
  fi

  compiler_name="$(basename "$compiler")"
  for optimization in "${optimizations[@]}"; do
    optimization_name="${optimization#-}"
    for implementation in "${implementations[@]}"; do
      source_dir="$root_dir/$implementation"
      if [[ "$implementation" == "ref" ]]; then
        source_names=("${ref_sources[@]}")
        implementation_flags=()
      else
        source_names=("${avx2_sources[@]}")
        implementation_flags=(-mavx2 -mpopcnt -march=native -mtune=native)
      fi

      source_paths=()
      for source_name in "${source_names[@]}"; do
        source_paths+=("$source_dir/$source_name")
      done

      for mode in "${modes[@]}"; do
        for test_name in "${tests[@]}"; do
          build_dir="$build_root/${compiler_name}_${optimization_name}_${implementation}_mode${mode}_${test_name}"
          log_dir="$log_root/valgrind_logs-${compiler_name}-${optimization_name}"
          binary="$build_dir/test_ct_${test_name}_${implementation}_mode${mode}"
          log_file="$log_dir/$(basename "$binary").log"
          mkdir -p "$build_dir" "$log_dir"

          compile_command=(
            "$compiler"
            -std=gnu11 -g -fno-omit-frame-pointer
            -Wall -Wextra -Wpedantic -Wmissing-prototypes -Wredundant-decls
            -Wshadow -Wvla -Wpointer-arith
            "$optimization"
            -DDILITHIUM_CT_TESTING
            "-DDILITHIUM_MODE=$mode"
            "-I$source_dir"
            "${implementation_flags[@]}"
            "$root_dir/ct-tests/test_ct_${test_name}.c"
            "${source_paths[@]}"
            -o "$binary"
          )

          echo "BUILD compiler=$compiler optimization=$optimization implementation=$implementation mode=$mode test=$test_name"
          if ! "${compile_command[@]}" >"$build_dir/build.log" 2>&1; then
            echo "FAIL  build log: $build_dir/build.log"
            failure_count=$((failure_count + 1))
            continue
          fi

          valgrind_command=(
            valgrind
            --tool=memcheck
            --leak-check=no
            --track-origins=yes
            --num-callers=40
            --error-exitcode=99
            "$binary"
          )

          "${valgrind_command[@]}" >"$log_file" 2>&1
          status=$?
          case "$status" in
            0)
              echo "CLEAN log: $log_file"
              clean_count=$((clean_count + 1))
              ;;
            99)
              echo "FLAG  log: $log_file"
              finding_count=$((finding_count + 1))
              ;;
            *)
              echo "FAIL  runtime status=$status log: $log_file"
              failure_count=$((failure_count + 1))
              ;;
          esac
        done
      done
    done
  done
done

echo "SUMMARY architecture=$arch clean=$clean_count flagged=$finding_count failed=$failure_count skipped=$skipped_count"

if (( failure_count > 0 || finding_count > 0 )); then
  exit 1
fi
