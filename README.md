# Lost in Compilation study artifact

This repository contains the code, evaluated implementations, tooling, logs, and helper scripts used while researching and writing the paper titled *Lost in Compilation: How Compilers Alter Constant-Time Behavior in Post-Quantum Signatures*.

The work focuses on timing side-channel leakage in post-quantum digital signature implementations, especially leaks observable through Valgrind/Timecop-style instrumentation and candidate-specific constant-time test harnesses.

## Repository layout

```text
.
├── evaluated-implementations/
│   ├── lattice/
│   │   ├── ml-dsa/
│   │   │   ├── itzmeanjan-ml-dsa/
│   │   │   ├── mldsa-native/
│   │   │   ├── pqcrystals-dilithium/
│   │   │   └── masked_dilithium/
│   │   └── fn-dsa/
│   │       ├── c-fn-dsa/
│   │       └── masked_FALCON/
│   ├── hash-based/
│   │   └── slh-dsa/
│   │       ├── slhdsa-c-main/
│   │       ├── sphincs-plus-master/          # SLH-DSA C++20
│   │       ├── sphincsplus-master/           # SLH-DSA reference
│   │       └── sidechannel-resistent-main/   # masked SLH-DSA
│   └── mpc-in-the-head/
│       ├── mirath-v2.1.0/
│       ├── mqom-v2.1/
│       ├── perk-v2.2.0/
│       └── ryde_v2.1.0/
├── patched-implementations/
│   ├── compcert-patched/
│   │   ├── mirath/
│   │   └── perk/
│   └── fixed-constant-time/
│       ├── perk-v2.2.0/
│       ├── ryde_v2.1.0/
│       └── itzmeanjan-ml-dsa/
└── toolchain/
    ├── ct-tools/
    │   ├── timecop/
    │   ├── compcert/
    │   ├── compcert-ct/
    │   └── valgrind-git/
    ├── amd64-dockerfile/
    ├── arm64-dockerfile/
    └── arm64-compcert-dockerfile/
```

### Important pieces:

`evaluated-implementations/`: original minimally modified implementations, candidate-local CT harnesses, run scripts, and generated logs. <br/>
`patched-implementations/compcert-patched`: modified implementations to support compiling by CompCert 3.17 and CompCert-CT-preserving. <br/>
`patched-implementations/fixed-constant-time`: modified implementations to produce constant-time binaries when compiling with Clang/GCC. <br/>
`toolchain/`: Docker build files and bundled CT tooling used to create reproducible Linux analysis environments. <br/>
`toolchain/ct-tools/timecop/`: Timecop headers and helper files used by the candidate CT harnesses. <br/>
`toolchain/ct-tools/compcert/`: CompCert 3.17 source tree used by the Docker images. <br/>
`toolchain/ct-tools/compcert-ct/`: CompCert-CT-preserving by Barthe et al. source tree used by the Docker images. <br/>
`toolchain/ct-tools/valgrind-git/`: Valgrind source tree used by the Docker images, with the KyberSlash patch applied manually. <br/>


## Credits

