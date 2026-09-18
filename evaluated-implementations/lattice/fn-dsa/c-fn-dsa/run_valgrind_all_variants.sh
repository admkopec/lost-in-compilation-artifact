#!/usr/bin/env bash
set -u

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
machine="$(uname -m)"
case "$machine" in
  x86_64|amd64) arch=amd64 ;;
  aarch64|arm64) arch=arm64 ;;
  riscv64) arch=riscv64 ;;
  *) arch="$machine" ;;
esac

read -r -a compilers <<< "${CC_MATRIX:-gcc clang}"
read -r -a optimizations <<< "${OPT_MATRIX:--O0 -O1 -O2 -O3 -Os}"
read -r -a degrees <<< "${LOGN_MATRIX:-9 10}"
read -r -a tests <<< "${TEST_MATRIX:-keygen sign}"

case "$arch" in
  amd64) default_hardware="default avx2 sse2 portable" ;;
  arm64) default_hardware="default neon neon_sha3 portable" ;;
  riscv64) default_hardware="default rv64d div_emu div_sqrt_emu portable" ;;
  *) default_hardware="default portable" ;;
esac
read -r -a hardware_profiles <<< "${HARDWARE_MATRIX:-$default_hardware}"

if ! command -v valgrind >/dev/null 2>&1; then
  echo "error: valgrind is required (run this matrix on Linux/Valgrind)" >&2
  exit 2
fi

for test_name in "${tests[@]}"; do
  if [[ "$test_name" != keygen && "$test_name" != sign ]]; then
    echo "error: unknown test '$test_name' (expected keygen or sign)" >&2
    exit 2
  fi
done

# Set backend_flags for one architecture-specific implementation profile.
profile_config() {
  local profile="$1"
  backend_flags=""
  case "$arch:$profile" in
    *:default)
      ;;
    amd64:avx2)
      backend_flags="-DFNDSA_AVX2=1 -DFNDSA_SSE2=1"
      ;;
    amd64:sse2)
      backend_flags="-DFNDSA_AVX2=0 -DFNDSA_SSE2=1"
      ;;
    arm64:neon)
      backend_flags="-DFNDSA_NEON=1"
      ;;
    arm64:neon_sha3)
      backend_flags="-DFNDSA_NEON=1 -DFNDSA_NEON_SHA3=1"
      ;;
    riscv64:rv64d)
      backend_flags="-DFNDSA_RV64D=1"
      ;;
    riscv64:div_emu)
      backend_flags="-DFNDSA_RV64D=1 -DFNDSA_DIV_EMU=1"
      ;;
    riscv64:div_sqrt_emu)
      backend_flags="-DFNDSA_RV64D=1 -DFNDSA_DIV_EMU=1 -DFNDSA_SQRT_EMU=1"
      ;;
    *:portable)
      backend_flags="-DFNDSA_AVX2=0 -DFNDSA_SSE2=0 -DFNDSA_NEON=0 -DFNDSA_RV64D=0"
      ;;
    *)
      return 1
      ;;
  esac
}

for profile in "${hardware_profiles[@]}"; do
  if ! profile_config "$profile"; then
    echo "error: hardware profile '$profile' is not valid for $arch" >&2
    echo "       defaults for $arch: $default_hardware" >&2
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
  local compiler="$1" optimization="$2" profile="$3"
  local logn="$4" test_name="$5" build_dir="$6"
  local cc_name opt_name binary entry log_file status
  cc_name="$(basename "$compiler")"
  opt_name="${optimization#-}"
  binary="$build_dir/ct_$test_name"
  entry="${cc_name}_${opt_name}_${profile}_${test_name}_logn${logn}"
  log_file="$log_root/$entry.log"

  echo "RUN   compiler=$compiler optimization=$optimization hardware=$profile test=$test_name logn=$logn"
  valgrind --tool=memcheck --leak-check=no --track-origins=yes \
    --undef-value-errors=yes --num-callers=40 --error-exitcode=99 \
    "$binary" "$logn" >"$log_file" 2>&1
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
    for profile in "${hardware_profiles[@]}"; do
      profile_config "$profile"
      cc_name="$(basename "$compiler")"
      opt_name="${optimization#-}"
      build_dir="$build_root/${cc_name}_${opt_name}_${profile}"
      build_log="$build_dir/build.log"
      mkdir -p "$build_dir"

      echo "BUILD compiler=$compiler optimization=$optimization hardware=$profile flags='${backend_flags}'"
      if ! make -C "$root_dir/ct-tests" CC="$compiler" OPT="$optimization" \
          CT=1 BACKEND_FLAGS="$backend_flags" BUILD="$build_dir" all \
          >"$build_log" 2>&1; then
        echo "FAIL  build log: $build_log"
        failure_count=$((failure_count + 1))
        continue
      fi

      for logn in "${degrees[@]}"; do
        for test_name in "${tests[@]}"; do
          run_entry "$compiler" "$optimization" "$profile" "$logn" \
            "$test_name" "$build_dir"
        done
      done
    done
  done
done

echo "SUMMARY architecture=$arch clean=$clean_count flagged=$finding_count failed=$failure_count skipped=$skipped_count"
if (( failure_count > 0 || finding_count > 0 )); then
  exit 1
fi
