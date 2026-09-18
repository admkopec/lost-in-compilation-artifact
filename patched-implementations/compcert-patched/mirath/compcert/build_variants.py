#!/usr/bin/env python3
"""Build controlled MIRATH reference signing variants."""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import platform
import shlex
import shutil
import subprocess
import sys
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Sequence


HERE = Path(__file__).resolve().parent
MIRATH_ROOT = HERE.parent
REFERENCE_ROOT = MIRATH_ROOT / "Reference_Implementation" / "mirath_tcith"
DEFAULT_BUILD_ROOT = HERE / "build"

BASE_CORE_SOURCES = (
    "sign.c",
    "mirath_matrix_ff.c",
    "mirath_ggm_tree.c",
    "mirath_keygen.c",
    "tcith/mirath_tcith.c",
    "tcith/mirath_sign.c",
    "tcith/mirath_verify.c",
    "tcith/mirath_parsing.c",
    "common/xkcp/KeccakHash.c",
    "common/xkcp/KeccakP-1600-opt64.c",
)

TIMECOP_OVERRIDE_SOURCES = {
    "mirath_keygen.c",
    "tcith/mirath_sign.c",
}


@dataclass(frozen=True)
class Variant:
    name: str
    compiler: str
    barrier: bool


VARIANTS = {
    item.name: item
    for item in (
        Variant("ref-clang-original", "clang", False),
        Variant("ref-clang-fixed", "clang", True),
        Variant("ref-compcert", "compcert", False),
        Variant("ref-compcert-Obranchless", "compcert", False),
        Variant("ref-compcert-O0", "compcert", False),
    )
}


def command_text(command: Sequence[str]) -> str:
    return shlex.join(str(part) for part in command)


def run(command: Sequence[str], *, cwd: Path | None = None,
        log: list[str] | None = None, capture: bool = False) -> str:
    rendered = command_text(command)
    print(f"+ {rendered}", flush=True)
    if log is not None:
        log.append(rendered)
    completed = subprocess.run(
        [str(part) for part in command], cwd=cwd, check=True, text=True,
        stdout=subprocess.PIPE if capture else None,
        stderr=subprocess.STDOUT if capture else None,
    )
    return completed.stdout.strip() if capture else ""


def resolve_tool(command: str) -> str | None:
    candidate = Path(command).expanduser()
    if candidate.parent != Path(".") and candidate.is_file():
        return str(candidate.resolve())
    return shutil.which(command)


def tool_version(command: str) -> str:
    path = resolve_tool(command)
    if path is None:
        return "missing"
    for flag in ("--version", "-version"):
        try:
            output = subprocess.run(
                [path, flag], check=True, text=True, stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
            ).stdout.strip()
        except subprocess.CalledProcessError:
            continue
        if output:
            return output.splitlines()[0]
    return path


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def git_revision() -> str | None:
    try:
        return subprocess.run(
            ["git", "rev-parse", "HEAD"], cwd=MIRATH_ROOT, check=True,
            text=True, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
        ).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return None


def remove_generated(path: Path, build_root: Path) -> None:
    resolved = path.resolve()
    root = build_root.resolve()
    if resolved == root or root not in resolved.parents:
        raise RuntimeError(f"refusing to remove non-generated path: {resolved}")
    if path.exists():
        shutil.rmtree(path)


def normalize_parameter(value: str) -> str:
    aliases = {
        "1b_fast": "mirath_tcith_1b_fast",
        "3b_fast": "mirath_tcith_3b_fast",
    }
    normalized = aliases.get(value, value)
    allowed = {"mirath_tcith_1b_fast", "mirath_tcith_3b_fast"}
    if normalized not in allowed:
        raise ValueError(
            "parameter must be 1b_fast, 3b_fast, mirath_tcith_1b_fast, "
            "or mirath_tcith_3b_fast"
        )
    return normalized


def normalize_commit(value: str) -> str:
    normalized = value.lower()
    if normalized not in {"default", "sha3"}:
        raise ValueError("commit must be default or sha3")
    return normalized


