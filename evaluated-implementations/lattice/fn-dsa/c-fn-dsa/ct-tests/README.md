# FN-DSA keygen/sign CT harnesses

These harnesses use the current `c-fn-dsa-main` API and its provisional
FIPS 206 data layout.  They cover key generation and signing only.

The poisoning boundary is deliberate:

- key generation poisons the 32-byte key seed;
- signing poisons encoded `f`, `g`, and `F` plus the 40-byte signing seed;
- the private-key tag and 64-byte `tr = H(PK)` tail are public;
- message/context, encoded public key, `mu`, API status/length, and a completed
  signature are public;
- sampler outputs, `s1`, and `s2` stay secret until successful signature
  encoding has completed.

Build and run a functional smoke test:

```sh
make -C ct-tests
ct-tests/build/ct_keygen 9
ct-tests/build/ct_sign 9
```

On Linux with Valgrind headers and runtime installed, run the full matrix from
the top-level FN-DSA directory with:

```sh
./run_ctgrind.sh
```

The runner checks GCC and Clang, five optimization levels, degrees 512 and
1024, and keygen and sign.  It also selects several implementation profiles
for the current host:

- x86-64: automatic dispatch, AVX2/SSE2-enabled, SSE2-only, and portable;
- AArch64: automatic NEON, explicitly enabled NEON, NEON parallel SHAKE, and
  portable;
- RV64: automatic dispatch, explicitly enabled RV64D, division emulation, full
  division/square-root emulation, and portable.

Override a dimension with `CC_MATRIX`, `OPT_MATRIX`, `LOGN_MATRIX`,
`TEST_MATRIX`, or `HARDWARE_MATRIX`; for example:

```sh
CC_MATRIX=clang OPT_MATRIX=-O2 HARDWARE_MATRIX="default portable" \
  ./run_ctgrind.sh
```

The standalone CT Makefile remains portable by default; the runner explicitly
sets `BACKEND_FLAGS` for each profile. Key generation and Falcon/FN-DSA
rejection loops are variable-time by design, so strict Memcheck findings at
those decisions are analysis results, not permission to blanket-unpoison their
inputs. Every run has its own log and the script continues through flagged
entries before returning a summary.
