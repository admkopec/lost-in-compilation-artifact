#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
LOG_DIR_BASE="$ROOT_DIR/valgrind_logs"

CXX_COMPILER="${CXX_COMPILER:-${CXX:-clang++}}"
BUILD_TYPE="${BUILD_TYPE:-Release}"
OPT_FLAGS="${OPT_FLAGS:--O3}"
LEVELS="${LEVELS:-44 65 87}"
HARNESSES="${HARNESSES:-sign keypair}"
LTO_CONFIGS="${LTO_CONFIGS:-off on}"
NATIVE_CONFIGS="${NATIVE_CONFIGS:-off on}"
TIMECOP_INCLUDE_DIR="${TIMECOP_INCLUDE_DIR:-}"
EXTRA_CMAKE_ARGS="${EXTRA_CMAKE_ARGS:-}"
BUILD_JOBS="${BUILD_JOBS:-}"
LTO_AR="${LTO_AR:-${CMAKE_CXX_COMPILER_AR:-${CMAKE_AR:-}}}"
LTO_RANLIB="${LTO_RANLIB:-${CMAKE_CXX_COMPILER_RANLIB:-${CMAKE_RANLIB:-}}}"

usage() {
  printf '%s\n' "Usage: $(basename "$0") [options]"
  printf '\n'
  printf '%s\n' "Options:"
  printf '%s\n' "  --cxx <compiler>              C++ compiler for CMake (default: $CXX_COMPILER)"
  printf '%s\n' "  --opt <opt_flags>             CT target optimization flags (default: '$OPT_FLAGS')"
  printf '%s\n' "  --build-type <type>           CMake build type (default: $BUILD_TYPE)"
  printf '%s\n' "  --levels <list>               ML-DSA levels, space/comma/semicolon separated (default: '$LEVELS')"
  printf '%s\n' "  --harnesses <list>            Harnesses: sign, keypair (default: '$HARNESSES')"
  printf '%s\n' "  --lto <list>                  LTO configs: off, on (default: '$LTO_CONFIGS')"
  printf '%s\n' "  --native <list>               Native optimization configs: off, on (default: '$NATIVE_CONFIGS')"
  printf '%s\n' "  --timecop-include <dir>       Directory containing poison.h and toolchain_randombytes.h"
  printf '%s\n' "  --ar <tool>                   Archiver for LTO builds, e.g. llvm-ar or gcc-ar"
  printf '%s\n' "  --ranlib <tool>               Ranlib for LTO builds, e.g. llvm-ranlib or gcc-ranlib"
  printf '%s\n' "  --extra-cmake <args>          Extra CMake args as a quoted string"
  printf '%s\n' "  --build-jobs <n>              Parallel build jobs"
  printf '%s\n' "  -h, --help                    Show this help"
  printf '\n'
  printf '%s\n' "Env overrides:"
  printf '%s\n' "  CXX_COMPILER, CXX, OPT_FLAGS, BUILD_TYPE, LEVELS, HARNESSES,"
  printf '%s\n' "  LTO_CONFIGS, NATIVE_CONFIGS, TIMECOP_INCLUDE_DIR,"
  printf '%s\n' "  EXTRA_CMAKE_ARGS, BUILD_JOBS, LTO_AR, LTO_RANLIB"
  printf '\n'
  printf '%s\n' "Examples:"
  printf '%s\n' "  $(basename "$0") --opt \"-O2 -g\" --lto \"off on\" --native \"off on\""
  printf '%s\n' "  TIMECOP_INCLUDE_DIR=/path/to/timecop/includes HARNESSES=sign $(basename "$0")"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --cxx)
      CXX_COMPILER="$2"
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
    --levels)
      LEVELS="$2"
      shift 2
      ;;
    --harnesses)
      HARNESSES="$2"
      shift 2
      ;;
    --lto)
      LTO_CONFIGS="$2"
      shift 2
      ;;
    --native)
      NATIVE_CONFIGS="$2"
      shift 2
      ;;
    --timecop-include)
      TIMECOP_INCLUDE_DIR="$2"
      shift 2
      ;;
    --ar)
      LTO_AR="$2"
      shift 2
      ;;
    --ranlib)
      LTO_RANLIB="$2"
      shift 2
      ;;
    --extra-cmake)
      EXTRA_CMAKE_ARGS="$2"
      shift 2
      ;;
    --build-jobs)
      BUILD_JOBS="$2"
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

