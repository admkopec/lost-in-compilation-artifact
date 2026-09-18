#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Defaults (override via env or CLI)
C_COMPILER="${C_COMPILER:-${CC:-clang}}"
BUILD_TYPE="${BUILD_TYPE:-Debug}"
OPT_FLAGS="${OPT_FLAGS:--O0}"
AVX_REQUIRED_FLAGS="${AVX_REQUIRED_FLAGS:--Wall -ftree-vectorize -funroll-loops -fomit-frame-pointer -fno-stack-protector -Wextra -mavx -mavx2 -mbmi -mbmi2 -maes}"
EXTRA_CMAKE_ARGS="${EXTRA_CMAKE_ARGS:-}"

usage() {
  printf '%s\n' "Usage: $(basename "$0") [options]"
  printf '\n'
  printf '%s\n' "Options:"
  printf '%s\n' "  --cc <compiler>         C compiler to use for CMake (default: $C_COMPILER)"
  printf '%s\n' "  --opt <opt_flags>       Optimization flags passed via CMAKE_C_FLAGS (default: '$OPT_FLAGS')"
  printf '%s\n' "  --avx-flags <flags>     Extra ISA flags appended for /avx/ variants (default: '$AVX_REQUIRED_FLAGS')"
  printf '%s\n' "  --build-type <type>     CMake build type (default: $BUILD_TYPE)"
  printf '%s\n' "  --extra-cmake <args>    Extra CMake args (quoted string)"
  printf '%s\n' "  -h, --help              Show this help"
  printf '\n'
  printf '%s\n' "Env overrides:"
  printf '%s\n' "  C_COMPILER, CC, OPT_FLAGS, AVX_REQUIRED_FLAGS, BUILD_TYPE, EXTRA_CMAKE_ARGS"
  printf '\n'
  printf '%s\n' "Examples:"
  printf '%s\n' "  $(basename "$0") --cc gcc --opt \"-O2 -g\""
  printf '%s\n' "  C_COMPILER=clang OPT_FLAGS=\"-O2 -g\" $(basename "$0")"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --cc)
      C_COMPILER="$2"
      shift 2
      ;;
    --opt)
      OPT_FLAGS="$2"
      shift 2
      ;;
    --avx-flags)
      AVX_REQUIRED_FLAGS="$2"
      shift 2
      ;;
    --build-type)
      BUILD_TYPE="$2"
      shift 2
      ;;
    --extra-cmake)
      EXTRA_CMAKE_ARGS="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage
      exit 2
      ;;
  esac
done

LOG_DIR="$ROOT_DIR/valgrind_logs-$C_COMPILER$OPT_FLAGS"
BUILD_TAG="$C_COMPILER$OPT_FLAGS"

mkdir -p "$LOG_DIR"

if ! command -v valgrind >/dev/null 2>&1; then
  echo "Error: valgrind is not installed or not in PATH."
  exit 1
fi

if ! command -v cmake >/dev/null 2>&1; then
  echo "Error: cmake is not installed or not in PATH."
  exit 1
fi

pause_on_issue() {
  local variant="$1"
  local cfg_name="$2"
  local target="$3"
  local log_file="$4"

  echo
  echo "[!] Valgrind reported issues"
  echo "    variant: $variant"
  echo "    config : $cfg_name"
  echo "    target : $target"
  echo "    log    : $log_file"
  print_error_locations "$log_file"
#  if [[ -r /dev/tty ]]; then
#    read -r -p "Press Enter to continue (Ctrl-C to stop)... " _ < /dev/tty
#  else
#    echo "    !! no interactive tty available; continuing without pause"
#  fi
}

print_error_locations() {
  local log_file="$1"
  local locations

  locations="$(
    awk '
      function flush_ctx(   i, ctx, last) {
        if (n_frames == 0) return;
        ctx = "";
        for (i = 1; i <= n_frames; i++) {
          ctx = ctx "|" frames[i];
        }
        if (!(ctx in seen_ctx)) {
          seen_ctx[ctx] = 1;
          last = frames[n_frames];
          if (!(last in seen_last)) {
            seen_last[last] = 1;
            ordered[++n_out] = last;
          }
        }
        n_frames = 0;
      }

      # Stack trace frame lines from Valgrind:
      # ==PID==    at 0x...: fn (file.c:123)
      # ==PID==    by 0x...: fn2 (file2.c:45)
      /^==[0-9]+==[[:space:]]+(at|by)[[:space:]]/ {
        if (match($0, /\([^()]+:[0-9]+\)/)) {
          loc = substr($0, RSTART + 1, RLENGTH - 2);
          frames[++n_frames] = loc;
        }
        next;
      }

      # Any non-frame line ends the current context.
      { flush_ctx(); }

      END {
        flush_ctx();
        for (i = 1; i <= n_out; i++) {
          print ordered[i];
        }
      }
    ' "$log_file"
  )"

  echo "    error locations (distinct file:line):"
  if [[ -n "$locations" ]]; then
    while IFS= read -r loc; do
      echo "      - $loc"
    done <<< "$locations"
  else
    echo "      - none found in log"
  fi
}