def expand_variants(names: list[str]) -> list[str]:
    groups = {
        "all": [
            "ref-clang-original", "ref-clang-fixed", "ref-compcert",
            "ref-compcert-Obranchless",
        ],
        "clang": ["ref-clang-original", "ref-clang-fixed"],
        "compcert": ["ref-compcert", "ref-compcert-Obranchless"],
        "compcert-o0": ["ref-compcert-O0"],
        "fallback": [
            "ref-clang-original", "ref-clang-fixed", "ref-compcert-O0"
        ],
    }
    selected: list[str] = []
    for name in names:
        for candidate in groups.get(name, [name]):
            if candidate not in VARIANTS:
                raise ValueError(f"unknown variant: {candidate}")
            if candidate not in selected:
                selected.append(candidate)
    return selected


def include_flags(stage: Path) -> list[str]:
    return [
        "-I", str(stage),
        "-I", str(stage / "common"),
        "-I", str(stage / "common" / "xkcp"),
        "-I", str(stage / "reference"),
        "-I", str(stage / "reference" / "arith"),
        "-I", str(stage / "tcith"),
    ]


def core_sources(stage: Path) -> tuple[str, ...]:
    hash_sources = sorted((stage / "common").glob("hash_sha3_*.c"))
    if len(hash_sources) != 1:
        raise RuntimeError(
            f"expected one parameter-specific hash_sha3 source in {stage / 'common'}, "
            f"found {len(hash_sources)}"
        )
    hash_relative = hash_sources[0].relative_to(stage).as_posix()
    return (*BASE_CORE_SOURCES[:8], hash_relative, *BASE_CORE_SOURCES[8:])


def pkg_config_flags(kind: str) -> list[str]:
    if shutil.which("pkg-config") is None:
        return []
    try:
        output = subprocess.run(
            ["pkg-config", kind, "openssl"], check=True, text=True,
            stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
        ).stdout.strip()
    except subprocess.CalledProcessError:
        return []
    return shlex.split(output)


def openssl_flags(cflags_text: str | None,
                  libs_text: str | None) -> tuple[list[str], list[str]]:
    cflags = shlex.split(cflags_text) if cflags_text else pkg_config_flags("--cflags")
    libs = shlex.split(libs_text) if libs_text else pkg_config_flags("--libs")
    if not libs:
        libs = ["-lcrypto"]
    return cflags, libs


def compcert_runtime_dir(ccomp: str,
                         configured: Path | None) -> Path | None:
    if configured is not None:
        candidate = configured.expanduser().resolve()
        if candidate.is_file() and candidate.name == "libcompcert.a":
            candidate = candidate.parent
        archive = candidate / "libcompcert.a"
        if not archive.is_file():
            raise RuntimeError(
                f"CompCert runtime archive not found: {archive}"
            )
        return candidate

    resolved = resolve_tool(ccomp)
    if resolved is None:
        return None
    executable = Path(resolved).resolve()
    for candidate in (
        executable.parent / "runtime",
        executable.parent.parent / "lib" / "compcert",
    ):
        if (candidate / "libcompcert.a").is_file():
            return candidate
    return None


def apply_fixed_patch(stage: Path, log: list[str]) -> Path:
    patch_path = HERE / "patches" / "fixed-barrier.patch"
    run(["patch", "--batch", "--forward", "-p1", "-i", str(patch_path)],
        cwd=stage, log=log)
    return patch_path


def apply_memory_patch(stage: Path, log: list[str]) -> Path:
    patch_path = HERE / "patches" / "compcert-memory.patch"
    run(["patch", "--batch", "--forward", "-p1", "-i", str(patch_path)],
        cwd=stage, log=log)
    return patch_path


def apply_compcert_ct_preserv_patch(stage: Path, log: list[str]) -> Path:
    patch_path = HERE / "patches" / "compcert-ct-preserv.patch"
    run(["patch", "--batch", "--forward", "-p1", "-i", str(patch_path)],
        cwd=stage, log=log)
    return patch_path


def apply_timecop_patch(stage: Path, log: list[str]) -> Path:
    patch_path = HERE / "patches" / "timecop-declassify.patch"
    run(["patch", "--batch", "--forward", "-p1", "-i", str(patch_path)],
        cwd=stage, log=log)
    return patch_path


