#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$SCRIPT_DIR"
LOG_DIR_BASE="${LOG_DIR_BASE:-$ROOT_DIR/valgrind_logs}"

CC_COMPILER="${CC_COMPILER:-${CC:-clang}}"
CROSS_PREFIX="${CROSS_PREFIX:-}"
OPT_FLAGS="${OPT_FLAGS:--O3}"
LEVELS="${LEVELS:-44 65 87}"
HARNESSES="${HARNESSES:-sign keypair}"
LTO_CONFIGS="${LTO_CONFIGS:-off on}"
BACKEND_CONFIGS="${BACKEND_CONFIGS:-${NATIVE_CONFIGS:-auto}}"
AUTO_CONFIG="${AUTO_CONFIG:-${AUTO:-}}"
SHA3_CONFIG="${SHA3_CONFIG:-}"
TIMECOP_INCLUDE_DIR="${TIMECOP_INCLUDE_DIR:-}"
EXTRA_MAKE_ARGS="${EXTRA_MAKE_ARGS:-}"
BUILD_JOBS="${BUILD_JOBS:-}"
VALGRIND_BIN="${VALGRIND_BIN:-valgrind}"
VALGRIND_FLAGS="${VALGRIND_FLAGS:---variable-latency-errors=yes}"
LTO_AR="${LTO_AR:-}"
LTO_RANLIB="${LTO_RANLIB:-}"

failures=0

usage() {
  printf '%s\n' "Usage: $(basename "$0") [options]"
  printf '\n'
  printf '%s\n' "Options:"
  printf '%s\n' "  --cc <compiler>               C compiler for Make (default: $CC_COMPILER)"
  printf '%s\n' "  --cross-prefix <prefix>       Make CROSS_PREFIX for target architecture detection"
  printf '%s\n' "  --opt <opt_flags>             Extra CFLAGS, appended after repo defaults (default: '$OPT_FLAGS')"
  printf '%s\n' "  --levels <list>               ML-DSA levels, space/comma/semicolon separated (default: '$LEVELS')"
  printf '%s\n' "  --harnesses <list>            Harnesses: sign, keygen/keypair (default: '$HARNESSES')"
  printf '%s\n' "  --lto <list>                  LTO configs: off, on; 'on' adds -flto (default: '$LTO_CONFIGS')"
  printf '%s\n' "  --backends <list>             Backend configs: auto, scalar, native,"
  printf '%s\n' "                                x86-sse2, x86-avx2,"
  printf '%s\n' "                                aarch64-nosha3, aarch64-sha3"
  printf '%s\n' "                                (default: '$BACKEND_CONFIGS')"
  printf '%s\n' "  --native <list>               Legacy alias: off/on maps to scalar/native"
  printf '%s\n' "  --auto <0|1>                  Override Make AUTO for every backend config"
  printf '%s\n' "  --sha3 <0|1|auto>             Override MK_COMPILER_SUPPORTS_SHA3 for native"
  printf '%s\n' "  --timecop-include <dir>       Directory containing poison.h and toolchain_randombytes.h"
  printf '%s\n' "  --valgrind <path>             Valgrind/ct-grind binary (default: $VALGRIND_BIN)"
  printf '%s\n' "  --valgrind-flags <args>       Extra Valgrind args (default: '$VALGRIND_FLAGS')"
  printf '%s\n' "  --ar <tool>                   Archiver for LTO builds, e.g. llvm-ar or gcc-ar"
  printf '%s\n' "  --ranlib <tool>               Validated for LTO parity; this Makefile does not call ranlib"
  printf '%s\n' "  --extra-make <args>           Extra Make args as a quoted string"
  printf '%s\n' "  --build-jobs <n>              Parallel build jobs"
  printf '%s\n' "  -h, --help                    Show this help"
  printf '\n'
  printf '%s\n' "Env overrides:"
  printf '%s\n' "  CC_COMPILER, CC, CROSS_PREFIX, OPT_FLAGS, LEVELS, HARNESSES,"
  printf '%s\n' "  LTO_CONFIGS,"
  printf '%s\n' "  BACKEND_CONFIGS, NATIVE_CONFIGS, AUTO_CONFIG, AUTO, SHA3_CONFIG,"
  printf '%s\n' "  TIMECOP_INCLUDE_DIR,"
  printf '%s\n' "  EXTRA_MAKE_ARGS, BUILD_JOBS, VALGRIND_BIN, VALGRIND_FLAGS,"
  printf '%s\n' "  LTO_AR, LTO_RANLIB, LOG_DIR_BASE"
  printf '\n'
  printf '%s\n' "Examples:"
  printf '%s\n' "  $(basename "$0") --opt \"-O2 -g\" --backends auto"
  printf '%s\n' "  $(basename "$0") --backends \"scalar x86-sse2 x86-avx2\" --lto \"off on\""
  printf '%s\n' "  TIMECOP_INCLUDE_DIR=/path/to/timecop/includes HARNESSES=sign $(basename "$0")"
  printf '%s\n' "  VALGRIND_FLAGS='' $(basename "$0") --harnesses keypair --backends scalar"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --cc)
      CC_COMPILER="$2"
      shift 2
      ;;
    --cross-prefix)
      CROSS_PREFIX="$2"
      shift 2
      ;;
    --opt)
      OPT_FLAGS="$2"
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
    --backends|--backend-matrix)
      BACKEND_CONFIGS="$2"
      shift 2
      ;;
    --native)
      BACKEND_CONFIGS="$2"
      shift 2
      ;;
    --auto)
      AUTO_CONFIG="$2"
      shift 2
      ;;
    --sha3)
      SHA3_CONFIG="$2"
      shift 2
      ;;
    --timecop-include)
      TIMECOP_INCLUDE_DIR="$2"
      shift 2
      ;;
    --valgrind)
      VALGRIND_BIN="$2"
      shift 2
      ;;
    --valgrind-flags)
      VALGRIND_FLAGS="$2"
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
    --extra-make)
      EXTRA_MAKE_ARGS="$2"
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

