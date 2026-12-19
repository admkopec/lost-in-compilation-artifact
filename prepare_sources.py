#!/usr/bin/env python3
"""Prepare third-party sources and apply the artifact patches."""

from __future__ import annotations

import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tarfile
import tempfile
import urllib.request
import zipfile


ROOT = Path(__file__).resolve().parent
LOCK_PATH = ROOT / "sources.lock.json"
DOWNLOADS = ROOT / "downloads"
COPY_IGNORE = shutil.ignore_patterns(".git")


class SourceError(RuntimeError):
    pass


def load_lock() -> dict:
    with LOCK_PATH.open("r", encoding="utf-8") as handle:
        return json.load(handle)


def run(*args: str, cwd: Path | None = None) -> None:
    subprocess.run(args, cwd=cwd, check=True)


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def archive_path(source: dict) -> Path:
    return DOWNLOADS / source["filename"]


def extracted_path(name: str) -> Path:
    return DOWNLOADS / "extracted" / name


def checked_member_path(name: str) -> Path:
    candidate = Path(name)
    if candidate.is_absolute() or ".." in candidate.parts:
        raise SourceError(f"unsafe archive member: {name}")
    return candidate


def extract_archive(archive: Path, destination: Path, strip_prefix: str) -> None:
    parent = destination.parent
    parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="extract-", dir=parent) as tmp_name:
        tmp = Path(tmp_name)
        if zipfile.is_zipfile(archive):
            with zipfile.ZipFile(archive) as bundle:
                for member in bundle.infolist():
                    checked_member_path(member.filename)
                bundle.extractall(tmp)
                for member in bundle.infolist():
                    mode = (member.external_attr >> 16) & 0o777
                    extracted_member = tmp / member.filename
                    if mode and extracted_member.exists():
                        extracted_member.chmod(mode)
        elif tarfile.is_tarfile(archive):
            with tarfile.open(archive) as bundle:
                for member in bundle.getmembers():
                    checked_member_path(member.name)
                    if member.issym() or member.islnk():
                        checked_member_path(member.linkname)
                bundle.extractall(tmp, filter="data")
        else:
            raise SourceError(f"unsupported archive format: {archive}")

        source_root = tmp / strip_prefix
        if not source_root.is_dir():
            raise SourceError(f"archive does not contain {strip_prefix}/")
        if destination.exists():
            shutil.rmtree(destination)
        shutil.move(str(source_root), destination)


def fetch_file(name: str, source: dict) -> Path:
    destination = archive_path(source)
    destination.parent.mkdir(parents=True, exist_ok=True)
    if destination.exists() and sha256(destination) == source["sha256"]:
        print(f"ok archive {name}")
    else:
        partial = destination.with_suffix(destination.suffix + ".part")
        partial.unlink(missing_ok=True)
        print(f"download {name}: {source['url']}")
        with urllib.request.urlopen(source["url"]) as response, partial.open("wb") as handle:
            shutil.copyfileobj(response, handle)
        actual = sha256(partial)
        if actual != source["sha256"]:
            partial.unlink(missing_ok=True)
            raise SourceError(
                f"SHA-256 mismatch for {name}: expected {source['sha256']}, got {actual}"
            )
        partial.replace(destination)

    return destination


def verify_manual_file(name: str, source: dict) -> Path:
    destination = archive_path(source)
    if not destination.is_file():
        raise SourceError(
            f"manual download required for {name}: download {source['url']} and place it at {destination}"
        )
    actual = sha256(destination)
    if actual != source["sha256"]:
        raise SourceError(
            f"SHA-256 mismatch for {name}: expected {source['sha256']}, got {actual}"
        )
    print(f"ok manual  {name}")
    return destination


def fetch_archive(name: str, source: dict, *, manual: bool = False) -> None:
    destination = (
        verify_manual_file(name, source)
        if manual
        else fetch_file(name, source)
    )

    extracted = extracted_path(name)
    marker = extracted.parent / f"{extracted.name}.sha256"
    if (
        extracted.is_dir()
        and marker.is_file()
        and marker.read_text(encoding="utf-8").strip() == source["sha256"]
    ):
        return
    extract_archive(destination, extracted, source["strip_prefix"])
    marker.write_text(source["sha256"] + "\n", encoding="utf-8")


def fetch(lock: dict) -> None:
    if any(source["kind"] == "git" for source in lock["sources"].values()):
        run("git", "submodule", "update", "--init", "--recursive", cwd=ROOT)
    for name, source in lock["sources"].items():
        if source["kind"] == "git":
            continue
        elif source["kind"] == "archive":
            fetch_archive(name, source)
        elif source["kind"] == "manual-archive":
            fetch_archive(name, source, manual=True)
        elif source["kind"] == "file":
            fetch_file(name, source)
        else:
            raise SourceError(f"unknown source kind for {name}: {source['kind']}")


def source_tree(lock: dict, name: str) -> Path:
    source = lock["sources"][name]
    if source["kind"] == "git":
        return ROOT / source["path"]
    return extracted_path(name)


def remove_generated(destination: Path) -> None:
    try:
        destination.relative_to(ROOT)
    except ValueError as error:
        raise SourceError(f"refusing to remove path outside repository: {destination}") from error
    if destination.is_symlink() or destination.is_file():
        destination.unlink()
    elif destination.exists():
        shutil.rmtree(destination)


def build_target(lock: dict, target: dict) -> None:
    destination = ROOT / target["destination"]
    remove_generated(destination)
    source = source_tree(lock, target["source"])
    shutil.copytree(
        source,
        destination,
        symlinks=True,
        ignore=COPY_IGNORE,
    )
    for copy in target.get("copies", []):
        copy_source = source / copy["from"]
        copy_destination = destination / copy["to"]
        if copy_source.is_dir():
            shutil.copytree(
                copy_source, copy_destination, dirs_exist_ok=True, symlinks=True
            )
        else:
            copy_destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(copy_source, copy_destination)
    for component in target.get("components", []):
        component_source = source_tree(lock, component["source"])
        component_destination = destination / component["destination"]
        shutil.copytree(
            component_source,
            component_destination,
            dirs_exist_ok=True,
            symlinks=True,
            ignore=COPY_IGNORE,
        )
    remote_patches = target.get("remote_patches", [])
    local_patches = target.get("patches", [])
    if remote_patches or local_patches:
        # Without a repository rooted here, `git apply` discovers the outer
        # artifact repository and filters paths relative to this subdirectory.
        # A temporary repository makes patch paths unambiguously relative to
        # the generated target and also supports binary Git patches.
        run("git", "init", "-q", cwd=destination)
        try:
            for item in remote_patches:
                patch_name = item["source"]
                excludes = item.get("exclude", [])
                patch_path = archive_path(lock["sources"][patch_name])
                arguments = [
                    "git",
                    "apply",
                    "--whitespace=nowarn",
                    *[f"--exclude={path}" for path in excludes],
                ]
                run(*arguments, str(patch_path), cwd=destination)
            for patch in local_patches:
                patch_path = ROOT / patch
                run(
                    "git",
                    "apply",
                    "--whitespace=nowarn",
                    str(patch_path),
                    cwd=destination,
                )
        finally:
            shutil.rmtree(destination / ".git", ignore_errors=True)
    print(f"built {target['destination']}")


def build_targets(lock: dict) -> None:
    for target in lock["targets"]:
        build_target(lock, target)


def main() -> int:
    try:
        lock = load_lock()
        fetch(lock)
        build_targets(lock)
    except (OSError, SourceError, subprocess.CalledProcessError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
