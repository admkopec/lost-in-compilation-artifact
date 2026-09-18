#!/usr/bin/env python3
"""Run an interleaved PERK signing benchmark matrix and summarize it."""

from __future__ import annotations

import argparse
import csv
import hashlib
import json
import math
import os
import platform
import statistics
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path
from typing import Any


HERE = Path(__file__).resolve().parent
BACKENDS = {"aes_aes", "aes_keccak", "keccak_keccak"}
PARAMETERS = {
    f"perk-{level}-{speed}"
    for level in (1, 3, 5)
    for speed in ("fast", "short")
}
DEFAULT_VARIANTS = (
    "ref-clang-original",
    "ref-clang-fixed",
    "ref-compcert-O",
    "ref-compcert-Obranchless",
)
ALL_VARIANTS = (*DEFAULT_VARIANTS, "ref-compcert-ct")


def positive_int(text: str) -> int:
    value = int(text)
    if value <= 0:
        raise argparse.ArgumentTypeError("value must be positive")
    return value


def normalize_backend(value: str) -> str:
    normalized = value.lower()
    if normalized not in BACKENDS:
        raise ValueError("backend must be aes_aes, aes_keccak, or keccak_keccak")
    return normalized


def normalize_parameter(value: str) -> str:
    normalized = value.lower()
    if normalized not in PARAMETERS:
        raise ValueError("parameter must be perk-{1,3,5}-{fast,short}")
    return normalized


def resolve_variants(names: list[str]) -> list[str]:
    groups = {
        "all": list(DEFAULT_VARIANTS),
        "clang": list(DEFAULT_VARIANTS[:2]),
        "compcert": list(DEFAULT_VARIANTS[2:]),
        "compcert-ct": ["ref-compcert-ct"],
    }
    selected: list[str] = []
    for name in names:
        for candidate in groups.get(name, [name]):
            if candidate not in ALL_VARIANTS:
                raise ValueError(f"unknown variant: {candidate}")
            if candidate not in selected:
                selected.append(candidate)
    return selected


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def median_absolute_deviation(values: list[float]) -> float:
    center = statistics.median(values)
    return statistics.median(abs(value - center) for value in values)


def run_sample(binary: Path, warmups: int, iterations: int, sample: int,
               timeout: float) -> dict[str, Any]:
    completed = subprocess.run(
        [str(binary), str(warmups), str(iterations), str(sample)],
        check=True, text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
        timeout=timeout,
    )
    lines = [line for line in completed.stdout.splitlines() if line.strip()]
    if not lines:
        raise RuntimeError(f"{binary} produced no result")
    try:
        result = json.loads(lines[-1])
    except json.JSONDecodeError as error:
        raise RuntimeError(f"invalid JSON from {binary}: {lines[-1]!r}") from error
    required = {
        "sample", "iterations", "elapsed_ns", "ns_per_sign", "signature_hash",
    }
    missing = sorted(required - result.keys())
    if missing:
        raise RuntimeError(f"missing fields from {binary}: {', '.join(missing)}")
    return result


def execution_environment(cpu: int | None) -> dict[str, Any]:
    cpu_model = None
    microcode = None
    cpuinfo = Path("/proc/cpuinfo")
    if cpuinfo.is_file():
        for line in cpuinfo.read_text(encoding="utf-8", errors="replace").splitlines():
            key, separator, value = line.partition(":")
            if not separator:
                continue
            if key.strip() == "model name" and cpu_model is None:
                cpu_model = value.strip()
            if key.strip() == "microcode" and microcode is None:
                microcode = value.strip()
    try:
        affinity = sorted(os.sched_getaffinity(0))
    except AttributeError:
        affinity = None
    governor = None
    if cpu is not None:
        path = Path(f"/sys/devices/system/cpu/cpu{cpu}/cpufreq/scaling_governor")
        if path.is_file():
            governor = path.read_text(encoding="utf-8").strip()
    return {
        "recorded_at_utc": datetime.now(timezone.utc).isoformat(),
        "system": platform.system(),
        "kernel": platform.release(),
        "machine": platform.machine(),
        "cpu_model": cpu_model or platform.processor() or None,
        "microcode": microcode,
        "requested_cpu": cpu,
        "process_affinity": affinity,
        "scaling_governor": governor,
    }