list_to_words() {
  printf '%s\n' "$1" | tr ';,' '  '
}

normalize_words() {
  list_to_words "$1" | awk '{$1=$1; print}'
}

sanitize_tag() {
  printf '%s\n' "$1" | sed -E 's/[^A-Za-z0-9_.-]+/_/g; s/^_+//; s/_+$//'
}

canonical_harness() {
  case "$1" in
    sign) echo sign ;;
    keygen|keypair) echo keygen ;;
    *)
      echo "Error: unsupported harness '$1'. Use 'sign', 'keygen', or 'keypair'." >&2
      exit 2
      ;;
  esac
}

detect_target_arch() {
  local arch

  if [[ -n "$CROSS_PREFIX" ]]; then
    case "$CROSS_PREFIX" in
      *x86_64*) echo x86_64 ;;
      *aarch64_be*) echo aarch64_be ;;
      *aarch64*) echo aarch64 ;;
      *riscv64*) echo riscv64 ;;
      *riscv32*) echo riscv32 ;;
      *powerpc64le*) echo powerpc64le ;;
      *arm-none-eabi-*) echo arm ;;
      *) echo unknown ;;
    esac
    return
  fi

  arch="$(uname -m)"
  case "$arch" in
    amd64) echo x86_64 ;;
    arm64) echo aarch64 ;;
    *) echo "$arch" ;;
  esac
}

host_supports_x86_feature() {
  local feature="$1"

  if [[ -n "$CROSS_PREFIX" ]]; then
    return 0
  fi

  case "$(uname -s)-$(uname -m)" in
    Linux-x86_64)
      grep -qw "$feature" /proc/cpuinfo 2>/dev/null
      ;;
    Darwin-x86_64)
      case "$feature" in
        avx2) sysctl -n machdep.cpu.leaf7_features 2>/dev/null | grep -qw AVX2 ;;
        bmi2) sysctl -n machdep.cpu.leaf7_features 2>/dev/null | grep -qw BMI2 ;;
        sse2) sysctl -n machdep.cpu.features 2>/dev/null | grep -qw SSE2 ;;
        *) return 1 ;;
      esac
      ;;
    *)
      return 1
      ;;
  esac
}

compiler_binary() {
  local cc="${CC_COMPILER%% *}"

  if [[ -n "$CROSS_PREFIX" ]]; then
    printf '%s\n' "$CROSS_PREFIX$cc"
  else
    printf '%s\n' "$cc"
  fi
}

compiler_supports_avx2() {
  local cc

  cc="$(compiler_binary)"

  printf '%s\n' 'int main(void) { __asm__("vpxor %%ymm0, %%ymm1, %%ymm2" ::: "ymm0", "ymm1", "ymm2"); return 0; }' |
    "$cc" -mavx2 -x c - -c -o /dev/null >/dev/null 2>&1
}

