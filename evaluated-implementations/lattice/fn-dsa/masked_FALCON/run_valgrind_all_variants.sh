#!/usr/bin/env bash
set -u

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
machine="$(uname -m)"
case "$machine" in
  x86_64|amd64) arch=amd64 ;;
  aarch64|arm64) arch=arm64 ;;
  *) arch="$machine" ;;
esac

read -r -a compilers <<< "${CC_MATRIX:-gcc clang}"
read -r -a optimizations <<< "${OPT_MATRIX:--O0 -O1 -O2 -O3 -Os}"
read -r -a degrees <<< "${LOGN_MATRIX:-9 10}"
read -r -a orders <<< "${MASKING_ORDER_MATRIX:-1 2 3}"
read -r -a tests <<< "${TEST_MATRIX:-keygen masked_sign}"
read -r -a profiles <<< "${REJECTION_PROFILE_MATRIX:-strict}"

if ! command -v valgrind >/dev/null 2>&1; then
  echo "error: valgrind is required" >&2
  exit 2
fi

for test_name in "${tests[@]}"; do
  if [[ "$test_name" != keygen && "$test_name" != masked_sign ]]; then
    echo "error: unknown test '$test_name'" >&2
    exit 2
  fi
done
for profile in "${profiles[@]}"; do
  if [[ "$profile" != strict && "$profile" != falcon-rejection ]]; then
    echo "error: unknown rejection profile '$profile'" >&2
    exit 2
  fi
done

build_root="${BUILD_ROOT:-$root_dir/build_ctgrind_$arch}"
log_root="${LOG_ROOT:-$root_dir/valgrind_logs_$arch}"
mkdir -p "$build_root" "$log_root"

clean_count=0
finding_count=0
failure_count=0
skipped_count=0

run_entry() {
  local compiler="$1" optimization="$2" logn="$3"
  local test_name="$4" order="$5" profile="$6"
  local cc_name opt_name entry build_dir binary log_file status defs
  cc_name="$(basename "$compiler")"
  opt_name="${optimization#-}"
  entry="${test_name}_logn${logn}_${profile}"
  if [[ "$test_name" == masked_sign ]]; then
    entry+="_order${order}"
  fi
  build_dir="$build_root/${cc_name}_${opt_name}_${entry}"
  binary="$build_dir/ct_$test_name"
  log_file="$log_root/${cc_name}_${opt_name}_${entry}.log"
  mkdir -p "$build_dir"
  defs=""
  if [[ "$profile" == falcon-rejection ]]; then
    defs="-DMASKED_FALCON_CT_ALLOW_REJECTION_LEAKAGE=1 -DFNDSA_CT_ALLOW_REJECTION_LEAKAGE=1"
  fi

  echo "BUILD compiler=$compiler optimization=$optimization logn=$logn test=$test_name order=$order profile=$profile"
  if ! make -C "$root_dir/ct-tests" CC="$compiler" OPT="$optimization" \
      CT=1 MASKORDER="$order" EXTRA_DEFS="$defs" BUILD="$build_dir" \
      "$binary" >"$build_dir/build.log" 2>&1; then
    echo "FAIL  build log: $build_dir/build.log"
    failure_count=$((failure_count + 1))
    return
  fi

  valgrind --tool=memcheck --leak-check=no --track-origins=yes \
    --num-callers=40 --error-exitcode=99 "$binary" "$logn" \
    >"$log_file" 2>&1
  status=$?
  case "$status" in
    0)  echo "CLEAN log: $log_file"; clean_count=$((clean_count + 1)) ;;
    99) echo "FLAG  log: $log_file"; finding_count=$((finding_count + 1)) ;;
    *)  echo "FAIL  runtime status=$status log: $log_file"; failure_count=$((failure_count + 1)) ;;
  esac
}

for compiler in "${compilers[@]}"; do
  if ! command -v "$compiler" >/dev/null 2>&1; then
    echo "SKIP compiler=$compiler (not found)"
    skipped_count=$((skipped_count + 1))
    continue
  fi
  for optimization in "${optimizations[@]}"; do
    for logn in "${degrees[@]}"; do
      for profile in "${profiles[@]}"; do
        for test_name in "${tests[@]}"; do
          if [[ "$test_name" == keygen ]]; then
            run_entry "$compiler" "$optimization" "$logn" "$test_name" 1 "$profile"
          else
            for order in "${orders[@]}"; do
              run_entry "$compiler" "$optimization" "$logn" "$test_name" "$order" "$profile"
            done
          fi
        done
      done
    done
  done
done

echo "SUMMARY architecture=$arch clean=$clean_count flagged=$finding_count failed=$failure_count skipped=$skipped_count"
if (( failure_count > 0 || finding_count > 0 )); then
  exit 1
fi