def summarize_variant(values: list[float]) -> dict[str, Any]:
    return {
        "samples": len(values),
        "median_ns_per_sign": statistics.median(values),
        "mad_ns_per_sign": median_absolute_deviation(values),
        "min_ns_per_sign": min(values),
        "max_ns_per_sign": max(values),
    }


def paired_ratio(rows: dict[str, dict[int, float]], numerator: str,
                 denominator: str) -> dict[str, Any] | None:
    if numerator not in rows or denominator not in rows:
        return None
    samples = sorted(set(rows[numerator]) & set(rows[denominator]))
    ratios = [
        rows[numerator][sample] / rows[denominator][sample]
        for sample in samples
    ]
    ratio = statistics.median(ratios)
    return {
        "numerator": numerator,
        "denominator": denominator,
        "samples": len(ratios),
        "median_paired_ratio": ratio,
        "median_paired_overhead_percent": (ratio - 1.0) * 100.0,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--backend", default="aes_keccak")
    parser.add_argument("--parameter", default="perk-3-short")
    parser.add_argument("--variants", nargs="+", default=["all"])
    parser.add_argument("--build-root", type=Path, default=HERE / "build")
    parser.add_argument("--output-dir", type=Path, default=HERE / "results")
    parser.add_argument("--rounds", type=positive_int, default=15)
    parser.add_argument("--warmups", type=int, default=1)
    parser.add_argument("--iterations", type=positive_int, default=1)
    parser.add_argument("--sample-base", type=int, default=1)
    parser.add_argument("--timeout", type=float, default=1800.0)
    parser.add_argument("--cpu", type=int,
                        help="pin this process and its children to one Linux CPU")
    parser.add_argument("--allow-signature-mismatch", action="store_true")
    args = parser.parse_args()
    if args.warmups < 0:
        parser.error("--warmups must not be negative")
    if args.timeout <= 0:
        parser.error("--timeout must be positive")
    try:
        backend = normalize_backend(args.backend)
        parameter = normalize_parameter(args.parameter)
        selected = resolve_variants(args.variants)
    except ValueError as error:
        parser.error(str(error))

    if args.cpu is not None:
        if args.cpu < 0:
            parser.error("--cpu must not be negative")
        try:
            os.sched_setaffinity(0, {args.cpu})
        except AttributeError:
            parser.error("--cpu is only supported where sched_setaffinity exists")
        except OSError as error:
            parser.error(f"could not pin to CPU {args.cpu}: {error}")

    build_root = args.build_root.expanduser().resolve()
    output_dir = args.output_dir.expanduser().resolve() / backend / parameter
    output_dir.mkdir(parents=True, exist_ok=True)
    binaries: dict[str, Path] = {}
    build_metadata: dict[str, Any] = {}
    for name in selected:
        root = build_root / backend / parameter / name
        binary = root / "perk-sign-workload"
        metadata_path = root / "metadata.json"
        if not binary.is_file():
            parser.error(f"missing binary for {name}: {binary}")
        if not metadata_path.is_file():
            parser.error(f"missing build metadata for {name}: {metadata_path}")
        binaries[name] = binary
        build_metadata[name] = json.loads(metadata_path.read_text(encoding="utf-8"))

    raw_rows: list[dict[str, Any]] = []
    values: dict[str, list[float]] = {name: [] for name in selected}
    paired_values: dict[str, dict[int, float]] = {name: {} for name in selected}

    for round_index in range(args.rounds):
        sample = args.sample_base + round_index
        shift = round_index % len(selected)
        order = selected[shift:] + selected[:shift]
        if (round_index // len(selected)) % 2:
            order.reverse()
        signatures: dict[str, str] = {}
        for position, name in enumerate(order, start=1):
            print(
                f"round {round_index + 1}/{args.rounds}, "
                f"{position}/{len(order)}: {name}", flush=True,
            )
            result = run_sample(
                binaries[name], args.warmups, args.iterations, sample, args.timeout
            )
            if int(result["sample"]) != sample:
                raise RuntimeError(f"{name} returned the wrong sample id")
            value = float(result["ns_per_sign"])
            if not math.isfinite(value) or value <= 0:
                raise RuntimeError(f"{name} returned invalid timing: {value}")
            signature = str(result["signature_hash"])
            signatures[name] = signature
            values[name].append(value)
            paired_values[name][sample] = value
            raw_rows.append({
                "round": round_index + 1,
                "sample": sample,
                "variant": name,
                "order": position,
                "elapsed_ns": int(result["elapsed_ns"]),
                "iterations": int(result["iterations"]),
                "ns_per_sign": value,
                "signature_hash": signature,
            })
        if len(set(signatures.values())) != 1 and not args.allow_signature_mismatch:
            details = ", ".join(
                f"{name}={value}" for name, value in signatures.items()
            )
            raise RuntimeError(f"signature mismatch for sample {sample}: {details}")

    raw_path = output_dir / "raw.csv"
    with raw_path.open("w", newline="", encoding="utf-8") as output:
        writer = csv.DictWriter(output, fieldnames=raw_rows[0].keys())
        writer.writeheader()
        writer.writerows(raw_rows)

    ratio_specs = {
        "fixed_over_original":
            ("ref-clang-fixed", "ref-clang-original"),
        "compcert_O_over_clang_original":
            ("ref-compcert-O", "ref-clang-original"),
        "compcert_Obranchless_over_clang_original":
            ("ref-compcert-Obranchless", "ref-clang-original"),
        "compcert_Obranchless_over_compcert_O":
            ("ref-compcert-Obranchless", "ref-compcert-O"),
        "fixed_over_compcert_O":
            ("ref-clang-fixed", "ref-compcert-O"),
        "fixed_over_compcert_Obranchless":
            ("ref-clang-fixed", "ref-compcert-Obranchless"),
        "compcert_ct_over_compcert_O":
            ("ref-compcert-ct", "ref-compcert-O"),
        "compcert_ct_over_clang_fixed":
            ("ref-compcert-ct", "ref-clang-fixed"),
    }
    ratios = {
        label: result
        for label, (numerator, denominator) in ratio_specs.items()
        if (result := paired_ratio(paired_values, numerator, denominator)) is not None
    }
    samples = {row["sample"] for row in raw_rows}
    summary = {
        "schema": 1,
        "backend": backend,
        "parameter": parameter,
        "rounds": args.rounds,
        "warmups_per_process": args.warmups,
        "signatures_per_timed_batch": args.iterations,
        "variants": {name: summarize_variant(values[name]) for name in selected},
        "paired_ratios": ratios,
        "execution_environment": execution_environment(args.cpu),
        "signature_hashes_matched": all(
            len({
                row["signature_hash"] for row in raw_rows
                if row["sample"] == sample
            }) == 1
            for sample in samples
        ),
        "artifacts": {
            "raw_csv": str(raw_path),
            "binaries": {
                name: {
                    "path": str(path),
                    "sha256": sha256(path),
                    "size": path.stat().st_size,
                }
                for name, path in binaries.items()
            },
        },
    }
    summary_path = output_dir / "summary.json"
    manifest_path = output_dir / "build-manifest.json"
    summary_path.write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
    manifest_path.write_text(
        json.dumps(build_metadata, indent=2) + "\n", encoding="utf-8"
    )
    print(json.dumps(summary, indent=2))
    print(f"wrote {raw_path}")
    print(f"wrote {summary_path}")
    print(f"wrote {manifest_path}")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, RuntimeError, subprocess.CalledProcessError,
            subprocess.TimeoutExpired) as error:
        print(f"error: {error}", file=sys.stderr)
        raise SystemExit(1)
