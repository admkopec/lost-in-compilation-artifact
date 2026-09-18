#!/usr/bin/env bash
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; CT="$ROOT/ct-tests"
TIMECOP_INCLUDE_DIR="${TIMECOP_INCLUDE_DIR:-$ROOT/../../pqdss-toolchain/ct-tools/timecop/src}"
CCS="${CCS:-${CC_MATRIX:-gcc clang}}"; OPTS="${OPTS:-${OPT_MATRIX:--O0 -Os -O1 -O2 -O3}}"; LTO="${LTO:-${LTO_MATRIX:-off}}"; HARNESSES="${HARNESSES:-ct_keygen ct_sign}"
PROFILE="${PROFILE:-full}"; THASHES="${THASHES:-simple robust}"; VALGRIND="${VALGRIND:-valgrind}"; BUILD_ONLY=0; DRY_RUN=0; failures=0
ARCH="$(uname -m)"
case "$ARCH" in arm64|aarch64) DEFAULT_BACKENDS="ref shake-a64";; x86_64|amd64) DEFAULT_BACKENDS="ref sha2-avx2 shake-avx2 haraka-aesni";; *) DEFAULT_BACKENDS="ref";; esac
BACKENDS="${BACKENDS:-$DEFAULT_BACKENDS}"
cpu_features() { if [[ -r /proc/cpuinfo ]]; then awk -F: '/^(flags|Features)/ {print tolower($2); exit}' /proc/cpuinfo; elif command -v sysctl >/dev/null; then sysctl -n machdep.cpu.features machdep.cpu.leaf7_features 2>/dev/null | tr '[:upper:]' '[:lower:]'; fi; }
CPU_FEATURES=" $(cpu_features) "; has_feature() { [[ "$CPU_FEATURES" == *" $1 "* ]]; }
while [[ $# -gt 0 ]]; do case "$1" in
  --profile) PROFILE="$2"; shift 2;; --compilers) CCS="$2"; shift 2;; --opts) OPTS="$2"; shift 2;; --lto) LTO="$2"; shift 2;;
  --backends) BACKENDS="$2"; shift 2;; --thashes) THASHES="$2"; shift 2;; --harnesses) HARNESSES="$2"; shift 2;;
  --build-only) BUILD_ONLY=1; shift;; --dry-run) DRY_RUN=1; shift;;
  -h|--help) echo "Usage: $0 [--profile smoke|full] [--backends 'ref sha2-avx2 shake-avx2 haraka-aesni shake-a64'] [--thashes 'simple robust'] [--compilers 'gcc clang'] [--opts '-O0 -Os -O1 -O2 -O3'] [--lto 'off on'] [--harnesses 'ct_keygen ct_sign'] [--build-only|--dry-run]"; exit 0;;
  *) echo "Unknown option: $1" >&2; exit 2;; esac; done