compiler_supports_bmi2() {
  local cc

  cc="$(compiler_binary)"

  printf '%s\n' 'int main(void) { __asm__("pdep %%eax, %%ebx, %%ecx" ::: "eax", "ebx", "ecx"); return 0; }' |
    "$cc" -mbmi2 -x c - -c -o /dev/null >/dev/null 2>&1
}

compiler_supports_sse2() {
  local cc

  cc="$(compiler_binary)"

  printf '%s\n' 'int main(void) { __asm__("pxor %%xmm0, %%xmm1" ::: "xmm0", "xmm1"); return 0; }' |
    "$cc" -msse2 -x c - -c -o /dev/null >/dev/null 2>&1
}

compiler_supports_sha3() {
  local cc

  cc="$(compiler_binary)"

  printf '%s\n' 'int main(void) { __asm__("eor3 v0.16b, v1.16b, v2.16b, v3.16b" ::: "v0", "v1", "v2", "v3"); return 0; }' |
    "$cc" -march=armv8.4-a+sha3 -x c - -c -o /dev/null >/dev/null 2>&1
}

auto_backend_configs() {
  local arch

  arch="$(detect_target_arch)"
  case "$arch" in
    x86_64)
      printf '%s\n' scalar
      if compiler_supports_sse2 && host_supports_x86_feature sse2; then
        printf '%s\n' x86-sse2
      else
        echo "Info: skipping x86-sse2 backend; host/compiler SSE2 support was not detected." >&2
      fi
      if compiler_supports_avx2 && compiler_supports_bmi2 &&
         host_supports_x86_feature avx2 && host_supports_x86_feature bmi2; then
        printf '%s\n' x86-avx2
      else
        echo "Info: skipping x86-avx2 backend; host/compiler AVX2+BMI2 support was not detected." >&2
      fi
      ;;
    aarch64)
      printf '%s\n' scalar
      printf '%s\n' aarch64-nosha3
      if [[ "$SHA3_CONFIG" == "1" ]] && compiler_supports_sha3; then
        printf '%s\n' aarch64-sha3
      fi
      ;;
    *)
      printf '%s\n' scalar
      printf '%s\n' native
      ;;
  esac
}

canonical_backend() {
  case "$1" in
    auto) echo auto ;;
    off|noopt|no-opt|scalar) echo scalar ;;
    on|opt|native) echo native ;;
    sse2|x86-sse2|x86_sse2) echo x86-sse2 ;;
    x86|x86_64|avx2|x86-avx2|x86_avx2) echo x86-avx2 ;;
    x86-noavx2|x86_noavx2|noavx2) echo x86-sse2 ;;
    aarch64|arm64|aarch64-native|aarch64-nosha3|aarch64_nosha3|arm64-nosha3)
      echo aarch64-nosha3
      ;;
    sha3|aarch64-sha3|aarch64_sha3|arm64-sha3)
      echo aarch64-sha3
      ;;
    *)
      echo "Error: unsupported backend config '$1'." >&2
      echo "Use 'auto', 'scalar', 'native', 'x86-sse2', 'x86-avx2', 'aarch64-nosha3', or 'aarch64-sha3'." >&2
      exit 2
      ;;
  esac
}

expand_backend_configs() {
  local backend
  local canonical

  for backend in $(normalize_words "$1"); do
    canonical="$(canonical_backend "$backend")"
    if [[ "$canonical" == "auto" ]]; then
      auto_backend_configs
    else
      printf '%s\n' "$canonical"
    fi
  done | awk '!seen[$0]++ { print }'
}

validate_backend_arch_compatibility() {
  local arch="$1"
  local backend

  for backend in $BACKEND_WORDS; do
    case "$backend" in
      x86-*)
        if [[ "$arch" != "x86_64" ]]; then
          echo "Error: backend '$backend' requires target architecture x86_64, detected '$arch'." >&2
          echo "Run it on an x86_64 host or pass --cross-prefix for a matching target setup." >&2
          exit 2
        fi
        ;;
      aarch64-*)
        if [[ "$arch" != "aarch64" ]]; then
          echo "Error: backend '$backend' requires target architecture aarch64, detected '$arch'." >&2
          echo "Run it on an AArch64 host or pass --cross-prefix for a matching target setup." >&2
          exit 2
        fi
        ;;
    esac
  done
}

