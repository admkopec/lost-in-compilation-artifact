# ctgrind tests

The local runner covers the upstream reference implementation plus the SHA2
AVX2, SHAKE AVX2, Haraka AES-NI, and SHAKE AArch64 implementations available on
the host. The default full matrix covers all 18 SPHINCS+ parameter sets, each
with `simple` and `robust` thash. `--profile smoke` explicitly selects one fast
parameter set per hash family. LTO is off by default so Valgrind sees stable
debug information.
Every selected implementation/parameter/thash/harness entry is crossed with
`gcc` and `clang`, then with `-O0`, `-Os`, `-O1`, `-O2`, and `-O3`.
`--compilers`, `--opts`, and `--lto` override these axes.

The two entry points are `ct_keygen` and hedged `ct_sign`.  RNG output and the
secret key are secret.  Public keys, signatures, public seeds, addresses,
message-derived values, and values recomputable from those inputs are explicitly
declassified at the implementation boundary.
The signing fixture uses fixed, defined seed bytes, then poisons the complete
secret key immediately before the measured call.

The `shake-a64` core requires FEAT_SHA3. Current Valgrind/LibVEX cannot decode
those instructions, so it is build-only under this runner and is skipped during
real ctgrind runs.
Its legacy assembly syntax also requires `--compilers clang` on Linux.
