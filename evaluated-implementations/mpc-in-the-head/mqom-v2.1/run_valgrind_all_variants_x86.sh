#!/usr/bin/env bash
set -u -o pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="$ROOT_DIR/valgrind_logs_x86"

mkdir -p "$LOG_DIR"

if ! command -v valgrind >/dev/null 2>&1; then
  echo "Error: valgrind is not installed or not in PATH."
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
  read -r -p "Press Enter to continue (Ctrl-C to stop)... " _
}

run_valgrind() {
  local variant="$1"
  local cfg_name="$2"
  local target="$3"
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

  echo "    -> valgrind $target"

  set +e
  if [[ -n "$extra_args" ]]; then
    # shellcheck disable=SC2086
    valgrind "${common_args[@]}" $extra_args "./$target" >"$log_file" 2>&1
  else
    valgrind "${common_args[@]}" "./$target" >"$log_file" 2>&1
  fi
  local rc=$?
  set -e

  if [[ $rc -ne 0 ]]; then
    pause_on_issue "$variant" "$cfg_name" "$target" "$log_file"
  fi
}

# x86 platform flavors (explicitly excluding AVX512 variants)
platform_configs=(
  "x86_native|"
  "x86_ref_no_avx2|FORCE_PLATFORM_REF=1"
  "x86_avx2|FORCE_PLATFORM_AVX2=1"
  "x86_avx2_gfni|FORCE_PLATFORM_AVX2_GFNI=1"
)

algo_configs=(
  "default|"
  "no_x8_no_xof_x4|USE_ENC_X8=0 USE_XOF_X4=0"
  "memory_efficient|MEMORY_EFFICIENT_BLC=1 MEMORY_EFFICIENT_KEYGEN=1"
)

collect_variants() {
  find "$ROOT_DIR/Optimized_Implementation" "$ROOT_DIR/Reference_Implementation" \
    -mindepth 1 -maxdepth 1 -type d | sort
}

echo "[+] Root: $ROOT_DIR"
echo "[+] Logs: $LOG_DIR"
echo "[+] Platform configs: ${#platform_configs[@]} (no AVX512)"

set -e
while IFS= read -r variant_dir; do
  [[ -f "$variant_dir/Makefile" ]] || continue
  [[ -d "$variant_dir/ct_tests" ]] || continue

  variant_name="$(basename "$variant_dir")"
  impl_name="$(basename "$(dirname "$variant_dir")")"

  echo
  echo "================================================================="
  echo "[+] Variant: $impl_name/$variant_name"
  echo "================================================================="

  for p_cfg in "${platform_configs[@]}"; do
    p_name="${p_cfg%%|*}"
    p_args="${p_cfg#*|}"

    echo
    echo "  [*] Platform: $p_name"

    for a_cfg in "${algo_configs[@]}"; do
      a_name="${a_cfg%%|*}"
      a_args="${a_cfg#*|}"

      cfg_name="${p_name}__${a_name}"
      cfg_args="${p_args} ${a_args}"
      cfg_args="$(echo "$cfg_args" | xargs)"

      echo "    [*] Config: $cfg_name"

      pushd "$variant_dir" >/dev/null

      make clean -s >/dev/null 2>&1 || true

      echo "    -> build: make timecop_sign timecop_keygen -s ${cfg_args}"
      set +e
      if [[ -n "$cfg_args" ]]; then
        # shellcheck disable=SC2086
        make timecop_sign timecop_keygen -s $cfg_args
      else
        make timecop_sign timecop_keygen -s
      fi
      build_rc=$?
      set -e

      if [[ $build_rc -ne 0 ]]; then
        echo "    !! build failed, skipping valgrind for this config"
        make clean -s >/dev/null 2>&1 || true
        popd >/dev/null
        continue
      fi

      keygen_log="$LOG_DIR/${impl_name}_${variant_name}_${cfg_name}_timecop_keygen.log"
      sign_log="$LOG_DIR/${impl_name}_${variant_name}_${cfg_name}_timecop_sign.log"

      run_valgrind "$impl_name/$variant_name" "$cfg_name" "timecop_keygen" "" "$keygen_log"
      run_valgrind "$impl_name/$variant_name" "$cfg_name" "timecop_sign" "--max-stackframe=9544720" "$sign_log"

      make clean -s >/dev/null 2>&1 || true

      popd >/dev/null
    done
  done
done < <(collect_variants)

echo
echo "[+] Done. Logs are in: $LOG_DIR"
