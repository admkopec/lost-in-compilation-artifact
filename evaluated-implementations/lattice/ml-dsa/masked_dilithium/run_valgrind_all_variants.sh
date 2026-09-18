#!/usr/bin/env bash
set -u

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
machine="$(uname -m)"

case "$machine" in
  x86_64|amd64)
    arch="amd64"
    ;;
  aarch64|arm64)
    arch="arm64"
    ;;
  *)
    arch="$machine"
    ;;
esac

read -r -a compilers <<< "${CC_MATRIX:-gcc clang}"
read -r -a optimizations <<< "${OPT_MATRIX:--O0 -O1 -O2 -O3 -Os}"
read -r -a modes <<< "${MODE_MATRIX:-2 3 5}"
read -r -a orders <<< "${MASKING_ORDER_MATRIX:-1 2 3 4 5 6 7 8}"
read -r -a y_variants <<< "${Y_VARIANT_MATRIX:-randomized_y mldsa_y}"
read -r -a tests <<< "${TEST_MATRIX:-keypair masked_sign}"
read -r -a native_flags <<< "${NATIVE_FLAGS:--march=native}"
read -r -a valgrind_extra <<< "${VALGRIND_EXTRA:---vex-guest-max-insns=25 --vex-guest-chase=no}"

if ! command -v valgrind >/dev/null 2>&1; then
  echo "error: valgrind is required" >&2
  exit 2
fi

for test_name in "${tests[@]}"; do
  if [[ "$test_name" != "keypair" && "$test_name" != "masked_sign" ]]; then
    echo "error: unknown test '$test_name'" >&2
    exit 2
  fi
done

for y_variant in "${y_variants[@]}"; do
  if [[ "$y_variant" != "randomized_y" && "$y_variant" != "mldsa_y" ]]; then
    echo "error: unknown y variant '$y_variant'" >&2
    exit 2
  fi
done

dilithium_sources=(
  sign.c packing.c polyvec.c poly.c ntt.c reduce.c rounding.c gen_zr.c
  fips202.c symmetric-shake.c randombytes.c
)
masked_sources=(
  masked_sign.c masking_interface.c masked_polyvec_operations.c
  masked_fips202.c
)
masking_library_sources=(
  utils.c random.c dilithium_gadgets.c fastdilithium_gadgets.c
  convtable.c convba_2014.c impconvba.c
)

dilithium_paths=()
for source_name in "${dilithium_sources[@]}"; do
  dilithium_paths+=("$root_dir/Dilithium/$source_name")
done

masked_paths=()
for source_name in "${masked_sources[@]}"; do
  masked_paths+=("$root_dir/Dilithium/$source_name")
done

masking_library_paths=()
for source_name in "${masking_library_sources[@]}"; do
  masking_library_paths+=("$root_dir/Masking/$source_name")
done

build_root="${BUILD_ROOT:-$root_dir/build_ctgrind_$arch}"
log_root="${LOG_ROOT:-$root_dir/valgrind_logs_$arch}"
mkdir -p "$build_root" "$log_root"

clean_count=0
finding_count=0
failure_count=0
skipped_count=0
untested_mode_warning=0

run_entry() {
  local compiler="$1"
  local optimization="$2"
  local mode="$3"
  local test_name="$4"
  local order="$5"
  local y_variant="$6"
  local compiler_name optimization_name entry_name build_dir log_dir binary
  local status
  local -a variant_flags source_paths compile_command valgrind_command

  compiler_name="$(basename "$compiler")"
  optimization_name="${optimization#-}"
  entry_name="${test_name}_mode${mode}"
  variant_flags=()
  source_paths=("${dilithium_paths[@]}")

  if [[ "$test_name" == "masked_sign" ]]; then
    entry_name+="_order${order}_${y_variant}"
    variant_flags+=("-DMASKING_ORDER=$order")
    source_paths+=("${masked_paths[@]}" "${masking_library_paths[@]}")
    if [[ "$y_variant" == "mldsa_y" ]]; then
      variant_flags+=(-DMLDSA_Y)
    fi
  fi

  build_dir="$build_root/${compiler_name}_${optimization_name}_${entry_name}"
  log_dir="$log_root/valgrind_logs-${compiler_name}-${optimization_name}"
  binary="$build_dir/test_ct_$entry_name"
  log_file="$log_dir/$(basename "$binary").log"
  mkdir -p "$build_dir" "$log_dir"

  compile_command=(
    "$compiler"
    -std=gnu11 -g -fno-omit-frame-pointer
    "$optimization"
    "${native_flags[@]}"
    -DMASKED_DILITHIUM_CT_TESTING
    "-DDILITHIUM_MODE=$mode"
    "-I$root_dir/ct-tests"
    "-I$root_dir/Dilithium"
    "-I$root_dir/Masking"
    "${variant_flags[@]}"
    "$root_dir/ct-tests/test_ct_${test_name}.c"
    "${source_paths[@]}"
    -o "$binary"
  )

  echo "BUILD compiler=$compiler optimization=$optimization mode=$mode test=$test_name order=$order y=$y_variant"
  if ! "${compile_command[@]}" >"$build_dir/build.log" 2>&1; then
    echo "FAIL  build log: $build_dir/build.log"
    failure_count=$((failure_count + 1))
    return
  fi

  valgrind_command=(
    valgrind
    --tool=memcheck
    --leak-check=no
    --track-origins=yes
    --num-callers=40
    --error-exitcode=99
    "${valgrind_extra[@]}"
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
}

for compiler in "${compilers[@]}"; do
  if ! command -v "$compiler" >/dev/null 2>&1; then
    echo "SKIP compiler=$compiler (not found)"
    skipped_count=$((skipped_count + 1))
    continue
  fi

  for optimization in "${optimizations[@]}"; do
    for mode in "${modes[@]}"; do
      if [[ "$mode" != "2" && "$untested_mode_warning" == "0" ]]; then
        echo "WARN mode=$mode is available in params.h but not tested by the masked implementation README"
        untested_mode_warning=1
      fi

      for test_name in "${tests[@]}"; do
        if [[ "$test_name" == "keypair" ]]; then
          run_entry "$compiler" "$optimization" "$mode" "$test_name" "na" "na"
          continue
        fi

        for order in "${orders[@]}"; do
          for y_variant in "${y_variants[@]}"; do
            run_entry "$compiler" "$optimization" "$mode" "$test_name" "$order" "$y_variant"
          done
        done
      done
    done
  done
done

echo "SUMMARY architecture=$arch clean=$clean_count flagged=$finding_count failed=$failure_count skipped=$skipped_count"

if (( failure_count > 0 || finding_count > 0 )); then
  exit 1
fi