configure_backend() {
  local backend="$1"
  local sha3_value

  backend_name="$backend"
  backend_opt=1
  backend_auto="${AUTO_CONFIG:-1}"
  backend_cflags=""
  backend_feature_args=()

  case "$backend" in
    scalar)
      backend_opt=0
      backend_auto="${AUTO_CONFIG:-0}"
      backend_feature_args=(
        MK_COMPILER_SUPPORTS_AVX2=0
        MK_COMPILER_SUPPORTS_BMI2=0
        MK_COMPILER_SUPPORTS_SHA3=0
        MK_COMPILER_SUPPORTS_RVV=0
      )
      ;;
    native)
      if [[ "$(detect_target_arch)" == "aarch64" ]]; then
        sha3_value="${SHA3_CONFIG:-0}"
        if [[ "$sha3_value" != "auto" ]]; then
          backend_feature_args+=(MK_COMPILER_SUPPORTS_SHA3="$sha3_value")
        fi
      fi
      ;;
    x86-sse2)
      backend_cflags="-msse2"
      backend_feature_args=(
        MK_COMPILER_SUPPORTS_SSE2=1
        MK_HOST_SUPPORTS_SSE2=1
        MK_COMPILER_SUPPORTS_AVX2=0
        MK_COMPILER_SUPPORTS_BMI2=0
        MK_HOST_SUPPORTS_AVX2=0
        MK_HOST_SUPPORTS_BMI2=0
        MK_COMPILER_SUPPORTS_SHA3=0
      )
      ;;
    x86-avx2)
      backend_feature_args=(
        MK_COMPILER_SUPPORTS_SSE2=1
        MK_HOST_SUPPORTS_SSE2=1
        MK_COMPILER_SUPPORTS_AVX2=1
        MK_COMPILER_SUPPORTS_BMI2=1
        MK_HOST_SUPPORTS_AVX2=1
        MK_HOST_SUPPORTS_BMI2=1
        MK_COMPILER_SUPPORTS_SHA3=0
      )
      ;;
    aarch64-nosha3)
      backend_feature_args=(MK_COMPILER_SUPPORTS_SHA3=0)
      ;;
    aarch64-sha3)
      backend_feature_args=(
        MK_COMPILER_SUPPORTS_SHA3=1
        MK_HOST_SUPPORTS_SHA3=1
      )
      ;;
  esac
}

build_target_for() {
  local level="$1"
  local harness="$2"

  case "$(canonical_harness "$harness")" in
    sign) echo "ct_sign_$level" ;;
    keygen) echo "ct_keygen_$level" ;;
  esac
}

run_target_for() {
  local level="$1"
  local harness="$2"

  case "$(canonical_harness "$harness")" in
    sign) echo "run_ct_sign_$level" ;;
    keygen) echo "run_ct_keygen_$level" ;;
  esac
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
  local version

  compiler_base="$(basename "$compiler_cmd")"
  case "$compiler_base" in
    clang*) echo clang ;;
    gcc*) echo gcc ;;
    *)
      version="$("$compiler_cmd" --version 2>/dev/null | head -n1 || true)"
      case "$version" in
        *[Cc]lang*) echo clang ;;
        *GCC*|*gcc*) echo gcc ;;
        *) echo unknown ;;
      esac
      ;;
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
  local compiler_cmd
  local kind
  local major
  local ar_tool="$LTO_AR"
  local ranlib_tool="$LTO_RANLIB"
  local -a ar_candidates=()
  local -a ranlib_candidates=()

  compiler_cmd="$(compiler_binary)"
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

report_valgrind_issue() {
  local level="$1"
  local lto_name="$2"
  local backend_name="$3"
  local target="$4"
  local log_file="$5"

  echo
  echo "[!] Valgrind reported issues"
  echo "    level  : $level"
  echo "    lto    : $lto_name"
  echo "    backend: $backend_name"
  echo "    target : $target"
  echo "    log    : $log_file"
  print_error_locations "$log_file"
}

make_wrapper_for() {
  local harness="$1"
  local -a args=(
    "$VALGRIND_BIN"
    --tool=memcheck
    --vex-guest-max-insns=55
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
  local -a extra_args=()

  if [[ -n "$VALGRIND_FLAGS" ]]; then
    read -r -a extra_args <<< "$VALGRIND_FLAGS"
    args+=("${extra_args[@]}")
  fi

  if [[ "$(canonical_harness "$harness")" == "sign" ]]; then
    args+=(--max-stackframe=13743760 --main-stacksize=18388608)
  fi

  printf '%s ' "${args[@]}"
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
  local backend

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
    canonical_harness "$harness" >/dev/null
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

  for backend in $(normalize_words "$BACKEND_CONFIGS"); do
    canonical_backend "$backend" >/dev/null
  done

  if [[ -n "$AUTO_CONFIG" ]]; then
    case "$AUTO_CONFIG" in
      0|1) ;;
      *)
        echo "Error: unsupported AUTO setting '$AUTO_CONFIG'. Use 0 or 1." >&2
        exit 2
        ;;
    esac
  fi

  if [[ -n "$SHA3_CONFIG" ]]; then
    case "$SHA3_CONFIG" in
      0|1|auto) ;;
      *)
        echo "Error: unsupported SHA3 setting '$SHA3_CONFIG'. Use 0, 1, or auto." >&2
        exit 2
        ;;
    esac
  fi
}

