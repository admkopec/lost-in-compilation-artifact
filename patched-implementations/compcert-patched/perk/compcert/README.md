# PERK reference CompCert benchmark

This harness measures the PERK reference implementation while keeping the
source-level `b.u` experiment, the two CompCert 3.17 modes, and the
CompCert-CT-preserving compiler.

## Compared variants

| Variant | PERK source | Core compiler flags |
|---|---|---|
| `ref-clang-original` | original `if (b.u)` | Clang `-O3` |
| `ref-clang-fixed` | `a->u = (gf2_q_elt)b.u * c` | Clang `-O3` |
| `ref-compcert-O` | original `if (b.u)` | CompCert `-O -fstruct-passing` |
| `ref-compcert-Obranchless` | original `if (b.u)` | CompCert `-Obranchless -fstruct-passing` |

The compiler-transformation result being studied was observed on AMD64. The
cross-compilation image runs the two CompCert compilers on ARM64 but generates
AMD64 Linux binaries. Build in that image, then run the generated binaries,
Timecop/Valgrind checks, and performance measurements on a native AMD64 host.
Do not use ARM64 Valgrind for the generated binaries or report measurements
collected under QEMU user-mode emulation.

## Run

You can build and run separately for backends, parameters, and variants. In
the ARM64 cross-compilation image, select a CompCert variant and use the AMD64
cross compiler and archiver for the support, archive, and link steps:

```sh
./build_variants.py --backend aes_keccak --parameter perk-3-fast --variants ref-compcert-Obranchless \
  --clang x86_64-linux-gnu-gcc --ar x86_64-linux-gnu-ar \
  --ccomp /opt/compcert/bin/ccomp
./run_matrix.py --backend aes_keccak --parameter perk-3-fast --variants ref-compcert-Obranchless \
  --rounds 30 --warmups 1 --iterations 1 --cpu 2
```

The backend argument is `aes_keccak`, `aes_aes`, `keccak_keccak`, or `all`.
The parameter is `perk-1-fast`, `perk-1-short`, `perk-3-fast`,
`perk-3-short`, `perk-5-fast`, `perk-5-short`, or `all`.

Build `ref-clang-original` and `ref-clang-fixed` separately on a native AMD64
host when those comparison binaries are required. They may use the same build
root as the cross-compiled CompCert variants.

To build with CompCert-CT-preserving, use the `ref-compcert-O` variant
(branchless mode is unsupported there) and run the following command in the
ARM64 cross-compilation image. The backend and parameter are examples. The
image already supplies the AMD64 OpenSSL include and library settings through
`OPENSSL_CFLAGS` and `OPENSSL_LIBS`.

```sh
./build_variants.py \
  --backend aes_keccak \
  --parameter perk-3-fast \
  --variants ref-compcert-O \
  --build-root build-ct-preserv \
  --clang x86_64-linux-gnu-gcc \
  --ar x86_64-linux-gnu-ar \
  --ccomp /opt/compcert-ct/bin/ccomp \
  --compcert-runtime-dir /opt/compcert-ct/lib/compcert
```

On a native AMD64 host, run the binaries from that build tree and keep their
measurements separate from the CompCert 3.17 results:

```sh
./run_matrix.py \
  --backend aes_keccak \
  --parameter perk-3-fast \
  --variants ref-compcert-O \
  --build-root build-ct-preserv \
  --output-dir results-ct-preserv \
  --rounds 30 --warmups 1 --iterations 1 --cpu 2
```
