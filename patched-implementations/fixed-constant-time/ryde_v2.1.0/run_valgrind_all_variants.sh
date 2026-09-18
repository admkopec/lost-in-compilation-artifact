#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR_BASE="$ROOT_DIR/valgrind_logs"

# Defaults (override via env or CLI)
C_COMPILER="${C_COMPILER:-${CC:-clang}}"
BUILD_TYPE="${BUILD_TYPE:-Release}"
OPT_FLAGS="${OPT_FLAGS:--O0}"
EXTRA_CMAKE_ARGS="${EXTRA_CMAKE_ARGS:-}"

usage() {
  printf '%s\n' "Usage: $(basename "$0") [options]"
  printf '\n'
  printf '%s\n' "Options:"
  printf '%s\n' "  --cc <compiler>         C compiler to use for CMake (default: $C_COMPILER)"
  printf '%s\n' "  --opt <opt_flags>       Optimization flags passed via CMAKE_C_FLAGS (default: '$OPT_FLAGS')"
  printf '%s\n' "  --build-type <type>     CMake build type (default: $BUILD_TYPE)"
  printf '%s\n' "  --extra-cmake <args>    Extra CMake args (quoted string)"
  printf '%s\n' "  -h, --help              Show this help"
  printf '\n'
  printf '%s\n' "Env overrides:"
  printf '%s\n' "  C_COMPILER, CC, OPT_FLAGS, BUILD_TYPE, EXTRA_CMAKE_ARGS"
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

LOG_DIR="${LOG_DIR_BASE}-$C_COMPILER$OPT_FLAGS"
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
#  read -r -p "Press Enter to continue (Ctrl-C to stop)... " _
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

strip_verbose_define_in_build_dir() {
  local build_dir="$1"
  local file
  local tmp
  local -a candidate_files=()

  if [[ -f "$build_dir/build.ninja" ]]; then
    candidate_files+=("$build_dir/build.ninja")
  fi
  if [[ -f "$build_dir/compile_commands.json" ]]; then
    candidate_files+=("$build_dir/compile_commands.json")
  fi
  while IFS= read -r file; do
    candidate_files+=("$file")
  done < <(find "$build_dir" -type f -name "flags.make" 2>/dev/null || true)

  for file in "${candidate_files[@]}"; do
    tmp="${file}.tmp.$$"
    sed -E 's/(^|[[:space:]])-DVERBOSE([[:space:]]|$)/ /g' "$file" > "$tmp"
    mv "$tmp" "$file"
  done
}

# name|extra cmake args
cmake_configs=(
  "default|"
  "sha3|-DCMT_IMPL=SHA3"
)

collect_variants() {
  find "$ROOT_DIR/Optimized_Implementation" "$ROOT_DIR/Reference_Implementation" \
    -type f -path "*/ct_tests/CMakeLists.txt" -print | sort
}

variant_has_timecop_targets() {
  local cmakelists="$1"
  grep -q "TIMECOP_SIGN_APP" "$cmakelists" && \
    grep -q "TIMECOP_KEYGEN_APP" "$cmakelists"
}

has_optimization_flag() {
  local flags="$1"
  [[ "$flags" =~ (^|[[:space:]])-O([[:alnum:]_]+)([[:space:]]|$) ]]
}

normalize_flags() {
  printf '%s\n' "$1" | awk '{$1=$1; print}'
}

strip_optimization_flags() {
  local flags="$1"
  normalize_flags "$(printf '%s\n' "$flags" | sed -E 's/(^|[[:space:]])-O[[:alnum:]_]+([[:space:]]|$)/ /g')"
}

is_standard_build_type() {
  local build_type_lc
  build_type_lc="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')"
  case "$build_type_lc" in
    debug|release|relwithdebinfo|minsizerel) return 0 ;;
    *) return 1 ;;
  esac
}