if ! command -v make >/dev/null 2>&1; then
  echo "Error: make is not installed or not in PATH." >&2
  exit 1
fi

if ! command -v "$VALGRIND_BIN" >/dev/null 2>&1; then
  echo "Error: valgrind binary '$VALGRIND_BIN' is not installed or not in PATH." >&2
  exit 1
fi

if ! command -v "$(compiler_binary)" >/dev/null 2>&1; then
  echo "Error: C compiler '$(compiler_binary)' is not in PATH." >&2
  exit 1
fi

validate_requested_values
validate_timecop_headers

LEVEL_WORDS="$(normalize_words "$LEVELS")"
HARNESS_WORDS="$(normalize_words "$HARNESSES")"
LTO_WORDS="$(normalize_words "$LTO_CONFIGS")"
BACKEND_WORDS="$(expand_backend_configs "$BACKEND_CONFIGS" | xargs)"
if [[ -z "$BACKEND_WORDS" ]]; then
  echo "Error: no backend configs selected." >&2
  exit 2
fi
TARGET_ARCH="$(detect_target_arch)"
validate_backend_arch_compatibility "$TARGET_ARCH"

if [[ " $LTO_WORDS " == *" on "* ]]; then
  resolve_lto_tools
  if [[ -z "$LTO_AR" ]]; then
    echo "Error: LTO was requested, but no compiler LTO archiver was found." >&2
    echo "For Clang, install llvm-ar or pass --ar /path/to/llvm-ar." >&2
    echo "For GCC, install gcc-ar or pass --ar /path/to/gcc-ar." >&2
    exit 1
  fi
fi

RUN_TAG="$(sanitize_tag "${CROSS_PREFIX}_${CC_COMPILER}_${OPT_FLAGS}_${LEVEL_WORDS}_${HARNESS_WORDS}_${LTO_WORDS}_${BACKEND_WORDS}_${AUTO_CONFIG}_${SHA3_CONFIG}_${TIMECOP_INCLUDE_DIR}")"
LOG_DIR="$LOG_DIR_BASE-$RUN_TAG"
mkdir -p "$LOG_DIR"

build_targets=()
for level in $LEVEL_WORDS; do
  for harness in $HARNESS_WORDS; do
    build_targets+=("$(build_target_for "$level" "$harness")")
  done
done

echo "[+] Root: $ROOT_DIR"
echo "[+] Logs: $LOG_DIR"
echo "[+] C compiler: $CC_COMPILER"
echo "[+] Cross prefix: ${CROSS_PREFIX:-<none>}"
echo "[+] Extra CFLAGS: $OPT_FLAGS"
echo "[+] Levels: $LEVEL_WORDS"
echo "[+] Harnesses: $HARNESS_WORDS"
echo "[+] LTO configs: $LTO_WORDS"
echo "[+] Backend configs: $BACKEND_WORDS"
echo "[+] AUTO override: ${AUTO_CONFIG:-<backend-specific>}"
echo "[+] SHA3 override: ${SHA3_CONFIG:-<backend-specific>}"
echo "[+] Detected target architecture: $TARGET_ARCH"
echo "[+] Valgrind: $VALGRIND_BIN"
echo "[+] Valgrind flags: ${VALGRIND_FLAGS:-<none>}"
if [[ -n "$TIMECOP_INCLUDE_DIR" ]]; then
  echo "[+] Timecop include: $TIMECOP_INCLUDE_DIR"
else
  echo "[+] Timecop include: compiler/system search paths"
fi
if [[ " $LTO_WORDS " == *" on "* ]]; then
  echo "[+] LTO archiver: $LTO_AR"
  if [[ -n "$LTO_RANLIB" ]]; then
    echo "[+] LTO ranlib: $LTO_RANLIB (validated, not used by this Makefile)"
  fi