def compile_shared(clang: str, source_tree: Path, common_root: Path,
                   openssl_cflags: list[str],
                   log: list[str]) -> tuple[Path, Path, Path, Path]:
    common_root.mkdir(parents=True, exist_ok=True)
    workload = common_root / "sign_workload.o"
    valgrind_workload = common_root / "valgrind_sign_workload.o"
    timecop_declassify = common_root / "timecop_declassify.o"
    rng = common_root / "rng.o"
    run([
        clang, "-O2", "-std=c11", "-fno-lto", "-c",
        str(HERE / "sign_workload.c"), "-o", str(workload),
        "-I", str(source_tree),
    ], log=log)
    run([
        clang, "-O2", "-std=c11", "-fno-lto", "-c",
        str(HERE / "valgrind_sign_workload.c"),
        "-o", str(valgrind_workload),
        "-I", str(source_tree),
    ], log=log)
    run([
        clang, "-O2", "-std=c11", "-fno-lto", "-c",
        str(HERE / "timecop_declassify.c"),
        "-o", str(timecop_declassify),
    ], log=log)
    run([
        clang, "-O3", "-DNDEBUG", "-std=c11", "-fno-lto", "-c",
        str(source_tree / "rng.c"), "-o", str(rng),
        "-I", str(source_tree), *openssl_cflags,
    ], log=log)
    return workload, valgrind_workload, timecop_declassify, rng


def core_configuration(variant: Variant, clang: str,
                       ccomp: str) -> tuple[str, list[str]]:
    if variant.compiler == "clang":
        compiler = clang
        flags = [
            "-O3", "-std=c11", "-fno-lto", "-ftree-vectorize",
            "-funroll-loops", "-fomit-frame-pointer", "-fno-stack-protector",
        ]
    else:
        resolved = resolve_tool(ccomp)
        if resolved is None:
            raise RuntimeError(
                f"CompCert executable not found: {ccomp!r}; set --ccomp or CCOMP"
            )
        compiler = resolved
        if variant.name == "ref-compcert-O0":
            flags = ["-O0"]
        elif variant.name == "ref-compcert-Obranchless":
            flags = ["-Obranchless"]
        else:
            flags = ["-O"]
    return compiler, flags


def core_definitions(variant: Variant, commit: str,
                     *, timecop: bool = False) -> list[str]:
    definitions = ["-DNDEBUG"]
    if commit == "sha3":
        definitions.append("-D_SHA3_")
    if variant.barrier:
        definitions.append("-DMIRATH_FIXED_BARRIER")
    if timecop:
        definitions.append("-DMIRATH_TIMECOP_CT_CHECK")
    return definitions


def compile_core(variant: Variant, stage: Path, object_root: Path,
                 clang: str, ccomp: str, commit: str,
                 log: list[str]) -> tuple[list[Path], list[str]]:
    object_root.mkdir(parents=True, exist_ok=True)
    compiler, flags = core_configuration(variant, clang, ccomp)
    definitions = core_definitions(variant, commit)

    objects: list[Path] = []
    includes = include_flags(stage)
    for index, relative in enumerate(core_sources(stage)):
        source = stage / relative
        if not source.is_file():
            raise RuntimeError(f"missing MIRATH source: {source}")
        object_path = object_root / f"{index:02d}-{source.stem}.o"
        run([compiler, *flags, *definitions, *includes,
             "-c", str(source), "-o", str(object_path)], log=log)
        objects.append(object_path)
    return objects, [*flags, *definitions]


