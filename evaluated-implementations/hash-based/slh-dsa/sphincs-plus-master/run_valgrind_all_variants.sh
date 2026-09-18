#!/usr/bin/env bash
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CT="$ROOT/ct-tests"
TIMECOP_INCLUDE_DIR="${TIMECOP_INCLUDE_DIR:-$ROOT/../../pqdss-toolchain/ct-tools/timecop/src}"
CXXS="${CXXS:-${CXX_MATRIX:-g++ clang++}}"
OPTS="${OPTS:-${OPT_MATRIX:--O0 -Os -O1 -O2 -O3}}"
LTO="${LTO:-${LTO_MATRIX:-off}}"
HARNESSES="${HARNESSES:-ct_keygen ct_sign}"
PROFILE="${PROFILE:-full}"
VALGRIND="${VALGRIND:-valgrind}"
BUILD_ONLY=0
DRY_RUN=0
failures=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --profile) PROFILE="$2"; shift 2 ;;
    --compilers) CXXS="$2"; shift 2 ;;
    --opts) OPTS="$2"; shift 2 ;;
    --lto) LTO="$2"; shift 2 ;;
    --harnesses) HARNESSES="$2"; shift 2 ;;
    --build-only) BUILD_ONLY=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help)
      echo "Usage: $0 [--profile smoke|full] [--compilers 'g++ clang++'] [--opts '-O0 -Os -O1 -O2 -O3'] [--lto 'off on'] [--harnesses 'ct_keygen ct_sign'] [--build-only|--dry-run]"
      exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done

SMOKE_PARAMS="128f_simple"
FULL_PARAMS="128s_simple 128s_robust 128f_simple 128f_robust 192s_simple 192s_robust 192f_simple 192f_robust 256s_simple 256s_robust 256f_simple 256f_robust"
case "$PROFILE" in
  smoke) PARAMS="$SMOKE_PARAMS" ;;
  full) PARAMS="$FULL_PARAMS" ;;
  *) echo "Unknown profile: $PROFILE" >&2; exit 2 ;;
esac

EXTRA_CT=""
(( BUILD_ONLY )) && EXTRA_CT=-DSLH_CT_NO_VALGRIND
if (( ! BUILD_ONLY && ! DRY_RUN )); then
  command -v "$VALGRIND" >/dev/null || { echo "Valgrind not found" >&2; exit 2; }
  [[ -f "$TIMECOP_INCLUDE_DIR/poison.h" ]] || { echo "poison.h not found: $TIMECOP_INCLUDE_DIR" >&2; exit 2; }
fi
mkdir -p "$CT/build" "$CT/valgrind_logs"

VG=(--tool=memcheck --vex-guest-max-insns=55 --track-origins=yes --read-var-info=yes --num-callers=50 --leak-check=full --show-leak-kinds=all --errors-for-leak-kinds=all --error-exitcode=99 -s --variable-latency-errors=yes)

for cxx in ${CXXS//,/ }; do
  command -v "$cxx" >/dev/null 2>&1 || { echo "Skipping compiler $cxx: not found"; continue; }
  for opt in ${OPTS//,/ }; do
    for lto in ${LTO//,/ }; do
      [[ "$lto" == on ]] && lf=-flto || lf=-fno-lto
      for param in $PARAMS; do
        for harness in ${HARNESSES//,/ }; do
          [[ "$harness" == ct_sign ]] && mode=SLH_CT_SIGN || mode=SLH_CT_KEYGEN
          tag="portable_${param}_${cxx##*/}_${opt#-}_lto-${lto}_${harness}"
          exe="$CT/build/$tag"
          header="sphincs+_${param}.hpp"
          namespace="sphincs_plus_${param}"
          cmd=("$cxx" -std=c++20 -Wall -Wextra -pedantic -g "$opt" "$lf" -fno-omit-frame-pointer -DSLH_CT_TESTING)
          [[ -n "$EXTRA_CT" ]] && cmd+=("$EXTRA_CT")
          cmd+=(-D"$mode" -D"SLH_CT_PARAM_HEADER=\"$header\"" -D"SLH_CT_NAMESPACE=$namespace"
                -I"$ROOT/include" -I"$ROOT/sha3/include" -I"$CT" -I"$TIMECOP_INCLUDE_DIR"
                -include "$CT/ct_annotations.h" "$CT/ct_random.cpp" "$CT/ct_harness.cpp" -o "$exe")
          echo "[$tag]"
          if (( DRY_RUN )); then
            printf ' %q' "${cmd[@]}"
            printf '\n'
            continue
          fi
          "${cmd[@]}" || { failures=$((failures + 1)); continue; }
          (( BUILD_ONLY )) && continue
          stack=()
          [[ "$harness" == ct_sign ]] && stack=(--main-stacksize=33554432 --max-stackframe=16777216)
          "$VALGRIND" "${VG[@]}" "${stack[@]}" "$exe" >"$CT/valgrind_logs/$tag.log" 2>&1 || failures=$((failures + 1))
        done
      done
    done
  done
done

echo "Done: failures=$failures logs=$CT/valgrind_logs"
(( failures == 0 ))