run_valgrind() {
  local variant="$1"
  local cfg_name="$2"
  local target="$3"
  local extra_args="$4"
  local log_file="$5"
  local bin_path="$6"

  local -a common_args=(
    --tool=memcheck
    --track-origins=yes
    --read-var-info=yes
    --num-callers=50
    --keep-stacktraces=alloc-and-free
    --leak-check=full
    --show-leak-kinds=all
    --errors-for-leak-kinds=all
    --error-exitcode=99
    -s
  )

  echo "    -> valgrind $target"

  set +e
  if [[ -n "$extra_args" ]]; then
    # shellcheck disable=SC2086
    valgrind "${common_args[@]}" $extra_args "$bin_path" >"$log_file" 2>&1
  else
    valgrind "${common_args[@]}" "$bin_path" >"$log_file" 2>&1
  fi
  local rc=$?
  set -e

  # Pause only for this command when Memcheck actually reported errors.
  # This avoids cascading pauses on unrelated non-zero process exits.
  if grep -Eq "ERROR SUMMARY: [1-9][0-9]* errors" "$log_file"; then
    pause_on_issue "$variant" "$cfg_name" "$target" "$log_file"
  elif [[ $rc -ne 0 ]]; then
    echo "    !! command exited with code $rc (no Memcheck errors found in log)"
  fi
}

# name|extra cmake args
cmake_configs=(
  "default|-DOPT_COMMIT=rijndael"
  "sha3|-DOPT_COMMIT=sha3"
)

collect_variants() {
  find "$ROOT_DIR/Reference_Implementation" \
    -type f -name CMakeLists.txt -print | sort
}

variant_has_timecop_targets() {
  local cmakelists="$1"
  grep -q "add_executable(timecop_sign_" "$cmakelists" && \
    grep -q "add_executable(timecop_keygen_" "$cmakelists"
}

echo "[+] Root: $ROOT_DIR"
echo "[+] Logs: $LOG_DIR"
echo "[+] Compiler: $C_COMPILER"
echo "[+] Build type: $BUILD_TYPE"
echo "[+] Opt flags: $OPT_FLAGS"
echo "[+] AVX flags: $AVX_REQUIRED_FLAGS"
if [[ -n "$EXTRA_CMAKE_ARGS" ]]; then
  echo "[+] Extra CMake args: $EXTRA_CMAKE_ARGS"
fi

echo "[+] Note: AVX variants require an x86_64 host/toolchain."

while IFS= read -r cmakelists; do
  variant_dir="$(dirname "$cmakelists")"
  variant_name="$(basename "$variant_dir")"
  impl_name="$(basename "$(dirname "$(dirname "$variant_dir")")")"

  if ! variant_has_timecop_targets "$cmakelists"; then
    continue
  fi

  sign_target="timecop_sign_${variant_name}"
  keygen_target="timecop_keygen_${variant_name}"

  echo
  echo "================================================================="
  echo "[+] Variant: $impl_name/$variant_name"
  echo "================================================================="

  for cfg in "${cmake_configs[@]}"; do
    cfg_name="${cfg%%|*}"
    cfg_args="${cfg#*|}"
    build_dir="$variant_dir/build_valgrind_${cfg_name}_${BUILD_TAG}"
    effective_c_flags="$OPT_FLAGS"

    # AVX implementations include AVX2/BMI intrinsics and must be compiled with ISA flags even in Debug/-O0.
    if [[ "$variant_dir" == *"/avx/"* ]]; then
      effective_c_flags="$effective_c_flags $AVX_REQUIRED_FLAGS"
    fi

    echo
    echo "  [*] Config: $cfg_name"
    echo "    -> configure: cmake -S $variant_dir -B $build_dir -DCMAKE_BUILD_TYPE=$BUILD_TYPE -DCMAKE_C_COMPILER=$C_COMPILER -DCMAKE_C_FLAGS=$effective_c_flags $cfg_args $EXTRA_CMAKE_ARGS"

    set +e
    # shellcheck disable=SC2086
    cmake -S "$variant_dir" -B "$build_dir" \
      -DCMAKE_BUILD_TYPE="$BUILD_TYPE" \
      -DCMAKE_C_COMPILER="$C_COMPILER" \
      -DCMAKE_C_FLAGS="$effective_c_flags" \
      $cfg_args $EXTRA_CMAKE_ARGS
    cfg_rc=$?
    set -e

    if [[ $cfg_rc -ne 0 ]]; then
      echo "    !! configure failed, skipping valgrind for this config"
      continue
    fi

    echo "    -> build: cmake --build $build_dir --target $keygen_target $sign_target"
    set +e
    cmake --build "$build_dir" --target "$keygen_target" "$sign_target"
    build_rc=$?
    set -e
    if [[ $build_rc -ne 0 ]]; then
      echo "    !! build failed, skipping valgrind for this config"
      continue
    fi

    keygen_bin="$build_dir/$keygen_target"
    sign_bin="$build_dir/$sign_target"

    if [[ ! -x "$keygen_bin" || ! -x "$sign_bin" ]]; then
      echo "    !! expected binaries not found/executable, skipping"
      continue
    fi

    keygen_log="$LOG_DIR/${impl_name}_${variant_name}_${cfg_name}_timecop_keygen.log"
    sign_log="$LOG_DIR/${impl_name}_${variant_name}_${cfg_name}_timecop_sign.log"

    run_valgrind "$impl_name/$variant_name" "$cfg_name" "$keygen_target" "" "$keygen_log" "$keygen_bin"
    run_valgrind "$impl_name/$variant_name" "$cfg_name" "$sign_target" "--max-stackframe=9544720" "$sign_log" "$sign_bin"
  done
done < <(collect_variants)

echo
echo "[+] Done. Logs are in: $LOG_DIR"
