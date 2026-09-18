# ctgrind tests

The local runner exercises the implementation's existing header-only API. It
builds `ct_keygen` and the API's existing randomized `ct_sign`; no new signing
mode or implementation entry point is introduced. The default full matrix
covers all twelve supplied simple/robust SHAKE parameter headers;
`--profile smoke` explicitly limits it to SPHINCS+-SHAKE-128f-simple.

Every parameter/harness entry is crossed with `g++` and `clang++` and with
`-O0`, `-Os`, `-O1`, `-O2`, and `-O3`. LTO is disabled unless explicitly
enabled with `--lto`.

Measured key-generation seeds and randomized-signing bytes are poisoned at
their source. Signing fixtures use fixed, defined seeds, then poison the whole
secret key immediately before signing. Public-key fields, `R`, the message
digest, exact signature components, and verifier-reconstructible FORS/XMSS
roots are declassified; unrelated internal tree nodes remain poisoned.