def compile_timecop_overrides(
        variant: Variant, stage: Path, performance_objects: list[Path],
        object_root: Path, clang: str, ccomp: str, commit: str,
        log: list[str]) -> tuple[list[Path], list[str]]:
    """Recompile only sources containing internal declassification points."""
    object_root.mkdir(parents=True, exist_ok=True)
    compiler, flags = core_configuration(variant, clang, ccomp)
    definitions = core_definitions(variant, commit, timecop=True)
    includes = include_flags(stage)
    sources = core_sources(stage)
    if len(sources) != len(performance_objects):
        raise RuntimeError("core source/object count mismatch")

    valgrind_objects: list[Path] = []
    for index, (relative, performance_object) in enumerate(
            zip(sources, performance_objects)):
        if relative not in TIMECOP_OVERRIDE_SOURCES:
            valgrind_objects.append(performance_object)
            continue
        source = stage / relative
        object_path = object_root / f"{index:02d}-{source.stem}.o"
        run([compiler, *flags, *definitions, *includes,
             "-c", str(source), "-o", str(object_path)], log=log)
        valgrind_objects.append(object_path)
    return valgrind_objects, [*flags, *definitions]


def build_one(variant: Variant, parameter: str, commit: str,
              build_root: Path, clang: str, ccomp: str,
              workload: Path, valgrind_workload: Path,
              timecop_declassify: Path, rng: Path,
              openssl_libs: list[str],
              common_commands: list[str],
              configured_runtime_dir: Path | None) -> Path:
    source_tree = REFERENCE_ROOT / parameter
    variant_root = build_root / parameter / commit / variant.name
    remove_generated(variant_root, build_root)
    stage = variant_root / "stage"
    object_root = variant_root / "objects"
    valgrind_object_root = variant_root / "valgrind-objects"
    output = variant_root / "mirath-sign-workload"
    valgrind_output = variant_root / "mirath-sign-valgrind"
    variant_root.mkdir(parents=True)
    shutil.copytree(source_tree, stage)
    command_log: list[str] = []

    memory_patch = apply_memory_patch(stage, command_log)
    ct_preserv_patch = apply_compcert_ct_preserv_patch(stage, command_log)
    timecop_patch = apply_timecop_patch(stage, command_log)
    fixed_patch: Path | None = None
    if variant.barrier:
        fixed_patch = apply_fixed_patch(stage, command_log)

    objects, core_flags = compile_core(
        variant, stage, object_root, clang, ccomp, commit, command_log
    )
    valgrind_objects, valgrind_core_flags = compile_timecop_overrides(
        variant, stage, objects, valgrind_object_root, clang, ccomp, commit,
        command_log
    )
    runtime_dir: Path | None = None
    if variant.compiler == "compcert":
        runtime_dir = compcert_runtime_dir(ccomp, configured_runtime_dir)
        if runtime_dir is None:
            raise RuntimeError(
                "CompCert runtime libcompcert.a was not found; pass "
                "--compcert-runtime-dir"
            )
    link_inputs = [
        *[str(path) for path in objects], str(workload), str(rng),
    ]
    if runtime_dir is not None:
        link_inputs.append(str(runtime_dir / "libcompcert.a"))
    run([clang, "-fno-lto", "-o", str(output),
         *link_inputs, *openssl_libs], log=command_log)
    valgrind_link_inputs = [
        *[str(path) for path in valgrind_objects], str(valgrind_workload),
        str(timecop_declassify), str(rng),
    ]
    if runtime_dir is not None:
        valgrind_link_inputs.append(str(runtime_dir / "libcompcert.a"))
    run([clang, "-fno-lto", "-o", str(valgrind_output),
         *valgrind_link_inputs, *openssl_libs], log=command_log)

    metadata = {
        "schema": 1,
        "built_at_utc": datetime.now(timezone.utc).isoformat(),
        "parameter": parameter,
        "commit": commit,
        "variant": variant.name,
        "source_tree": str(source_tree.resolve()),
        "source_revision": git_revision(),
        "core_compiler": variant.compiler,
        "compiler_barrier": variant.barrier,
        "core_flags": core_flags,
        "valgrind_core_flags": valgrind_core_flags,
        "clang_version": tool_version(clang),
        "compcert_version": tool_version(ccomp),
        "compcert_runtime": (
            {
                "directory": str(runtime_dir),
                "archive_sha256": sha256(runtime_dir / "libcompcert.a"),
            }
            if runtime_dir is not None else None
        ),
        "build_machine": {
            "system": platform.system(),
            "release": platform.release(),
            "machine": platform.machine(),
        },
        "patches": {
            "compcert_memory_sha256": sha256(memory_patch),
            "compcert_ct_preserv_sha256": sha256(ct_preserv_patch),
            "timecop_declassify_sha256": sha256(timecop_patch),
            "fixed_barrier_sha256": sha256(fixed_patch) if fixed_patch else None,
        },
        "shared_objects": {
            "workload": {"path": str(workload), "sha256": sha256(workload)},
            "valgrind_workload": {
                "path": str(valgrind_workload),
                "sha256": sha256(valgrind_workload),
            },
            "timecop_declassify": {
                "path": str(timecop_declassify),
                "sha256": sha256(timecop_declassify),
            },
            "rng": {"path": str(rng), "sha256": sha256(rng)},
        },
        "binary": {
            "path": str(output.resolve()),
            "sha256": sha256(output),
            "size": output.stat().st_size,
        },
        "valgrind_binary": {
            "path": str(valgrind_output.resolve()),
            "sha256": sha256(valgrind_output),
            "size": valgrind_output.stat().st_size,
        },
        "common_commands": common_commands,
        "variant_commands": command_log,
    }
    (variant_root / "metadata.json").write_text(
        json.dumps(metadata, indent=2) + "\n", encoding="utf-8"
    )
    print(f"built {parameter}/{commit}/{variant.name}: {output}")
    return output


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--parameter", default="1b_fast")
    parser.add_argument("--commit", default="default")
    parser.add_argument("--variants", nargs="+", default=["all"],
                        help="all, clang, compcert, compcert-o0, fallback, "
                             "or explicit names")
    parser.add_argument("--build-root", type=Path, default=DEFAULT_BUILD_ROOT)
    parser.add_argument("--clang", default=os.environ.get("CLANG", "clang"))
    parser.add_argument("--ccomp", default=os.environ.get("CCOMP", "ccomp"))
    parser.add_argument(
        "--compcert-runtime-dir", type=Path,
        default=(Path(os.environ["CCOMP_RUNTIME_DIR"])
                 if "CCOMP_RUNTIME_DIR" in os.environ else None),
        help="directory containing libcompcert.a; source builds are auto-detected",
    )
    parser.add_argument("--openssl-cflags", default=os.environ.get("OPENSSL_CFLAGS"))
    parser.add_argument("--openssl-libs", default=os.environ.get("OPENSSL_LIBS"))
    args = parser.parse_args()

    try:
        parameter = normalize_parameter(args.parameter)
        commit = normalize_commit(args.commit)
        selected = expand_variants(args.variants)
    except ValueError as error:
        parser.error(str(error))
    clang = resolve_tool(args.clang)
    if clang is None:
        parser.error(f"Clang executable not found: {args.clang!r}")
    if shutil.which("patch") is None:
        parser.error("patch is required")
    if (any(VARIANTS[name].compiler == "compcert" for name in selected)
            and resolve_tool(args.ccomp) is None):
        parser.error(
            f"CompCert executable not found: {args.ccomp!r}; set --ccomp or CCOMP"
        )

    source_tree = REFERENCE_ROOT / parameter
    if not source_tree.is_dir():
        parser.error(f"missing source tree: {source_tree}")
    build_root = args.build_root.expanduser().resolve()
    build_root.mkdir(parents=True, exist_ok=True)
    ssl_cflags, ssl_libs = openssl_flags(args.openssl_cflags, args.openssl_libs)

    common_commands: list[str] = []
    common_root = build_root / "_common" / parameter / commit
    workload, valgrind_workload, timecop_declassify, rng = compile_shared(
        clang, source_tree, common_root, ssl_cflags, common_commands
    )
    (common_root / "commands.txt").write_text(
        "\n".join(common_commands) + "\n", encoding="utf-8"
    )

    for name in selected:
        build_one(VARIANTS[name], parameter, commit, build_root, clang,
                  args.ccomp, workload, valgrind_workload,
                  timecop_declassify, rng, ssl_libs, common_commands,
                  args.compcert_runtime_dir)
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, RuntimeError, subprocess.CalledProcessError) as error:
        print(f"error: {error}", file=sys.stderr)
        raise SystemExit(1)
