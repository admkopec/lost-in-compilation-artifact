# MIRATH reference CompCert benchmark

This harness compares the two MIRATH reference parameter sets whose signing
code becomes non-constant-time specifically under Clang `-O3` on AMD64:

- `mirath_tcith_1b_fast`
- `mirath_tcith_3b_fast`

The AVX implementation and the other MIRATH parameter sets are intentionally
outside this experiment. The AVX versions of these targets are already clean
in the stored Clang `-O3` Timecop runs, while the `a` targets contain
source-level secret-dependent table accesses rather than only a
compiler-introduced transformation.

## Compared binaries

| Variant | MIRATH core | Compiler flags | Empty mask barrier |
|---|---|---|---|
| `ref-clang-original` | original | Clang `-O3` plus the submission's release flags | no |
| `ref-clang-fixed` | fixed | same Clang flags | yes |
| `ref-compcert` | original | CompCert `-O` | no |
| `ref-compcert-Obranchless` | original | CompCert `-Obranchless` | no |
| `ref-compcert-O0` | original | CompCert `-O0` resource fallback | no |

The fixed patch materializes the masks derived from `a` in
`mirath_ff_mu_mult` before they are ANDed with field elements. It is applied
only to a copied staging tree; the submitted MIRATH trees are never modified.

Every variant also receives `patches/compcert-memory.patch`. It converts the
large automatic `{0}` initializers in signing, verification, and partial GGM
tree expansion into equivalent `memset` calls, preventing CompCert's front end
from constructing hundreds of thousands of scalar assignments.

The reference implementation's scalar Keccak configuration does not enable
its optional `shld` inline assembly and the
CompCert does not need `-finline-asm` flag.

The compiler-transformation result being studied was observed on AMD64 and therefore this patch and CompCert builds were tested on AMD64.

## Run

You can build and run separately for parameters, commitments and variants:

```sh
./build_variants.py --parameter 3b_fast --commit sha3 --variants all \
  --ccomp /opt/compcert/bin/ccomp
./run_matrix.py --parameter 3b_fast --commit sha3 --variants all \
  --rounds 30 --warmups 1 --iterations 1 --cpu 2
```

The commit argument is `default`, `sha3`, or `all`. The parameter is
`1b_fast`, `3b_fast`, or `all`.

To build for CompCert-CT please `ref-compcert-O` variant (branchless mode is unsupported there) and run:
```sh
./build_variants.py \
  --parameter 3b_fast \
  --commit default \
  --variants ref-compcert \
  --build-root build-ct-preserv \
  --clang x86_64-linux-gnu-gcc \
  --ccomp /opt/compcert-ct/bin/ccomp \
  --compcert-runtime-dir /opt/compcert-ct/lib/compcert \
  --openssl-cflags="-I/opt/amd64-sysroot/usr/include -I/opt/amd64-sysroot/usr/include/x86_64-linux-gnu" \
  --openssl-libs="-L/opt/amd64-sysroot/usr/lib/x86_64-linux-gnu -lssl -lcrypto"
```

Every variant also produces `mirath-sign-valgrind`. It performs one untimed
signing operation with the secret seed (the first half of `sk`) marked
undefined. The embedded public seed and deterministic signing randomness
remain defined. Run, for example:

```sh
./run_valgrind.sh 1b_fast default ref-compcert
./run_valgrind.sh 1b_fast default ref-compcert-Obranchless
```
