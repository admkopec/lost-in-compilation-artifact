#!/usr/bin/env python3
"""Build controlled PERK reference signing variants."""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import platform
import re
import shlex
import shutil
import subprocess
import sys
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Sequence


HERE = Path(__file__).resolve().parent
PERK_ROOT = HERE.parent
REFERENCE_ROOT = PERK_ROOT / "Reference_Implementation"
DEFAULT_BUILD_ROOT = HERE / "build"

BACKENDS = {"aes_aes", "aes_keccak", "keccak_keccak"}
PARAMETERS = {
    f"perk-{level}-{speed}"
    for level in (1, 3, 5)
    for speed in ("fast", "short")
}

TIMECOP_OVERRIDE_SOURCES = {"keygen.c", "sign.c", "signature.c"}


@dataclass(frozen=True)
class Variant:
    name: str
    compiler: str
    optimization: str
    fixed_source: bool
    compcert_ct_select: bool = False


VARIANTS = {
    item.name: item
    for item in (
        Variant("ref-clang-original", "clang", "-O3", False),
        Variant("ref-clang-fixed", "clang", "-O3", True),
        Variant("ref-compcert-O", "compcert", "-O", False),
        Variant("ref-compcert-Obranchless", "compcert", "-Obranchless", False),
        # CompCert-ct cannot compile the complete PERK translation units: its
        # verified transform accepts only loop-free, call-free functions with
        # no stores.  This variant therefore uses CompCert 3.17 -O for the
        # regular core and CompCert-ct for a small, out-of-line secret select.
        Variant("ref-compcert-ct", "compcert", "-O", False, True),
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
                [path, flag], check=True, text=True,
                stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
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
            ["git", "rev-parse", "HEAD"], cwd=PERK_ROOT, check=True,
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


def normalize_backend(value: str) -> str:
    normalized = value.lower()
    if normalized not in BACKENDS:
        raise ValueError("backend must be aes_aes, aes_keccak, or keccak_keccak")
    return normalized


def normalize_parameter(value: str) -> str:
    normalized = value.lower()
    if normalized not in PARAMETERS:
        raise ValueError(
            "parameter must be perk-{1,3,5}-{fast,short}, for example "
            "perk-3-short"
        )
    return normalized


def expand_variants(names: list[str]) -> list[str]:
    groups = {
        # Keep the optional CompCert-ct compiler out of the historical
        # default so existing `--variants all` commands need only `--ccomp`.
        "all": [
            "ref-clang-original", "ref-clang-fixed", "ref-compcert-O",
            "ref-compcert-Obranchless",
        ],
        "clang": ["ref-clang-original", "ref-clang-fixed"],
        "compcert": ["ref-compcert-O", "ref-compcert-Obranchless"],
        "compcert-ct": ["ref-compcert-ct"],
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
        "-I", str(stage / "src"),
        "-I", str(stage / "lib" / "cryptocode"),
        "-I", str(stage / "lib" / "XKCP"),
        "-I", str(stage / "lib" / "randombytes"),
        "-I", str(stage / "lib" / "djbsort"),
    ]


def core_sources(stage: Path) -> list[Path]:
    excluded = {"main.c", "PQCgenKAT_sign.c", "verbose.c"}
    sources = sorted(
        path for path in (stage / "src").glob("*.c")
        if path.name not in excluded
    )
    if not sources or not any(path.name == "prove_pkp.c" for path in sources):
        raise RuntimeError(f"incomplete PERK source tree: {stage}")
    return sources


def external_sources(source_tree: Path) -> list[Path]:
    sources = sorted((source_tree / "lib").glob("**/*.c"))
    if not sources:
        raise RuntimeError(f"no PERK library sources found in {source_tree / 'lib'}")
    return sources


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
    patch_path = HERE / "patches" / "fixed-multiplication.patch"
    run(["patch", "--batch", "--forward", "-p1", "-i", str(patch_path)],
        cwd=stage, log=log)
    return patch_path


def apply_portability_patch(stage: Path, log: list[str]) -> Path:
    patch_path = HERE / "patches" / "compcert-portability.patch"
    run(["patch", "--batch", "--forward", "-p1", "-i", str(patch_path)],
        cwd=stage, log=log)
    return patch_path


def apply_memory_patch(stage: Path, log: list[str]) -> Path:
    patch_path = HERE / "patches" / "compcert-memory.patch"
    run(["patch", "--batch", "--forward", "-p1", "-i", str(patch_path)],
        cwd=stage, log=log)
    return patch_path


def apply_compcert_ct_preserv_patch(stage: Path, log: list[str]) -> Path | None:
    # Rijndael is present only in the AES-backed source trees.
    if not (stage / "src" / "rijndael_impl.h").is_file():
        return None
    patch_path = HERE / "patches" / "compcert-ct-preserv.patch"
    run(["patch", "--batch", "--forward", "-p1", "-i", str(patch_path)],
        cwd=stage, log=log)
    return patch_path


def apply_compcert_ct_preserv_bycopy_patch(stage: Path,
                                           log: list[str]) -> Path:
    patch_path = HERE / "patches" / "compcert-ct-preserv-bycopy.patch"
    run(["patch", "--batch", "--forward", "-p1", "-i", str(patch_path)],
        cwd=stage, log=log)
    return patch_path


def apply_compcert_ct_patch(stage: Path, log: list[str]) -> Path:
    patch_path = HERE / "patches" / "compcert-ct-select.patch"
    run(["patch", "--batch", "--forward", "-p1", "-i", str(patch_path)],
        cwd=stage, log=log)
    return patch_path


def apply_timecop_patch(stage: Path, log: list[str]) -> Path:
    patch_path = HERE / "patches" / "timecop-declassify.patch"
    run(["patch", "--batch", "--forward", "-p1", "-i", str(patch_path)],
        cwd=stage, log=log)
    return patch_path


def compile_shared(clang: str, ar: str, source_tree: Path, common_root: Path,
                   openssl_cflags: list[str],
                   log: list[str]) -> tuple[Path, Path, Path, Path]:
    object_root = common_root / "objects"
    object_root.mkdir(parents=True, exist_ok=True)
    workload = common_root / "sign_workload.o"
    valgrind_workload = common_root / "valgrind_sign_workload.o"
    timecop_declassify = common_root / "timecop_declassify.o"
    archive = common_root / "libperk-benchmark-deps.a"
    includes = include_flags(source_tree)

    run([
        clang, "-O2", "-std=c11", "-fno-lto", "-c",
        str(HERE / "sign_workload.c"), "-o", str(workload),
        "-I", str(source_tree / "src"),
        "-I", str(source_tree / "lib" / "randombytes"),
    ], log=log)
    run([
        clang, "-O2", "-std=c11", "-fno-lto", "-c",
        str(HERE / "valgrind_sign_workload.c"),
        "-o", str(valgrind_workload),
        "-I", str(source_tree / "src"),
        "-I", str(source_tree / "lib" / "randombytes"),
    ], log=log)
    run([
        clang, "-O2", "-std=c11", "-fno-lto", "-c",
        str(HERE / "timecop_declassify.c"),
        "-o", str(timecop_declassify),
    ], log=log)

    objects: list[Path] = []
    for index, source in enumerate(external_sources(source_tree)):
        relative = source.relative_to(source_tree / "lib")
        object_path = object_root / f"{index:02d}-{source.stem}.o"
        flags = ["-O3", "-std=c99", "-fno-lto"]
        if relative.parts[0] == "djbsort":
            flags.append("-fwrapv")
        run([
            clang, *flags, *includes, *openssl_cflags,
            "-c", str(source), "-o", str(object_path),
        ], log=log)
        objects.append(object_path)
    run([ar, "rcs", str(archive), *[str(path) for path in objects]], log=log)
    return workload, valgrind_workload, timecop_declassify, archive


def core_configuration(variant: Variant, clang: str,
                       ccomp: str) -> tuple[str, list[str]]:
    if variant.compiler == "clang":
        compiler = clang
        flags = [
            variant.optimization, "-std=c99", "-fno-lto", "-funroll-loops",
            "-fomit-frame-pointer", "-fno-stack-protector",
        ]
    else:
        resolved = resolve_tool(ccomp)
        if resolved is None:
            raise RuntimeError(
                f"CompCert executable not found: {ccomp!r}; set --ccomp or CCOMP"
            )
        compiler = resolved
        # Keep the two requested modes exact and separate.  In particular,
        # do not silently combine -O with -Obranchless.
        # PERK passes several small structs by value.  CompCert rejects those
        # declarations unless this front-end feature is enabled; it is
        # independent of the selected optimization mode.
        flags = [variant.optimization, "-fstruct-passing"]
    return compiler, flags


def compile_core(variant: Variant, stage: Path, object_root: Path,
                 clang: str, ccomp: str,
                 log: list[str]) -> tuple[list[Path], list[str], Path]:
    object_root.mkdir(parents=True, exist_ok=True)
    includes = include_flags(stage)
    definitions = ["-DNDEBUG"]
    compiler, flags = core_configuration(variant, clang, ccomp)

    objects: list[Path] = []
    prove_pkp_assembly = object_root.parent / "prove_pkp.s"
    for index, source in enumerate(core_sources(stage)):
        object_path = object_root / f"{index:02d}-{source.stem}.o"
        command = [compiler, *flags, *definitions, *includes]
        run([*command, "-c", str(source), "-o", str(object_path)], log=log)
        objects.append(object_path)
        if source.name == "prove_pkp.c":
            run([*command, "-S", str(source), "-o", str(prove_pkp_assembly)],
                log=log)
    if not prove_pkp_assembly.is_file():
        raise RuntimeError("prove_pkp assembly snapshot was not generated")
    return objects, [*flags, *definitions], prove_pkp_assembly


def compile_compcert_ct_select(ccomp_ct: str, variant_root: Path,
                               log: list[str]) -> tuple[Path, Path, list[str]]:
    """Compile the only function covered by CompCert-ct's verified pass."""
    compiler = resolve_tool(ccomp_ct)
    if compiler is None:
        raise RuntimeError(
            f"CompCert-ct executable not found: {ccomp_ct!r}; set "
            "--ccomp-ct or CCOMP_CT"
        )
    source = HERE / "compcert_ct_select.c"
    object_path = variant_root / "compcert_ct_select.o"
    assembly_path = variant_root / "compcert_ct_select.s"
    flags = ["-O"]
    run([compiler, *flags, "-c", str(source), "-o", str(object_path)], log=log)
    run([compiler, *flags, "-S", str(source), "-o", str(assembly_path)], log=log)
    conditional_jumps = [
        line.strip()
        for line in assembly_path.read_text(encoding="utf-8").splitlines()
        if re.match(r"^\s*j(?!mp\b)[a-z]+\b", line, flags=re.IGNORECASE)
    ]
    if conditional_jumps:
        rendered = "; ".join(conditional_jumps)
        raise RuntimeError(
            "CompCert-ct select helper still contains conditional jumps: "
            f"{rendered}"
        )
    return object_path, assembly_path, flags


def compile_timecop_overrides(
        variant: Variant, stage: Path, performance_objects: list[Path],
        object_root: Path, clang: str, ccomp: str,
        log: list[str]) -> tuple[list[Path], list[str]]:
    object_root.mkdir(parents=True, exist_ok=True)
    compiler, flags = core_configuration(variant, clang, ccomp)
    definitions = ["-DNDEBUG", "-DPERK_TIMECOP_CT_CHECK"]
    includes = include_flags(stage)
    sources = core_sources(stage)
    if len(sources) != len(performance_objects):
        raise RuntimeError("core source/object count mismatch")

    valgrind_objects: list[Path] = []
    for index, (source, performance_object) in enumerate(
            zip(sources, performance_objects)):
        if source.name not in TIMECOP_OVERRIDE_SOURCES:
            valgrind_objects.append(performance_object)
            continue
        object_path = object_root / f"{index:02d}-{source.stem}.o"
        run([compiler, *flags, *definitions, *includes,
             "-c", str(source), "-o", str(object_path)], log=log)
        valgrind_objects.append(object_path)
    return valgrind_objects, [*flags, *definitions]


def build_one(variant: Variant, backend: str, parameter: str,
              build_root: Path, clang: str, ccomp: str, ccomp_ct: str,
              workload: Path, valgrind_workload: Path,
              timecop_declassify: Path, external_archive: Path,
              openssl_libs: list[str], common_commands: list[str],
              configured_runtime_dir: Path | None) -> Path:
    source_tree = REFERENCE_ROOT / backend / parameter
    variant_root = build_root / backend / parameter / variant.name
    remove_generated(variant_root, build_root)
    stage = variant_root / "stage"
    object_root = variant_root / "objects"
    valgrind_object_root = variant_root / "valgrind-objects"
    output = variant_root / "perk-sign-workload"
    valgrind_output = variant_root / "perk-sign-valgrind"
    variant_root.mkdir(parents=True)
    shutil.copytree(source_tree, stage)
    command_log: list[str] = []

    portability_patch = apply_portability_patch(stage, command_log)
    memory_patch = apply_memory_patch(stage, command_log)
    ct_preserv_patch = apply_compcert_ct_preserv_patch(stage, command_log)
    ct_preserv_bycopy_patch = apply_compcert_ct_preserv_bycopy_patch(
        stage, command_log
    )
    timecop_patch = apply_timecop_patch(stage, command_log)
    compcert_ct_patch: Path | None = None
    if variant.compcert_ct_select:
        compcert_ct_patch = apply_compcert_ct_patch(stage, command_log)
    fixed_patch: Path | None = None
    if variant.fixed_source:
        fixed_patch = apply_fixed_patch(stage, command_log)

    objects, core_flags, assembly = compile_core(
        variant, stage, object_root, clang, ccomp, command_log
    )
    valgrind_objects, valgrind_core_flags = compile_timecop_overrides(
        variant, stage, objects, valgrind_object_root, clang, ccomp,
        command_log
    )
    compcert_ct_object: Path | None = None
    compcert_ct_assembly: Path | None = None
    compcert_ct_flags: list[str] | None = None
    if variant.compcert_ct_select:
        (compcert_ct_object, compcert_ct_assembly,
         compcert_ct_flags) = compile_compcert_ct_select(
            ccomp_ct, variant_root, command_log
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
        *[str(path) for path in objects], str(workload), str(external_archive),
    ]
    if compcert_ct_object is not None:
        link_inputs.append(str(compcert_ct_object))
    if runtime_dir is not None:
        link_inputs.append(str(runtime_dir / "libcompcert.a"))
    run([
        clang, "-fno-lto", "-o", str(output),
        *link_inputs, *openssl_libs,
    ], log=command_log)
    valgrind_link_inputs = [
        *[str(path) for path in valgrind_objects], str(valgrind_workload),
        str(timecop_declassify), str(external_archive),
    ]
    if compcert_ct_object is not None:
        valgrind_link_inputs.append(str(compcert_ct_object))
    if runtime_dir is not None:
        valgrind_link_inputs.append(str(runtime_dir / "libcompcert.a"))
    run([
        clang, "-fno-lto", "-o", str(valgrind_output),
        *valgrind_link_inputs, *openssl_libs,
    ], log=command_log)

    metadata = {
        "schema": 1,
        "built_at_utc": datetime.now(timezone.utc).isoformat(),
        "backend": backend,
        "parameter": parameter,
        "variant": variant.name,
        "source_tree": str(source_tree.resolve()),
        "source_revision": git_revision(),
        "core_compiler": variant.compiler,
        "optimization_mode": variant.optimization,
        "fixed_source": variant.fixed_source,
        "compcert_ct_scope": (
            "perk_compcert_ct_select_u only"
            if variant.compcert_ct_select else None
        ),
        "core_flags": core_flags,
        "compcert_ct_flags": compcert_ct_flags,
        "valgrind_core_flags": valgrind_core_flags,
        "clang_version": tool_version(clang),
        "compcert_version": tool_version(ccomp),
        "compcert_ct_version": (
            tool_version(ccomp_ct) if variant.compcert_ct_select else None
        ),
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
            "compcert_portability_sha256": sha256(portability_patch),
            "compcert_memory_sha256": sha256(memory_patch),
            "compcert_ct_preserv_sha256": (
                sha256(ct_preserv_patch) if ct_preserv_patch else None
            ),
            "compcert_ct_preserv_bycopy_sha256": sha256(
                ct_preserv_bycopy_patch
            ),
            "timecop_declassify_sha256": sha256(timecop_patch),
            "compcert_ct_select_sha256": (
                sha256(compcert_ct_patch) if compcert_ct_patch else None
            ),
            "fixed_multiplication_sha256": sha256(fixed_patch) if fixed_patch else None,
        },
        "compcert_ct_helper": (
            {
                "source": str((HERE / "compcert_ct_select.c").resolve()),
                "source_sha256": sha256(HERE / "compcert_ct_select.c"),
                "object": str(compcert_ct_object.resolve()),
                "object_sha256": sha256(compcert_ct_object),
            }
            if compcert_ct_object is not None else None
        ),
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
            "external_archive": {
                "path": str(external_archive),
                "sha256": sha256(external_archive),
            },
        },
        "assembly": {
            "prove_pkp": {"path": str(assembly), "sha256": sha256(assembly)},
            "compcert_ct_select": (
                {
                    "path": str(compcert_ct_assembly),
                    "sha256": sha256(compcert_ct_assembly),
                }
                if compcert_ct_assembly is not None else None
            ),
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
    print(f"built {backend}/{parameter}/{variant.name}: {output}")
    return output


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--backend", default="aes_keccak")
    parser.add_argument("--parameter", default="perk-3-short")
    parser.add_argument("--variants", nargs="+", default=["all"],
                        help="all, clang, compcert, compcert-ct, or explicit "
                             "variant names")
    parser.add_argument("--build-root", type=Path, default=DEFAULT_BUILD_ROOT)
    parser.add_argument("--clang", default=os.environ.get("CLANG", "clang"))
    parser.add_argument("--ccomp", default=os.environ.get("CCOMP", "ccomp"))
    parser.add_argument(
        "--ccomp-ct", default=os.environ.get("CCOMP_CT", "ccomp-ct"),
        help="CompCert-ct ccomp used by ref-compcert-ct for its select helper",
    )
    parser.add_argument(
        "--compcert-runtime-dir", type=Path,
        default=(Path(os.environ["CCOMP_RUNTIME_DIR"])
                 if "CCOMP_RUNTIME_DIR" in os.environ else None),
        help="directory containing libcompcert.a; source builds are auto-detected",
    )
    parser.add_argument("--ar", default=os.environ.get("AR", "ar"))
    parser.add_argument("--openssl-cflags", default=os.environ.get("OPENSSL_CFLAGS"))
    parser.add_argument("--openssl-libs", default=os.environ.get("OPENSSL_LIBS"))
    args = parser.parse_args()

    try:
        backend = normalize_backend(args.backend)
        parameter = normalize_parameter(args.parameter)
        selected = expand_variants(args.variants)
    except ValueError as error:
        parser.error(str(error))

    clang = resolve_tool(args.clang)
    if clang is None:
        parser.error(f"Clang executable not found: {args.clang!r}")
    ar = resolve_tool(args.ar)
    if ar is None:
        parser.error(f"archiver not found: {args.ar!r}")
    if shutil.which("patch") is None:
        parser.error("patch is required")
    if any(VARIANTS[name].compiler == "compcert" for name in selected):
        if resolve_tool(args.ccomp) is None:
            parser.error(
                f"CompCert executable not found: {args.ccomp!r}; set --ccomp or CCOMP"
            )
    if any(VARIANTS[name].compcert_ct_select for name in selected):
        if resolve_tool(args.ccomp_ct) is None:
            parser.error(
                f"CompCert-ct executable not found: {args.ccomp_ct!r}; "
                "set --ccomp-ct or CCOMP_CT"
            )

    source_tree = REFERENCE_ROOT / backend / parameter
    if not source_tree.is_dir():
        parser.error(f"missing source tree: {source_tree}")
    build_root = args.build_root.expanduser().resolve()
    build_root.mkdir(parents=True, exist_ok=True)
    ssl_cflags, ssl_libs = openssl_flags(args.openssl_cflags, args.openssl_libs)

    common_commands: list[str] = []
    common_root = build_root / "_common" / backend / parameter
    remove_generated(common_root, build_root)
    workload, valgrind_workload, timecop_declassify, external_archive = compile_shared(
        clang, ar, source_tree, common_root, ssl_cflags, common_commands
    )
    (common_root / "commands.txt").write_text(
        "\n".join(common_commands) + "\n", encoding="utf-8"
    )

    for name in selected:
        build_one(
            VARIANTS[name], backend, parameter, build_root, clang, args.ccomp,
            args.ccomp_ct,
            workload, valgrind_workload, timecop_declassify, external_archive,
            ssl_libs, common_commands,
            args.compcert_runtime_dir,
        )
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, RuntimeError, subprocess.CalledProcessError) as error:
        print(f"error: {error}", file=sys.stderr)
        raise SystemExit(1)
