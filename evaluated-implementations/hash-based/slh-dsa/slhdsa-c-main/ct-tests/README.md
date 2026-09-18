# CT-grind

`../run_valgrind_all_variants.sh` builds `ct_keygen` and hedged `ct_sign` for
all twelve runtime FIPS-205 parameter objects by default, crossed with both
`gcc` and `clang` and with `-O0`, `-Os`, `-O1`, `-O2`, and `-O3`. LTO is off.
Use `--profile smoke` only for an explicit SHAKE-128f quick run;
`--compilers`, `--opts`, and `--lto` override the other axes.

All measured key-generation and hedging RNG output is poisoned. The
implementation declassifies only PK.seed, PK.root, R, the Hmsg digest/indices,
completed FORS/XMSS signature components, and roots reconstructed from those
components.
The signing fixture is built from fixed, defined bytes; its complete private
key is poisoned immediately before the measured signing call.