SMOKE_PARAMS="sha2-128f shake-128f haraka-128f"
FULL_PARAMS="sha2-128s sha2-128f sha2-192s sha2-192f sha2-256s sha2-256f shake-128s shake-128f shake-192s shake-192f shake-256s shake-256f haraka-128s haraka-128f haraka-192s haraka-192f haraka-256s haraka-256f"
[[ "$PROFILE" == full ]] && PARAMS="$FULL_PARAMS" || PARAMS="$SMOKE_PARAMS"
EXTRA_CT=""; (( BUILD_ONLY )) && EXTRA_CT=-DSLH_CT_NO_VALGRIND
if (( ! BUILD_ONLY && ! DRY_RUN )); then command -v "$VALGRIND" >/dev/null || { echo "Valgrind not found" >&2; exit 2; }; [[ -f "$TIMECOP_INCLUDE_DIR/poison.h" ]] || { echo "poison.h not found: $TIMECOP_INCLUDE_DIR" >&2; exit 2; }; fi
mkdir -p "$CT/build" "$CT/valgrind_logs"
VG=(--tool=memcheck --vex-guest-max-insns=55 --track-origins=yes --read-var-info=yes --num-callers=50 --leak-check=full --show-leak-kinds=all --errors-for-leak-kinds=all --error-exitcode=99 -s --variable-latency-errors=yes)
for backend in ${BACKENDS//,/ }; do
  case "$backend" in ref) bflags="";; sha2-avx2|shake-avx2) bflags="-mavx2 -mbmi2 -mpopcnt";; haraka-aesni) bflags="-maes -msse2";; shake-a64) bflags="-march=armv8.2-a+sha3";; *) echo "Unknown backend: $backend" >&2; failures=$((failures+1)); continue;; esac
  [[ "$backend" == *-avx2 && ( "$ARCH" != x86_64 && "$ARCH" != amd64 ) ]] && { echo "Skipping $backend on $ARCH"; continue; }
  [[ "$backend" == *-avx2 ]] && ! has_feature avx2 && { echo "Skipping $backend: AVX2 unavailable"; continue; }
  [[ "$backend" == haraka-aesni && ( "$ARCH" != x86_64 && "$ARCH" != amd64 ) ]] && { echo "Skipping $backend on $ARCH"; continue; }
  [[ "$backend" == haraka-aesni ]] && ! has_feature aes && { echo "Skipping $backend: AES-NI unavailable"; continue; }
  [[ "$backend" == shake-a64 && ( "$ARCH" != arm64 && "$ARCH" != aarch64 ) ]] && { echo "Skipping $backend on $ARCH"; continue; }
  [[ "$backend" == shake-a64 && $BUILD_ONLY -eq 0 && $DRY_RUN -eq 0 ]] && { echo "Skipping $backend: Valgrind/LibVEX does not decode the required FEAT_SHA3 instructions (use --build-only to compile it)"; continue; }
  [[ -d "$ROOT/$backend" ]] || { echo "Skipping unavailable backend $backend"; continue; }
  for cc in ${CCS//,/ }; do
    command -v "$cc" >/dev/null 2>&1 || { echo "Skipping compiler $cc: not found"; continue; }
    for opt in ${OPTS//,/ }; do for lto in ${LTO//,/ }; do
    [[ "$backend" == shake-a64 && "${cc##*/}" != clang* ]] && { echo "Skipping $backend with $cc: its legacy assembly syntax requires Clang"; continue; }
    [[ "$lto" == on ]] && lf=-flto || lf=-fno-lto
    for param in $PARAMS; do
      [[ "$backend" == sha2-avx2 && "$param" != sha2-* ]] && continue
      [[ "$backend" == shake-avx2 || "$backend" == shake-a64 ]] && [[ "$param" != shake-* ]] && continue
      [[ "$backend" == haraka-aesni && "$param" != haraka-* ]] && continue
      for thash in $THASHES; do for harness in ${HARNESSES//,/ }; do
        [[ "$harness" == ct_sign ]] && mode=SLH_CT_SIGN || mode=SLH_CT_KEYGEN
        tag="${backend}_${param}_${thash}_${cc##*/}_${opt#-}_lto-${lto}_${harness}"; exe="$CT/build/$tag"
        cflags="-std=c99 -Wall -Wextra -g $opt $lf -fno-omit-frame-pointer $bflags"
        cmd=(make -s -C "$ROOT/$backend" -f Makefile -f "$CT/ct.mk" ct_build "CC=$cc" "CFLAGS=$cflags" "PARAMS=sphincs-$param" "THASH=$thash" "TIMECOP_INCLUDE_DIR=$TIMECOP_INCLUDE_DIR" "CT_EXTRA_CPPFLAGS=$EXTRA_CT" "CT_MODE=$mode" "CT_OUT=$exe")
        echo "[$tag]"; if (( DRY_RUN )); then printf ' %q' "${cmd[@]}"; printf '\n'; continue; fi
        "${cmd[@]}" || { failures=$((failures+1)); continue; }; (( BUILD_ONLY )) && continue
        stack=(); [[ "$harness" == ct_sign ]] && stack=(--main-stacksize=33554432 --max-stackframe=16777216)
        "$VALGRIND" "${VG[@]}" "${stack[@]}" "$exe" >"$CT/valgrind_logs/$tag.log" 2>&1 || failures=$((failures+1))
      done; done
    done
    done; done
  done
done
echo "Done: failures=$failures logs=$CT/valgrind_logs"; (( failures == 0 ))