if ! command -v cmake >/dev/null 2>&1; then
  echo "Error: cmake is not installed or not in PATH." >&2
  exit 1
fi

if ! command -v valgrind >/dev/null 2>&1; then
  echo "Error: valgrind is not installed or not in PATH." >&2
  exit 1
fi

if ! command -v "${CXX_COMPILER%% *}" >/dev/null 2>&1; then
  echo "Error: C++ compiler '$CXX_COMPILER' is not in PATH." >&2
  exit 1
fi

list_to_words() {
  printf '%s\n' "$1" | tr ';,' '  '
}

list_to_cmake_list() {
  list_to_words "$1" | awk '{$1=$1; gsub(/[[:space:]]+/, ";"); print}'
}

normalize_words() {
  list_to_words "$1" | awk '{$1=$1; print}'
}

sanitize_tag() {
  printf '%s\n' "$1" | sed -E 's/[^A-Za-z0-9_.-]+/_/g; s/^_+//; s/_+$//'
}

resolve_tool() {
  local tool="$1"

  if [[ -z "$tool" ]]; then
    return 1
  fi

  if [[ "$tool" == */* ]]; then
    if [[ -x "$tool" ]]; then
      printf '%s\n' "$tool"
      return 0
    fi
    return 1
  fi

  command -v "$tool" 2>/dev/null
}

find_first_tool() {
  local tool
  local resolved

  for tool in "$@"; do
    if resolved="$(resolve_tool "$tool")"; then
      printf '%s\n' "$resolved"
      return 0
    fi
  done

  return 1
}

compiler_kind() {
  local compiler_cmd="$1"
  local compiler_base

  compiler_base="$(basename "$compiler_cmd")"
  case "$compiler_base" in
    clang++*|clang*) echo clang ;;
    g++*|gcc*|c++*) echo gcc ;;
    *) echo unknown ;;
  esac
}

compiler_major_version() {
  local compiler_cmd="$1"
  local version

  version="$("$compiler_cmd" -dumpversion 2>/dev/null | sed -E 's/^([0-9]+).*/\1/' || true)"
  if [[ "$version" =~ ^[0-9]+$ ]]; then
    printf '%s\n' "$version"
  fi
}

resolve_lto_tools() {
  local compiler_cmd="${CXX_COMPILER%% *}"
  local kind
  local major
  local ar_tool="$LTO_AR"
  local ranlib_tool="$LTO_RANLIB"
  local -a ar_candidates=()
  local -a ranlib_candidates=()

  kind="$(compiler_kind "$compiler_cmd")"
  major="$(compiler_major_version "$compiler_cmd")"

  if [[ -n "$ar_tool" && -z "$(resolve_tool "$ar_tool" || true)" ]]; then
    echo "Error: requested LTO archiver '$ar_tool' was not found or is not executable." >&2
    exit 1
  fi

  if [[ -n "$ranlib_tool" && -z "$(resolve_tool "$ranlib_tool" || true)" ]]; then
    echo "Error: requested LTO ranlib '$ranlib_tool' was not found or is not executable." >&2
    exit 1
  fi

  if [[ -z "$ar_tool" || -z "$ranlib_tool" ]]; then
    case "$kind" in
      clang)
        if [[ -n "$major" ]]; then
          ar_candidates+=("llvm-ar-$major")
          ranlib_candidates+=("llvm-ranlib-$major")
        fi
        ar_candidates+=(llvm-ar)
        ranlib_candidates+=(llvm-ranlib)
        ;;
      gcc)
        if [[ -n "$major" ]]; then
          ar_candidates+=("gcc-ar-$major")
          ranlib_candidates+=("gcc-ranlib-$major")
        fi
        ar_candidates+=(gcc-ar)
        ranlib_candidates+=(gcc-ranlib)
        ;;
    esac
  fi

  if [[ -z "$ar_tool" && ${#ar_candidates[@]} -gt 0 ]]; then
    ar_tool="$(find_first_tool "${ar_candidates[@]}" || true)"
  else
    ar_tool="$(resolve_tool "$ar_tool" || true)"
  fi

  if [[ -z "$ranlib_tool" && ${#ranlib_candidates[@]} -gt 0 ]]; then
    ranlib_tool="$(find_first_tool "${ranlib_candidates[@]}" || true)"
  else
    ranlib_tool="$(resolve_tool "$ranlib_tool" || true)"
  fi

  LTO_AR="$ar_tool"
  LTO_RANLIB="$ranlib_tool"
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

      /^==[0-9]+==[[:space:]]+(at|by)[[:space:]]/ {
        if (match($0, /\([^()]+:[0-9]+\)/)) {
          loc = substr($0, RSTART + 1, RLENGTH - 2);
          frames[++n_frames] = loc;
        }
        next;
      }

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

pause_on_issue() {
  local level="$1"
  local lto_name="$2"
  local native_name="$3"
  local target="$4"
  local log_file="$5"

  echo
  echo "[!] Valgrind reported issues"
  echo "    level  : $level"
  echo "    lto    : $lto_name"
  echo "    native : $native_name"
  echo "    target : $target"
  echo "    log    : $log_file"
  print_error_locations "$log_file"
}

run_valgrind() {
  local level="$1"
  local lto_name="$2"
  local native_name="$3"
  local target="$4"
  local extra_args="$5"
  local log_file="$6"
  local bin_path="$7"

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
  local -a extra_valgrind_args=()

  if [[ -n "$extra_args" ]]; then
    read -r -a extra_valgrind_args <<< "$extra_args"
  fi

  echo "    -> valgrind $target"

  set +e
  valgrind "${common_args[@]}" "${extra_valgrind_args[@]}" "$bin_path" >"$log_file" 2>&1
  local rc=$?
  set -e

  if grep -Eq "ERROR SUMMARY: [1-9][0-9]* errors" "$log_file"; then
    pause_on_issue "$level" "$lto_name" "$native_name" "$target" "$log_file"
  elif [[ $rc -ne 0 ]]; then
    echo "    !! command exited with code $rc (no Memcheck errors found in log)"
    echo "       log: $log_file"
  fi
}

resolve_binary() {
  local build_dir="$1"
  local target="$2"
  local candidate="$build_dir/$target"

  if [[ -x "$candidate" ]]; then
    printf '%s\n' "$candidate"
    return 0
  fi

  candidate="$build_dir/$BUILD_TYPE/$target"
  if [[ -x "$candidate" ]]; then
    printf '%s\n' "$candidate"
    return 0
  fi

  find "$build_dir" -type f -name "$target" -perm -111 2>/dev/null | head -n1 || true
}

validate_timecop_headers() {
  local default_include_dir="$ROOT_DIR/ct-tests/timecop"

  if [[ -z "$TIMECOP_INCLUDE_DIR" ]] &&
     [[ -f "$default_include_dir/poison.h" ]] &&
     [[ -f "$default_include_dir/toolchain_randombytes.h" ]]; then
    TIMECOP_INCLUDE_DIR="$default_include_dir"
  fi

  if [[ -n "$TIMECOP_INCLUDE_DIR" ]]; then
    for header in poison.h toolchain_randombytes.h; do
      if [[ ! -f "$TIMECOP_INCLUDE_DIR/$header" ]]; then
        echo "Error: missing $TIMECOP_INCLUDE_DIR/$header" >&2
        echo "Set --timecop-include or TIMECOP_INCLUDE_DIR to the directory containing Timecop headers." >&2
        exit 1
      fi
    done
  fi
}

validate_requested_values() {
  local level
  local harness
  local lto
  local native

  for level in $(normalize_words "$LEVELS"); do
    case "$level" in
      44|65|87) ;;
      *)
        echo "Error: unsupported ML-DSA level '$level'." >&2
        exit 2
        ;;
    esac
  done

  for harness in $(normalize_words "$HARNESSES"); do
    case "$harness" in
      sign|keypair) ;;
      *)
        echo "Error: unsupported harness '$harness'." >&2
        exit 2
        ;;
    esac
  done

  for lto in $(normalize_words "$LTO_CONFIGS"); do
    case "$lto" in
      off|on) ;;
      *)
        echo "Error: unsupported LTO config '$lto'. Use 'off', 'on', or both." >&2
        exit 2
        ;;
    esac
  done

  for native in $(normalize_words "$NATIVE_CONFIGS"); do
    case "$native" in
      off|on) ;;
      *)
        echo "Error: unsupported native optimization config '$native'. Use 'off', 'on', or both." >&2
        exit 2
        ;;
    esac
  done
}

