# ct-grind harnesses

These harnesses exercise the original portable-C implementation with
Valgrind/Memcheck undefined-value tracking.

`test_ct_keypair.c` checks key generation. `test_ct_masked_sign.c` follows the
setup used by `Dilithium/simple_test.c`: it generates and unpacks a key, masks
`key`, `s1`, and `s2`, and calls `masked_crypto_sign_signature` once. Signature
verification is deliberately outside the tainted execution path.

The default matrix in `../run_ctgrind.sh` combines the parameter modes accepted
by the Makefile with the masking-order and implementation variants described by
the repository README:

- Dilithium modes 2, 3, and 5;
- masking orders 1 through 8 (the range in `Dilithium/run_benchmarks.py`);
- randomized masked sampling of `y` and the `MLDSA_Y` variant;
- GCC and Clang at `-O0`, `-O1`, `-O2`, `-O3`, and `-Os`;
- key generation and masked signing.

The Makefiles contain no LTO target, so LTO is not a matrix entry. They also
contain no AVX2/reference or other architecture-backend split. The runner keeps
the Makefile's `-march=native` flag and stores logs under an architecture-named
directory. Environment variables at the top of the script can narrow the
matrix for a quick run.

One Makefile detail matters when reproducing the repository's builds:
`simple_tests` does not use `$(MACRO)`, so `ORDER=...` does not affect that
target and the header default (order 2) is used. The `bench` target does pass
`-DMASKING_ORDER=$(ORDER)`. The ct runner passes the define explicitly for
every masked-signing entry.

Also, `Dilithium/config.h` hard-codes the symbol namespace and algorithm name
to `Dilithium3`, even when `DILITHIUM_MODE=2` selects the mode-2 parameters.
Consequently, mode-2 ct-grind stacks can contain function names beginning with
`pqcrystals_dilithium3_ref_`; this is a naming inconsistency in the original
source, not evidence that the runner selected mode 3.

All system-random outputs and `rand16/32/64`-derived words are poisoned at the
RNG boundary. Consumers immediately unpoison a word when it is used solely as
an independent sharing, refreshing, blinding, or masked-Keccak/ISW mask.
Randomness that determines the semantic signing nonce `y` remains poisoned.
The other guarded source annotations declassify only data already exposed by
the scheme: public-key material, rejected challenges, rejection/norm
predicates, and the accepted signature. They do not declassify `w0`, `w1`,
hint bits, complete masked shares, or rejected responses.

This is a constant-time noninterference test, not a proof of probing security.
The project README says only mode 2 was tested by the authors, and its
`run_benchmarks.py` likewise selects only mode 2. Modes 3 and 5 are enabled
here because both `params.h` and the masking-gadget headers provide mode-specific
parameters and the Makefile accepts `MODE`. Findings or successful runs for
modes 3 and 5 should still be described as analysis of author-unvalidated
configurations.

Run the complete default matrix with:

```sh
./run_ctgrind.sh
```

For a quick representative entry:

```sh
CC_MATRIX=gcc OPT_MATRIX=-O0 TEST_MATRIX=masked_sign \
MASKING_ORDER_MATRIX=1 Y_VARIANT_MATRIX=randomized_y ./run_ctgrind.sh
```

The full default matrix has 510 entries: for each compiler/optimization pair
and each of three modes, one key-generation entry plus 16 masked-signing
entries. Use
`MODE_MATRIX`, `MASKING_ORDER_MATRIX`, `Y_VARIANT_MATRIX`, `CC_MATRIX`,
`OPT_MATRIX`, and `TEST_MATRIX` to select a subset.