fi
if [[ -n "$EXTRA_MAKE_ARGS" ]]; then
  echo "[+] Extra Make args: $EXTRA_MAKE_ARGS"
fi

for lto in $LTO_WORDS; do
  case "$lto" in
    off)
      lto_name=nolto
      lto_cflags=""
      lto_ldflags=""
      ;;
    on)
      lto_name=lto
      lto_cflags="-flto"
      lto_ldflags="-flto"
      ;;
  esac

  for backend in $BACKEND_WORDS; do
    configure_backend "$backend"

    build_tag="$(sanitize_tag "${CROSS_PREFIX}_${CC_COMPILER}_${OPT_FLAGS}_${lto_name}_${backend_name}_${backend_auto}_${LEVEL_WORDS}_${HARNESS_WORDS}_${TIMECOP_INCLUDE_DIR}_${EXTRA_MAKE_ARGS}")"
    build_dir="$ROOT_DIR/build_valgrind_$build_tag"

    variant_cflags="$OPT_FLAGS"
    if [[ -n "$backend_cflags" ]]; then
      variant_cflags="$variant_cflags $backend_cflags"
    fi
    if [[ -n "$lto_cflags" ]]; then
      variant_cflags="$variant_cflags $lto_cflags"
    fi
    if [[ -n "$TIMECOP_INCLUDE_DIR" ]]; then
      variant_cflags="$variant_cflags -I$TIMECOP_INCLUDE_DIR"
    fi

    make_env=(
      env
      "CFLAGS=$variant_cflags"
      "LDFLAGS=$lto_ldflags"
    )
    make_base=(
      make
      -C "$ROOT_DIR"
      "BUILD_DIR=$build_dir"
      "CC=$CC_COMPILER"
      "OPT=$backend_opt"
      "AUTO=$backend_auto"
    )
    if [[ -n "$CROSS_PREFIX" ]]; then
      make_base+=("CROSS_PREFIX=$CROSS_PREFIX")
    fi
    make_base+=("${backend_feature_args[@]}")
    if [[ "$lto" == "on" ]]; then
      make_base+=("CC_AR=$LTO_AR")
    fi
    if [[ -n "$BUILD_JOBS" ]]; then
      make_base+=("-j$BUILD_JOBS")
    fi
    if [[ -n "$EXTRA_MAKE_ARGS" ]]; then
      read -r -a extra_make_args <<< "$EXTRA_MAKE_ARGS"
      make_base+=("${extra_make_args[@]}")
    fi

    echo
    echo "================================================================="
    echo "[+] LTO config: $lto_name | backend config: $backend_name"
    echo "================================================================="
    echo "    -> build dir: $build_dir"
    echo "    -> make: OPT=$backend_opt AUTO=$backend_auto ${backend_feature_args[*]}"
    echo "    -> build: ${build_targets[*]}"

    build_log="$LOG_DIR/build_${lto_name}_${backend_name}.log"
    set +e
    "${make_env[@]}" "${make_base[@]}" "${build_targets[@]}" >"$build_log" 2>&1
    build_rc=$?
    set -e

    if [[ $build_rc -ne 0 ]]; then
      failures=$((failures + 1))
      echo "    !! build failed, skipping $lto_name/$backend_name"
      echo "       log: $build_log"
      continue
    fi

    for level in $LEVEL_WORDS; do
      for harness in $HARNESS_WORDS; do
        canonical="$(canonical_harness "$harness")"
        run_target="$(run_target_for "$level" "$canonical")"
        log_file="$LOG_DIR/${run_target}_${lto_name}_${backend_name}.log"
        wrapper="$(make_wrapper_for "$canonical")"

        echo "    -> valgrind $run_target"
        set +e
        "${make_env[@]}" "${make_base[@]}" "EXEC_WRAPPER=$wrapper" "$run_target" >"$log_file" 2>&1
        run_rc=$?
        set -e

        if grep -Eq "ERROR SUMMARY: [1-9][0-9]* errors" "$log_file"; then
          failures=$((failures + 1))
          report_valgrind_issue "ml_dsa_$level" "$lto_name" "$backend_name" "$run_target" "$log_file"
        elif [[ $run_rc -ne 0 ]]; then
          failures=$((failures + 1))
          echo "    !! command exited with code $run_rc (no Memcheck errors found in log)"
          echo "       log: $log_file"
        fi
      done
    done
  done
done

echo
echo "[+] Done. Logs are in: $LOG_DIR"

if [[ $failures -ne 0 ]]; then
  echo "[!] Failures: $failures"
  exit 1
fi