validate_requested_values
validate_timecop_headers

LEVEL_WORDS="$(normalize_words "$LEVELS")"
HARNESS_WORDS="$(normalize_words "$HARNESSES")"
LTO_WORDS="$(normalize_words "$LTO_CONFIGS")"
NATIVE_WORDS="$(normalize_words "$NATIVE_CONFIGS")"
CMAKE_HARNESSES="$(list_to_cmake_list "$HARNESSES")"

if [[ " $LTO_WORDS " == *" on "* ]]; then
  resolve_lto_tools
  if [[ -z "$LTO_AR" || -z "$LTO_RANLIB" ]]; then
    echo "Error: LTO was requested, but no compiler LTO archiver tools were found." >&2
    echo "For Clang, install llvm-ar/llvm-ranlib or pass --ar /path/to/llvm-ar --ranlib /path/to/llvm-ranlib." >&2
    echo "For GCC, install gcc-ar/gcc-ranlib or pass --ar /path/to/gcc-ar --ranlib /path/to/gcc-ranlib." >&2
    exit 1
  fi
fi

RUN_TAG="$(sanitize_tag "${CXX_COMPILER}_${BUILD_TYPE}_${OPT_FLAGS}_${LEVEL_WORDS}_${HARNESS_WORDS}_${LTO_WORDS}_${NATIVE_WORDS}")"
LOG_DIR="$LOG_DIR_BASE-$RUN_TAG"
mkdir -p "$LOG_DIR"

