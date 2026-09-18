#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if ! command -v valgrind >/dev/null 2>&1; then
  echo "Error: valgrind is not installed or not in PATH."
  exit 1
fi

usage() {
  cat <<'EOF'
Usage: run_valgrind_timecop_all_arm.sh [--compiler <cc>] [--opt-level <-O...>]
       run_valgrind_timecop_all_arm.sh [<cc>] [<-O...>]

Examples:
  ./run_valgrind_timecop_all_arm.sh --compiler gcc --opt-level -O2
  ./run_valgrind_timecop_all_arm.sh gcc -O3
  CC_BIN=gcc OPT_LEVEL=-O2 ./run_valgrind_timecop_all_arm.sh
EOF
}

CC_BIN="${CC_BIN:-gcc}"
OPT_LEVEL="${OPT_LEVEL:-}"

positionals=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    -c|--compiler)
      [[ $# -ge 2 ]] || { echo "Error: missing value for $1"; usage; exit 1; }
      CC_BIN="$2"
      shift 2
      ;;
    --opt-level)
      [[ $# -ge 2 ]] || { echo "Error: missing value for $1"; usage; exit 1; }
      OPT_LEVEL="$2"
      shift 2
      ;;
    -O*)
      OPT_LEVEL="$1"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      positionals+=("$1")
      shift
      ;;
  esac
done

if [[ ${#positionals[@]} -ge 1 ]]; then
  CC_BIN="${positionals[0]}"
fi
if [[ ${#positionals[@]} -ge 2 ]]; then
  OPT_LEVEL="${positionals[1]}"
fi
if [[ ${#positionals[@]} -gt 2 ]]; then
  echo "Error: too many positional arguments."
  usage
  exit 1
fi

if [[ -n "$OPT_LEVEL" && ! "$OPT_LEVEL" =~ ^-O([0-3s]|g|z|fast)$ ]]; then
  echo "Error: unsupported optimization flag '$OPT_LEVEL'."
  echo "Use one of: -O0 -O1 -O2 -O3 -Os -Oz -Og -Ofast"
  exit 1
fi

if ! command -v "$CC_BIN" >/dev/null 2>&1; then
  echo "Warning: compiler '$CC_BIN' not found, falling back to gcc."
  CC_BIN="gcc"
fi

if [[ -n "$OPT_LEVEL" ]]; then
  LOG_DIR="$ROOT_DIR/valgrind_logs_${CC_BIN}_${OPT_LEVEL#-}"
else
  LOG_DIR="$ROOT_DIR/valgrind_logs"
fi
mkdir -p "$LOG_DIR"

compute_cflags_with_opt_level() {
  local opt_level="$1"
  local cflags_line
  local -a current_flags=()
  local -a updated_flags=()

  cflags_line="$(
    awk '
      /^[[:space:]]*CFLAGS[[:space:]]*:=[[:space:]]*/ {
        sub(/^[[:space:]]*CFLAGS[[:space:]]*:=[[:space:]]*/, "", $0);
        acc = (acc == "" ? $0 : acc " " $0);
        next
      }
      /^[[:space:]]*CFLAGS[[:space:]]*\+=[[:space:]]*/ {
        sub(/^[[:space:]]*CFLAGS[[:space:]]*\+=[[:space:]]*/, "", $0);
        acc = (acc == "" ? $0 : acc " " $0);
        next
      }
      END { print acc }
    ' Makefile
  )"
  if [[ -z "$cflags_line" ]]; then
    printf '%s\n' "$opt_level"
    return 0
  fi

  read -r -a current_flags <<< "$cflags_line"
  for flag in "${current_flags[@]}"; do
    case "$flag" in
      -O0|-O1|-O2|-O3|-Os|-Oz|-Og|-Ofast) ;;
      *) updated_flags+=("$flag") ;;
    esac
  done
  updated_flags+=("$opt_level")

  printf '%s\n' "${updated_flags[*]}"
}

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
#  read -r -p "Press Enter to continue (Ctrl-C to stop)... " _
}

run_valgrind() {
  local variant="$1"
  local cfg_name="$2"
  local target_path="$3"
  local extra_args="$4"
  local log_file="$5"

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

  local -a extra=()
  if [[ -n "$extra_args" ]]; then
    # shellcheck disable=SC2206
    extra=($extra_args)
  fi

  echo "    -> valgrind $target_path"

  set +e
  valgrind "${common_args[@]}" "${extra[@]}" "$target_path" >"$log_file" 2>&1
  local rc=$?
  set -e

  if [[ $rc -ne 0 ]]; then
    pause_on_issue "$variant" "$cfg_name" "$target_path" "$log_file"
  fi
}

resolve_bin() {
  local prefix="$1"
  local found
  found="$(find build/bin -maxdepth 1 -type f -name "${prefix}_*" | head -n 1 || true)"
  if [[ -z "$found" ]]; then
    return 1
  fi
  printf '%s\n' "$found"
}

make_configs=(
  "default|"
)

collect_variants() {
  find "$ROOT_DIR/Reference_Implementation" -mindepth 2 -maxdepth 2 -type d | sort
}

echo "[+] Root: $ROOT_DIR"
echo "[+] Logs: $LOG_DIR"
echo "[+] Compiler: $CC_BIN"
if [[ -n "$OPT_LEVEL" ]]; then
  echo "[+] Optimization: $OPT_LEVEL"
else
  echo "[+] Optimization: (Makefile default)"
fi

while IFS= read -r variant_dir; do
  [[ -f "$variant_dir/Makefile" ]] || continue
  [[ -d "$variant_dir/ct_tests/timecop" ]] || continue

  variant_name="$(basename "$variant_dir")"
  impl_name="$(basename "$(dirname "$variant_dir")")"
  top_name="$(basename "$(dirname "$(dirname "$variant_dir")")")"

  echo
  echo "================================================================="
  echo "[+] Variant: $top_name/$impl_name/$variant_name"
  echo "================================================================="

  for cfg in "${make_configs[@]}"; do
    cfg_name="${cfg%%|*}"
    cfg_args="${cfg#*|}"

    echo
    echo "  [*] Config: $cfg_name"

    pushd "$variant_dir" >/dev/null

    make clean -s >/dev/null 2>&1 || true

    cflags_override=""
    if [[ -n "$OPT_LEVEL" ]]; then
      cflags_override="$(compute_cflags_with_opt_level "$OPT_LEVEL")"
      echo "    -> build: make timecop-sign timecop-keygen -s CC=$CC_BIN CFLAGS=\"$cflags_override\" ${cfg_args}"
    else
      echo "    -> build: make timecop-sign timecop-keygen -s CC=$CC_BIN ${cfg_args}"
    fi

    set +e
    if [[ -n "$OPT_LEVEL" ]]; then
      if [[ -n "$cfg_args" ]]; then
        # shellcheck disable=SC2086
        make timecop-sign timecop-keygen -s CC="$CC_BIN" CFLAGS="$cflags_override" $cfg_args
      else
        make timecop-sign timecop-keygen -s CC="$CC_BIN" CFLAGS="$cflags_override"
      fi
    else
      if [[ -n "$cfg_args" ]]; then
        # shellcheck disable=SC2086
        make timecop-sign timecop-keygen -s CC="$CC_BIN" $cfg_args
      else
        make timecop-sign timecop-keygen -s CC="$CC_BIN"
      fi
    fi
    build_rc=$?
    set -e

    if [[ $build_rc -ne 0 ]]; then
      echo "    !! build failed, skipping valgrind for this config"
      make clean -s >/dev/null 2>&1 || true
      popd >/dev/null
      continue
    fi

    keygen_bin="$(resolve_bin "timecop_keygen" || true)"
    sign_bin="$(resolve_bin "timecop_sign" || true)"
    if [[ -z "$keygen_bin" || -z "$sign_bin" ]]; then
      echo "    !! timecop binaries not found under build/bin, skipping valgrind"
      make clean -s >/dev/null 2>&1 || true
      popd >/dev/null
      continue
    fi

    keygen_log="$LOG_DIR/${top_name}_${impl_name}_${variant_name}_${cfg_name}_timecop_keygen.log"
    sign_log="$LOG_DIR/${top_name}_${impl_name}_${variant_name}_${cfg_name}_timecop_sign.log"

    run_valgrind "$top_name/$impl_name/$variant_name" "$cfg_name" "./$keygen_bin" "" "$keygen_log"
    run_valgrind "$top_name/$impl_name/$variant_name" "$cfg_name" "./$sign_bin" "--max-stackframe=13743760 --main-stacksize=18388608" "$sign_log"
#    run_valgrind "$top_name/$impl_name/$variant_name" "$cfg_name" "./$sign_bin" "--max-stackframe=13743760 --main-stacksize=18388608 --vex-iropt-level=0" "$sign_log"

    make clean -s >/dev/null 2>&1 || true
    popd >/dev/null
  done
done < <(collect_variants)

echo
echo "[+] Done. Logs are in: $LOG_DIR"
