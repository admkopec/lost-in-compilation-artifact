# ct-grind harnesses

Run the complete host-specific matrix from the repository root:

```sh
./run_ctgrind.sh
```

The default matrix is:

- Dilithium modes 2, 3, and 5
- GCC and Clang
- `-O0`, `-O1`, `-O2`, `-O3`, and `-Os`
- key-pair generation and signing
- `ref` on x86-64 and AArch64
- `avx2` only on an x86-64 host with AVX2

There is no LTO entry because neither implementation Makefile provides an LTO
target or option.

The script accepts space-separated overrides through `CC_MATRIX`,
`OPT_MATRIX`, `MODE_MATRIX`, `TEST_MATRIX`, and `IMPLEMENTATION_MATRIX`.
For example:

```sh
CC_MATRIX=clang OPT_MATRIX="-O0 -O3" MODE_MATRIX=2 \
  IMPLEMENTATION_MATRIX=ref ./run_ctgrind.sh
```

`randombytes()` marks every byte it returns as secret when
`DILITHIUM_CT_TESTING` is defined. The implementation declassifies only public
key material, the challenge, specification-permitted rejection predicates, and
an accepted signature. In particular, rejected hint bits and hint positions
remain secret, so findings in `make_hint` are not hidden by the harness.

Logs are written under `valgrind_logs_<architecture>/`. The script exits with a
nonzero status if Valgrind reports a finding or if a matrix entry fails to build
or run.