targets=()
for level in $LEVEL_WORDS; do
  for harness in $HARNESS_WORDS; do
    targets+=("ml_dsa_${level}_ct_${harness}")
  done
done

echo "[+] Root: $ROOT_DIR"
echo "[+] Logs: $LOG_DIR"
echo "[+] C++ compiler: $CXX_COMPILER"
echo "[+] Build type: $BUILD_TYPE"
echo "[+] CT opt flags: $OPT_FLAGS"
echo "[+] Levels: $LEVEL_WORDS"
echo "[+] Harnesses: $HARNESS_WORDS"
echo "[+] LTO configs: $LTO_WORDS"
if [[ " $LTO_WORDS " == *" on "* ]]; then
  echo "[+] LTO archiver: $LTO_AR"
  echo "[+] LTO ranlib: $LTO_RANLIB"
fi
echo "[+] Native configs: $NATIVE_WORDS"
if [[ -n "$TIMECOP_INCLUDE_DIR" ]]; then
  echo "[+] Timecop include: $TIMECOP_INCLUDE_DIR"
else
  echo "[+] Timecop include: compiler/system search paths"
fi
if [[ -n "$EXTRA_CMAKE_ARGS" ]]; then
  echo "[+] Extra CMake args: $EXTRA_CMAKE_ARGS"
fi

