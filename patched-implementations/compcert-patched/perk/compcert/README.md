# PERK reference CompCert benchmark

This harness measures the PERK reference implementation while keeping the
source-level `b.u` experiment, the two CompCert 3.17 modes, and the CompCert-CT preserving compiler.

## Compared variants

| Variant | PERK source | Core compiler flags |
|---|---|---|
| `ref-clang-original` | original `if (b.u)` | Clang `-O3` |
| `ref-clang-fixed` | `a->u = (gf2_q_elt)b.u * c` | Clang `-O3` |
| `ref-compcert-O` | original `if (b.u)` | CompCert `-O -fstruct-passing` |
| `ref-compcert-Obranchless` | original `if (b.u)` | CompCert `-Obranchless -fstruct-passing` |

The compiler-transformation result being studied was observed on AMD64 and therefore this patch and CompCert builds were tested on AMD64.

## Run

You can build and run separately for parameters, commitments and variants:

```sh
./build_variants.py --backend aes_keccak --parameter perk-3-fast --variants ref-compcert-Obranchless \
  --ccomp /opt/compcert/bin/ccomp
./run_matrix.py --backend aes_keccak --parameter perk-3-fast --variants ref-compcert-Obranchless \
  --rounds 30 --warmups 1 --iterations 1 --cpu 2
```

The backend argument is `aes_keccak `, `aes_aes`, `keccak_keccak`, or `all`. The parameter is
`perk-1-fast`, `perk-1-short`, `perk-3-fast`, `perk-3-short` or `all`.

To build for CompCert-CT please use `ref-compcert-O` variant (branchless mode is unsupported there) and run such commands (parameter and commit are examples):

```sh
./build_variants.py \
  --backend aes_keccak \
  --parameter perk-3-fast \
  --variants ref-compcert-O \
  --build-root build-ct-preserv \
  --clang x86_64-linux-gnu-gcc \
  --ar x86_64-linux-gnu-ar \
  --ccomp /opt/compcert-ct/bin/ccomp \
  --compcert-runtime-dir /opt/compcert-ct/lib/compcert \
  --openssl-cflags="-I/opt/amd64-sysroot/usr/include -I/opt/amd64-sysroot/usr/include/x86_64-linux-gnu" \
  --openssl-libs="-L/opt/amd64-sysroot/usr/lib/x86_64-linux-gnu -lssl -lcrypto"
```