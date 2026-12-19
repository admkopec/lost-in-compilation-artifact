# Lost in Compilation study artifact

This repository contains the artifact for *Lost in Compilation: How Compilers
Alter Constant-Time Behavior in Post-Quantum Signatures*. It provides the
experiment harnesses, reproducibility patches, Docker toolchains, and recorded
results used to study timing leakage in post-quantum signature
implementations.

Third-party sources are obtained as Git submodules or release archives.
Artifact changes are stored as patches, while logs and measurements are tracked
under `results/`.

## Prepare the sources

Clone the repository:

```bash
git clone https://github.com/admkopec/lost-in-compilation-artifact.git
cd lost-in-compilation-artifact
```

Download the CompCert-CT-preserving accepted artifact from the [ACM artifact page](https://dl.acm.org/do/10.1145/3373097/full/). Place the downloaded file at:

```text
downloads/popl20main-p31-p-3371075-artifact-accepted-archive.zip
```

Then prepare all necessary sources:

```bash
python3 prepare_sources.py
```

The script downloads the remaining release archives, checks out the
submodules, and applies the artifact patches. The ACM archive must be supplied
manually because it is distributed through the ACM artifact page.

The preparation command creates `evaluated-implementations/`,
`patched-implementations/`, and the generated source directories under
`toolchain/ct-tools/`. These directories are ignored by Git.

## Repository layout

```text
.
├── sources/                 # pristine, commit-pinned Git submodules
├── downloads/               # downloaded archives; ignored by Git
├── patches/                 # changes made for this artifact
├── prepare_sources.py       # fetch sources and apply patches
├── results/                 # tracked experiment logs, outputs, and measurements
└── toolchain/               # Dockerfiles and generated ct-tools destinations
```

After preparation, these paths are created:

- `evaluated-implementations/` contains the candidate implementations plus
  artifact test harnesses and run scripts.
- `patched-implementations/compcert-patched/` contains the MIRATH and PERK
  compatibility copies used with CompCert.
- `patched-implementations/fixed-constant-time/` contains the fixed PERK, RYDE,
  and ML-DSA implementations.
- `toolchain/ct-tools/` contains the Timecop helper files and generated
  CompCert, CompCert-CT, and Valgrind source directories.

## Valgrind and KyberSlash

Valgrind is included as a submodule. During source preparation, the script
downloads and applies the official
[2024 KyberSlash patch](https://kyberslash.cr.yp.to/valgrind-varlat-patch-20240808.txt),
followed by the small compatibility and build patches in `patches/valgrind/`.

## Build the Docker toolchain

Run source preparation first, then use `toolchain/` as the Docker build
context:

```bash
python3 prepare_sources.py

docker build -t pqdss-ct:amd64 \
  -f toolchain/amd64-dockerfile/Dockerfile toolchain
docker build -t pqdss-ct:arm64 \
  -f toolchain/arm64-dockerfile/Dockerfile toolchain

docker build --platform linux/arm64 \
  -t pqdss-compcert:arm64-cross-amd64 \
  -f toolchain/arm64-compcert-dockerfile/Dockerfile toolchain
```

## Run candidate analyses

Scripts in each candidate directory build Timecop targets and run them under
the patched Valgrind Memcheck. Typical entry points include:

```bash
# RYDE
cd evaluated-implementations/mpc-in-the-head/ryde_v2.1.0
./run_valgrind_all_variants.sh --cc clang --opt -O2

# MIRATH
cd evaluated-implementations/mpc-in-the-head/mirath-v2.1.0
./run_valgrind_all_variants.sh --cc clang --opt -O2

# PERK
cd evaluated-implementations/mpc-in-the-head/perk-v2.2.0
./run_valgrind_timecop_all.sh --compiler clang --opt-level -O2

# MQOM
cd evaluated-implementations/mpc-in-the-head/mqom-v2.1
./run_valgrind_all_variants_x86.sh
```

The ML-DSA, FN-DSA/Falcon, and SLH-DSA directories similarly provide
`run_valgrind_all_variants.sh` scripts.

## Licensing and credits

The repository-level MIT License covers artifact-authored work. Third-party sources remain under their upstream terms. See `NOTICE.md` and the licensing information included with each source. Research, toolchain adaptation, candidate integration, analysis scripts, and artifact assembly are by Adam Kopeć.

Scripts and source patches were prepared and applied with assistance from
OpenAI Codex.
