# Masked Falcon signer CT harness

This is a research hybrid: the outer encoded key, message representative,
signature format, 40-byte signing seed, and size rules come from the current
provisional FIPS 206-oriented `c-fn-dsa-main`; the recursive sampler is replaced
with the Boolean-masked Falcon sampler from this directory.

The integration deliberately uses the portable scalar FFT path. Architecture-
specific floating-point samplers are disabled because they would bypass the
masked `SamplerZ` adapter, not because SIMD or hardware floating point is
inherently incompatible with masking.

Two domain-separated SHAKE states are used per signing attempt:

- semantic randomness supplies BaseSampler, the bimodal sign bit, and the
  Bernoulli acceptance test;
- gadget randomness supplies Boolean sharing and refresh masks.

The callback bridge is process-global and supports this single-threaded
analysis harness only. It is not a production RNG API, and deriving both
streams from the signing seed is not a claim of formal independence.

With the semantic stream held fixed, orders 2 and 3 currently produce valid
but different seeded signatures from order 1 at `logn=10`. Since mask values
should not change a recombined functional result, treat higher-order runs as
coverage of the imported research gadgets, not as evidence of higher-order
correctness or a FIPS known-answer match. Keeping the streams separate makes
this issue observable; interleaving semantic and mask draws would hide it.

The integrated sampler uses the paper's masked floor construction. The imported
rotate helper was corrected to reduce each arithmetic share modulo 64 and to
avoid C shifts by 64; without that correction, the floor gadget had undefined
behavior for valid shares and eventually returned incorrect recursive centers.
This repairs functional C semantics but does not replace the paper's masking
argument or amount to a new probing-security proof.

Explicit unpoisoning is limited to:

- independent gadget masks immediately after generation;
- the private-key tag and `tr = H(PK)` public tail;
- `mu` and completed signature bytes;
- API status/length in the harness.

Masked samples, shares as a whole, `s1`, and `s2` remain poisoned. A separate
compile-time switch, `MASKED_FALCON_CT_ALLOW_REJECTION_LEAKAGE`, exists for
targeted experiments around Falcon rejection decisions; it is off by default.

Build and run the order-1 functional smoke test:

```sh
make -C ct-tests MASKORDER=1
ct-tests/build/ct_masked_sign 9
```

On Linux with Valgrind installed, run the scalar compiler/optimization/share-
order matrix with:

```sh
ct-tests/run_ctgrind.sh
```

`MASKORDER=1,2,3` means 2, 3, and 4 Boolean shares respectively. The default
matrix combines both standard degrees, GCC/Clang, five optimization levels,
FIPS-oriented key generation, and masked signing at those three orders. Logs
are stored under `valgrind_logs_<architecture>`.

Use `CC_MATRIX`, `OPT_MATRIX`, `LOGN_MATRIX`, `MASKING_ORDER_MATRIX`, and
`TEST_MATRIX` to narrow the run. For example:

```sh
CC_MATRIX=clang OPT_MATRIX=-O1 LOGN_MATRIX=9 \
MASKING_ORDER_MATRIX=1 TEST_MATRIX=masked_sign ./run_ctgrind.sh
```

The default `REJECTION_PROFILE_MATRIX=strict` keeps semantic sampler and norm
decisions poisoned. Setting it to `falcon-rejection` enables only the explicit
Falcon rejection declassifications; it does not declassify complete samples or
signature vectors.