for lto in $LTO_WORDS; do
  case "$lto" in
    off)
      lto_bool=OFF
      lto_name=nolto
      ;;
    on)
      lto_bool=ON
      lto_name=lto
      ;;
  esac

  for native in $NATIVE_WORDS; do
    case "$native" in
      off)
        native_bool=OFF
        native_name=nonative
        ;;
      on)
        native_bool=ON
        native_name=native
        ;;
    esac

    build_tag="$(sanitize_tag "${CXX_COMPILER}_${BUILD_TYPE}_${OPT_FLAGS}_${lto_name}_${native_name}_${LEVEL_WORDS}_${HARNESS_WORDS}")"
    build_dir="$ROOT_DIR/build_valgrind_$build_tag"

    cmake_cmd=(
      -S "$ROOT_DIR"
      -B "$build_dir"
      "-DCMAKE_BUILD_TYPE=$BUILD_TYPE"
      "-DCMAKE_CXX_COMPILER=$CXX_COMPILER"
      -DML_DSA_BUILD_CT_TESTS=ON
      "-DML_DSA_CT_HARNESSES=$CMAKE_HARNESSES"
      "-DML_DSA_CT_OPT_FLAGS=$OPT_FLAGS"
      "-DML_DSA_ENABLE_LTO=$lto_bool"
      "-DML_DSA_CT_ENABLE_LTO=$lto_bool"
      "-DML_DSA_REQUIRE_LTO=$lto_bool"
      "-DML_DSA_NATIVE_OPT=$native_bool"
    )
    if [[ "$lto_bool" == "ON" ]]; then
      if [[ -n "$LTO_AR" && -n "$LTO_RANLIB" ]]; then
        cmake_cmd+=(
          "-DCMAKE_AR=$LTO_AR"
          "-DCMAKE_RANLIB=$LTO_RANLIB"
          "-DCMAKE_CXX_COMPILER_AR=$LTO_AR"
          "-DCMAKE_CXX_COMPILER_RANLIB=$LTO_RANLIB"
        )
      else
        echo "    !! LTO tools were not found; this configuration may fall back to non-LTO"
      fi
    fi
    if [[ -n "$TIMECOP_INCLUDE_DIR" ]]; then
      cmake_cmd+=("-DML_DSA_CTGRIND_INCLUDE_DIR=$TIMECOP_INCLUDE_DIR")
    fi

    echo
    echo "================================================================="
    echo "[+] LTO config: $lto_name | native config: $native_name"
    echo "================================================================="
    echo "    -> configure: $build_dir"

    set +e
    # shellcheck disable=SC2086
    cmake "${cmake_cmd[@]}" $EXTRA_CMAKE_ARGS
    cfg_rc=$?
    set -e

    if [[ $cfg_rc -ne 0 ]]; then
      echo "    !! configure failed, skipping $lto_name/$native_name"
      continue
    fi

    build_cmd=(cmake --build "$build_dir" --config "$BUILD_TYPE" --target "${targets[@]}")
    if [[ -n "$BUILD_JOBS" ]]; then
      build_cmd+=(--parallel "$BUILD_JOBS")
    fi

    echo "    -> build: ${targets[*]}"
    set +e
    "${build_cmd[@]}"
    build_rc=$?
    set -e

    if [[ $build_rc -ne 0 ]]; then
      echo "    !! build failed, skipping $lto_name/$native_name"
      continue
    fi

    for level in $LEVEL_WORDS; do
      for harness in $HARNESS_WORDS; do
        target="ml_dsa_${level}_ct_${harness}"
        bin_path="$(resolve_binary "$build_dir" "$target")"

        if [[ -z "$bin_path" || ! -x "$bin_path" ]]; then
          echo "    !! executable not found for $target, skipping"
          continue
        fi

        log_file="$LOG_DIR/${target}_${lto_name}_${native_name}.log"
        extra_valgrind_args=""

        if [[ "$harness" == "sign" ]]; then
          extra_valgrind_args="--max-stackframe=13743760 --main-stacksize=18388608"
        fi

        run_valgrind "ml_dsa_$level" "$lto_name" "$native_name" "$target" "$extra_valgrind_args" "$log_file" "$bin_path"
      done
    done
  done
done

echo
echo "[+] Done. Logs are in: $LOG_DIR"
