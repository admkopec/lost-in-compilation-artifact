# ctgrind tests

This directory tests the implementation's masked SHAKE reference core. The
default full matrix covers all six SHAKE parameter sets; `--profile smoke`
explicitly limits it to SHAKE-128f.
Each parameter/harness entry is tested with `gcc` and `clang` at `-O0`, `-Os`,
`-O1`, `-O2`, and `-O3`; LTO is off unless requested with `--lto`.
Both key generation and hedged signing use the local secret-marking RNG.
Public keys, signatures, and values derivable from public inputs are
declassified; masked shares and private-key material remain secret.
The signing fixture uses fixed, defined seed bytes, then poisons the complete
masked secret key immediately before the measured call.