- Research, toolchain adaptation, candidate integration, analysis scripts, Docker image updates, and repository assembly: Adam Kopeć.
- C-FN-DSA was taken from [pornin/c-fn-dsa](https://github.com/pornin/c-fn-dsa).
- `masked_FALCON` was taken from [burak231708/masked_FALCON](https://github.com/burak231708/masked_FALCON) and adapted using C-FN-DSA for signing logic, as the original repository provides the masked sampler rather than a complete FN-DSA implementation.
- `itzmeanjan-ml-dsa` was taken from [itzmeanjan/ml-dsa](https://github.com/itzmeanjan/ml-dsa).
- `mldsa-native` was taken from [pq-code-package/mldsa-native](https://github.com/pq-code-package/mldsa-native).
- `pqcrystals-dilithium` was taken from [pq-crystals/dilithium](https://github.com/pq-crystals/dilithium).
- `masked_dilithium` was taken from [fragerar/tches24_masked_Dilithium](https://github.com/fragerar/tches24_masked_Dilithium), accompanying the work *Improved High-Order Masked Generation of Masking Vector and Rejection Sampling in Dilithium*.
- `slhdsa-c-main` was taken from [pq-code-package/slhdsa-c](https://github.com/pq-code-package/slhdsa-c).
- `sphincs-plus-master` was taken from [itzmeanjan/sphincs-plus](https://github.com/itzmeanjan/sphincs-plus).
- `sphincsplus-master` was taken from the official [sphincs/sphincsplus](https://github.com/sphincs/sphincsplus) reference implementation.
- `sidechannel-resistent-main` was taken from [sphincs/sidechannel-resistent](https://github.com/sphincs/sidechannel-resistent), accompanying the work *Side Channel Resistant Sphincs+*.
- The other candidate implementations were taken from their official pages hosting submission packages to the NIST post-quantum digital signature competition.
- The post-quantum signature schemes and original candidate implementation packages were prepared by their own authors, submitters, and maintainers. Their README files and supporting documentation are kept in the candidate directories.
- Third-party tools and libraries, including Valgrind, Timecop, BINSEC, CMake, Meson, and related dependencies, remain the work of their respective authors and projects.

## Requirements

Recommended:

- Docker, for reproducible Linux builds on `amd64` or `arm64`.
- A shell environment with `bash`, `make`, `python3`, `gcc`, `clang`, `cmake`, and `valgrind` if running natively.

The Valgrind/Timecop scripts assume that `valgrind` is available in `PATH` and that the candidate's build system can find the Timecop headers under this repository.

## Building the Docker toolchain

From the repository root, build one of the architecture-specific images. Use
the `toolchain/` directory as the Docker build context:

```bash
docker build -t pqdss-ct:amd64 \
  -f toolchain/amd64-dockerfile/Dockerfile toolchain
docker build -t pqdss-ct:arm64 \
  -f toolchain/arm64-dockerfile/Dockerfile toolchain

# ARM64 build host with CompCert 3.17 and CompCert-CT-preserving,
# both configured to generate AMD64 Linux code.
docker build --platform linux/arm64 -t pqdss-compcert:arm64-cross-amd64 \
  -f toolchain/arm64-compcert-dockerfile/Dockerfile toolchain
```

Then run a container with the repository mounted:

```bash
docker run --rm -it \
  -v "$PWD:/work" \
  -w /work \
  pqdss-ct:amd64 \
  bash
```

For ARM64-native CompCert cross-compilation, mount the same repository at the
CompCert image's working directory:

```bash
docker run --rm -it --platform linux/arm64 \
  -v "$PWD:/workspace" \
  -w /workspace \
  pqdss-compcert:arm64-cross-amd64 \
  bash
```

Please use the image matching the architecture you want to analyze. For example, use
`pqdss-ct:arm64` when analyzing the behavior for ARM64.

The `pqdss-compcert:arm64-cross-amd64` image is a cross-compilation environment:
CompCert 3.17 and CompCert-CT run natively on ARM64, but both emit AMD64 Linux binaries. 
Please make sure that the Docker VM has enough RAM/Swap assigned, we recommend at least 96 GB.
The use that image to build MIRATH and PERK, then use the  same mounted repository on a 
native AMD64 host with `pqdss-ct:amd64` to run the generated binaries, Timecop/Valgrind 
checks, and performance measurements. Do not report timing measurements collected through 
ARM64-to-AMD64 emulation, and do not use ARM64 Valgrind to inspect the generated AMD64 binaries.

## Running candidate analyses

The candidate-local scripts build the relevant Timecop targets and run them under Valgrind Memcheck. Logs are written inside each candidate directory, usually under `valgrind_logs*`, `amd64-logs/`, or `arm64-logs/`.

### RYDE

```bash
cd evaluated-implementations/mpc-in-the-head/ryde_v2.1.0
./run_valgrind_all_variants.sh --cc clang --opt -O2
```

To sweep compilers and optimization levels:

```bash
cd evaluated-implementations/mpc-in-the-head/ryde_v2.1.0
for cc in clang gcc; do
  for opt in -O0 -O1 -O2 -O3 -Os; do
    ./run_valgrind_all_variants.sh --cc "$cc" --opt "$opt"
  done
done
```

### MIRATH

```bash
cd evaluated-implementations/mpc-in-the-head/mirath-v2.1.0
./run_valgrind_all_variants.sh --cc clang --opt -O2
```

The MIRATH script accepts `--cc`, `--opt`, `--build-type`, `--extra-cmake`, and `--avx-flags`. AVX variants append the AVX-related flags defined by the script unless overridden.

### PERK

For amd64-style runs:

```bash
cd evaluated-implementations/mpc-in-the-head/perk-v2.2.0
./run_valgrind_timecop_all.sh --compiler clang --opt-level -O2
```

For arm64-style runs:

```bash
cd evaluated-implementations/mpc-in-the-head/perk-v2.2.0
./run_valgrind_timecop_all_arm.sh --compiler gcc --opt-level -O2
```

Both scripts also accept positional arguments:

```bash
./run_valgrind_timecop_all.sh clang -O3
```

### MQOM

For the default arm-oriented script:

```bash
cd evaluated-implementations/mpc-in-the-head/mqom-v2.1
./run_valgrind_all_variants.sh
```

For x86 platform variants:

```bash
cd evaluated-implementations/mpc-in-the-head/mqom-v2.1
./run_valgrind_all_variants_x86.sh
```

The MQOM scripts build `timecop_sign` and `timecop_keygen` targets across the configured implementation and platform variants.

### ML-DSA

Single run script per implementation compiling for the current target architecture.

```bash
cd evaluated-implementations/lattice/ml-dsa/...
./run_valgrind_all_variants.sh
```

### C-FN-DSA

Single run script compiling for the current target architecture.

```bash
cd evaluated-implementations/lattice/fn-dsa/c-fn-dsa
./run_valgrind_all_variants.sh
```

This script builds and checks the `timecop_sign_512`, `timecop_sign_1024`, `timecop_keygen_512`, and `timecop_keygen_1024` targets under the configured subvariants.

### Masked FN-DSA / Falcon

Single run script compiling for the current target architecture.

```bash
cd evaluated-implementations/lattice/fn-dsa/masked_FALCON
./run_valgrind_all_variants.sh
```

This script builds and checks the `timecop_sign_512`, `timecop_sign_1024`, `timecop_keygen_512`, and `timecop_keygen_1024` targets under the configured subvariants.

### SLH-DSA

Single run script per implementation compiling for the current target architecture.

```bash
cd evaluated-implementations/hash-based/slh-dsa/...
./run_valgrind_all_variants.sh
```

## Patched Implementations

The fixed implementations follow the same approach for building/running as the evaluated implementations.

### CompCert

The MIRATH and PERK CompCert directories retain clean reference sources.
`compcert/build_variants.py` copies those sources to a temporary staging tree
and applies the compatibility, instrumentation, declassification, and optional
fixed-source patches required for the selected compiler and variant. The clean
source trees are not modified in place. Build and measurement commands are
documented in each `compcert-patched/.../compcert/README.md`. In the ARM64
cross-compilation image, select only CompCert variants and use
`x86_64-linux-gnu-gcc` for their support sources and final link. Build the
Clang comparison variants separately on native AMD64; otherwise they would be
ARM64 binaries mixed into an AMD64 experiment.

## Notice

Candidate READMEs, licenses, KATs, and supporting documentation are retained
where present. Scripts and code patches were prepared and applied with the help of OpenAI's Codex GPT 5.5 and 5.6.