build_type_to_cflags_suffix() {
  local build_type_lc
  build_type_lc="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')"
  case "$build_type_lc" in
    debug) echo "DEBUG" ;;
    release) echo "RELEASE" ;;
    relwithdebinfo) echo "RELWITHDEBINFO" ;;
    minsizerel) echo "MINSIZEREL" ;;
    *) return 1 ;;
  esac
}

derive_project_config_flags() {
  local variant_cmakelists="$1"
  local cflags_suffix="$2"
  local raw_config_flags
  local allowed_warnings
  local needed_opt_flags
  local expanded

  raw_config_flags="$(
    sed -n "s/^[[:space:]]*set(CMAKE_C_FLAGS_${cflags_suffix}[[:space:]]*\"\\(.*\\)\")[[:space:]]*$/\\1/p" "$variant_cmakelists" | head -n1
  )"
  if [[ -z "$raw_config_flags" ]]; then
    return 1
  fi

  allowed_warnings="$(
    sed -n 's/^[[:space:]]*set(ALLOWED_WARNINGS[[:space:]]*"\(.*\)")[[:space:]]*$/\1/p' "$variant_cmakelists" | head -n1
  )"
  needed_opt_flags="$(
    sed -n 's/^[[:space:]]*set(NEEDED_OPT_FLAGS[[:space:]]*"\(.*\)")[[:space:]]*$/\1/p' "$variant_cmakelists" | head -n1
  )"

  expanded="${raw_config_flags//\$\{ALLOWED_WARNINGS\}/$allowed_warnings}"
  expanded="${expanded//\$\{NEEDED_OPT_FLAGS\}/$needed_opt_flags}"
  normalize_flags "$expanded"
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
  variant_dir="$(dirname "$(dirname "$cmakelists")")"
  variant_name="$(basename "$variant_dir")"
  impl_name="$(basename "$(dirname "$variant_dir")")"
  variant_top_cmakelists="$variant_dir/CMakeLists.txt"

  project_name="$(sed -n 's/^project(\([^ )]*\).*/\1/p' "$variant_top_cmakelists" | head -n1)"
  parameter="$(sed -n 's/^set(PARAMETER \([^ )]*\)).*/\1/p' "$variant_top_cmakelists" | head -n1)"
  if [[ -z "$project_name" || -z "$parameter" ]]; then
    echo "[!] Could not derive target prefix from: $variant_top_cmakelists"
    echo "    expected lines like: project(<name> ...) and set(PARAMETER <value>)"
    continue
  fi

  if ! variant_has_timecop_targets "$cmakelists"; then
    continue
  fi

  lib_name="${project_name}-${parameter}"
  sign_target="timecop-sign-${lib_name}"
  keygen_target="timecop-keygen-${lib_name}"

  echo
  echo "================================================================="
  echo "[+] Variant: $impl_name/$variant_name"
  echo "================================================================="

  for cfg in "${cmake_configs[@]}"; do
    cfg_name="${cfg%%|*}"
    cfg_args="${cfg#*|}"
    build_dir="$variant_dir/build_valgrind_${cfg_name}_${BUILD_TAG}"
    effective_c_flags="$OPT_FLAGS"
    opt_impl_arg=""
    cmake_build_type="$BUILD_TYPE"
    cmake_c_flags="$effective_c_flags"
    cmake_config_flags_override_arg=""

    # Select implementation flavor so src/CMakeLists picks a valid include tree.
    if [[ "$impl_name" == "Optimized_Implementation" ]]; then
      opt_impl_arg="-DOPT_IMPL=avx"
    else
      opt_impl_arg="-DOPT_IMPL=ref"
    fi

    # AVX implementations include AVX2/BMI intrinsics and must be compiled with ISA flags even in Debug/-O0.
    if [[ "$variant_dir" == *"/avx/"* ]]; then
      effective_c_flags="$effective_c_flags $AVX_REQUIRED_FLAGS"
      cmake_c_flags="$effective_c_flags"
    fi

    # Keep standard build types (especially Release) and override only the
    # optimization level in config-specific flags.
    if is_standard_build_type "$BUILD_TYPE" && has_optimization_flag "$effective_c_flags"; then
      cflags_suffix="$(build_type_to_cflags_suffix "$BUILD_TYPE")"
      project_config_flags="$(derive_project_config_flags "$variant_top_cmakelists" "$cflags_suffix" || true)"
      project_config_flags_no_opt="$(strip_optimization_flags "$project_config_flags")"
      merged_config_flags="$(normalize_flags "$effective_c_flags $project_config_flags_no_opt")"
      cmake_c_flags=""
      cmake_config_flags_override_arg="-DCMAKE_C_FLAGS_${cflags_suffix}=${merged_config_flags}"
    fi

    echo
    echo "  [*] Config: $cfg_name"
    if [[ -n "$cmake_config_flags_override_arg" ]]; then
      echo "    -> configure: cmake -S $variant_dir -B $build_dir -DCMAKE_BUILD_TYPE=$cmake_build_type -DCMAKE_C_COMPILER=$C_COMPILER -DCMAKE_C_FLAGS= $opt_impl_arg $cmake_config_flags_override_arg $cfg_args $EXTRA_CMAKE_ARGS"
    else
      echo "    -> configure: cmake -S $variant_dir -B $build_dir -DCMAKE_BUILD_TYPE=$cmake_build_type -DCMAKE_C_COMPILER=$C_COMPILER -DCMAKE_C_FLAGS=$cmake_c_flags $opt_impl_arg $cfg_args $EXTRA_CMAKE_ARGS"
    fi

    cmake_cmd=(
      -S "$variant_dir"
      -B "$build_dir"
      "-DCMAKE_BUILD_TYPE=$cmake_build_type"
      "-DCMAKE_C_COMPILER=$C_COMPILER"
      "-DCMAKE_C_FLAGS=$cmake_c_flags"
      "$opt_impl_arg"
    )
    if [[ -n "$cmake_config_flags_override_arg" ]]; then
      cmake_cmd+=("$cmake_config_flags_override_arg")
    fi

    set +e
    # shellcheck disable=SC2086
    cmake "${cmake_cmd[@]}" $cfg_args $EXTRA_CMAKE_ARGS
    cfg_rc=$?
    set -e

    if [[ $cfg_rc -ne 0 ]]; then
      echo "    !! configure failed, skipping valgrind for this config"
      continue
    fi

    strip_verbose_define_in_build_dir "$build_dir"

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
      keygen_alt="$(find "$build_dir" -type f -name "$keygen_target" -perm -111 2>/dev/null | head -n1 || true)"
      sign_alt="$(find "$build_dir" -type f -name "$sign_target" -perm -111 2>/dev/null | head -n1 || true)"
      if [[ -n "$keygen_alt" ]]; then
        keygen_bin="$keygen_alt"
      fi
      if [[ -n "$sign_alt" ]]; then
        sign_bin="$sign_alt"
      fi
    fi

    if [[ ! -x "$keygen_bin" || ! -x "$sign_bin" ]]; then
      echo "    !! expected binaries not found/executable, skipping"
      echo "       looked for:"
      echo "         - $build_dir/$keygen_target"
      echo "         - $build_dir/$sign_target"
      continue
    fi

    keygen_log="$LOG_DIR/${impl_name}_${variant_name}_${cfg_name}_timecop_keygen.log"
    sign_log="$LOG_DIR/${impl_name}_${variant_name}_${cfg_name}_timecop_sign.log"

    run_valgrind "$impl_name/$variant_name" "$cfg_name" "$keygen_target" "" "$keygen_log" "$keygen_bin"
    run_valgrind "$impl_name/$variant_name" "$cfg_name" "$sign_target" "--max-stackframe=13743760 --main-stacksize=18388608" "$sign_log" "$sign_bin"
  done
done < <(collect_variants)

echo
echo "[+] Done. Logs are in: $LOG_DIR"
