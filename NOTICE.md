# NOTICE

This repository contains third-party post-quantum signature implementations used for evaluation and experimentation.

The repository-level MIT License applies only to the original code, scripts, patches, documentation, and data authored for this artifact. Third-party components remain under their own licenses, as summarized below and stated in their bundled license files and source headers.

The implementations listed below remain the work of their respective authors, submitters, and maintainers. This file is provided as an attribution and license index only. The original license files, copyright notices, source-file headers, and other notices distributed with each implementation remain authoritative and should be preserved.

Where an implementation contains code from multiple upstream projects, the individual files may be subject to different licenses. Consult the `LICENSE`, `LICENSES`, `COPYING`, `NOTICE`, README, and source-file headers within the corresponding implementation directory before redistribution or reuse.

## Lattice-based implementations

### ML-DSA

#### `evaluated-implementations/lattice/ml-dsa/itzmeanjan-ml-dsa`

- Upstream: https://github.com/itzmeanjan/ml-dsa
- Project: `itzmeanjan/ml-dsa`
- License: MIT License
- Copyright: Copyright (c) 2024 Anjan Roy
- Upstream license file: `LICENSE`
- The same license and copyright notice apply to the copy under `patched-implementations/fixed-constant-time/itzmeanjan-ml-dsa`.

#### `evaluated-implementations/lattice/ml-dsa/mldsa-native`

- Upstream: https://github.com/pq-code-package/mldsa-native
- Project: `pq-code-package/mldsa-native`
- License: Apache-2.0 OR ISC OR MIT

#### `evaluated-implementations/lattice/ml-dsa/pqcrystals-dilithium`

- Upstream: https://github.com/pq-crystals/dilithium
- Project: `pq-crystals/dilithium`
- License: Public Domain / CC0 or Apache License 2.0
- Upstream license file: `LICENSE`
- Some bundled cryptographic primitives may carry their own notices in source-file headers.

#### `evaluated-implementations/lattice/ml-dsa/masked_dilithium`

- Upstream: https://github.com/fragerar/tches24_masked_Dilithium
- Project: masked Dilithium implementation accompanying *Improved High-Order Masked Generation of Masking Vector and Rejection Sampling in Dilithium*
- License: No explicit top-level license was identified in the public upstream repository.

### FN-DSA / Falcon

#### `evaluated-implementations/lattice/fn-dsa/c-fn-dsa`

- Upstream: https://github.com/pornin/c-fn-dsa
- Project: `pornin/c-fn-dsa`
- License: The Unlicense
- Upstream license file: `LICENSE`

#### `evaluated-implementations/lattice/fn-dsa/masked_FALCON`

- Masked sampler upstream: https://github.com/burak231708/masked_FALCON
- FN-DSA integration base: https://github.com/pornin/c-fn-dsa
- This repository adapts the masked Falcon sampler to C-FN-DSA; the masked upstream repository provides the masked sampler rather than a complete FN-DSA implementation.
- C-FN-DSA portion: The Unlicense.
- Masked Falcon sampler portion: No explicit top-level license was identified in the public upstream repository.

## Hash-based implementations

### SLH-DSA / SPHINCS+

#### `evaluated-implementations/hash-based/slh-dsa/slhdsa-c-main`

- Upstream: https://github.com/pq-code-package/slhdsa-c
- Project: `pq-code-package/slhdsa-c`
- License: Apache-2.0 OR ISC OR MIT
- Upstream license file: `LICENSE`

#### `evaluated-implementations/hash-based/slh-dsa/sphincs-plus-master`

- Upstream: https://github.com/itzmeanjan/sphincs-plus
- Project: `itzmeanjan/sphincs-plus`
- License: BSD 3-Clause License
- Copyright: Copyright (c) 2025 Anjan Roy
- Upstream license file: `LICENSE`

#### `evaluated-implementations/hash-based/slh-dsa/sphincsplus-master`

- Upstream: https://github.com/sphincs/sphincsplus
- Project: official SPHINCS+ reference implementation
- Licensing is file-dependent.
- The upstream project states that included code is available under public-domain/open-source terms including:
  - CC0-1.0
  - 0BSD
  - MIT-0
- Parts of `ref/haraka.c` are under the MIT License.

#### `evaluated-implementations/hash-based/slh-dsa/sidechannel-resistent-main`

- Upstream: https://github.com/sphincs/sidechannel-resistent
- Project: side-channel-resistant SPHINCS+/SLH-DSA implementation
- The project is based on the SPHINCS+ reference code.
- License: (Public-Domain OR CC0-1.0 OR 0BSD OR MIT-0) AND MIT.
- Upstream license file: `LICENSE`

## MPC-in-the-Head implementations

### `evaluated-implementations/mpc-in-the-head/mirath-v2.1.0`

- Upstream project: MIRATH
- Upstream resources: https://pqc-mirath.org/resources.html
- Source: MIRATH submission package v2.1.0.
- License: No explicit top-level license was identified in the public upstream repository.

### `evaluated-implementations/mpc-in-the-head/perk-v2.2.0`

- Upstream project: PERK
- Upstream resources: https://pqc-perk.org/resources.html
- Source: PERK submission package v2.2.0.
- License: Released into the public domain. The bundled notice permits use, modification, and distribution for any purpose, with or without fee and without warranty.
- Upstream license file: `LICENSE` in each parameter-set implementation directory.
- Bundled XKCP code is identified as public-domain code; see https://github.com/XKCP/XKCP/blob/master/LICENSE.
- Bundled `djbsort-20190516` code by Daniel J. Bernstein is released into the public domain; see https://sorting.cr.yp.to/djbsort-20190516/LICENSE.html.
- The bundled `lib/randombytes/rng.c` and `src/PQCgenKAT_sign.c` files contain the NIST software notice. It permits use, copying, modification, and redistribution if the complete notice is kept; it also states that modified works should identify the date and nature of the change and acknowledge NIST as the source.
- The same PERK and third-party notices apply to the copies under `patched-implementations/fixed-constant-time/perk-v2.2.0` and `patched-implementations/compcert-patched/perk`.
- Modified NIST-derived `rng.c` files in the CompCert-patched copy retain the complete NIST notice and carry dated notices describing the removal of Timecop poisoning hooks for CompCert/CompCert-CT evaluation.

### `evaluated-implementations/mpc-in-the-head/ryde_v2.1.0`

- Upstream project: RYDE
- Upstream resources: https://pqc-ryde.org/resources.html
- Source: RYDE submission package v2.1.0.
- License: Apache License 2.0.
- Upstream license file: `LICENSE` in each parameter-set implementation directory.
- The copy under `patched-implementations/fixed-constant-time/ryde_v2.1.0` contains modified `binary_matrix.c` files. Those files carry notices describing the compiler-barrier changes made for this artifact.

### `evaluated-implementations/mpc-in-the-head/mqom-v2.1`

- Upstream project: MQOM
- Upstream: https://github.com/mqom/mqom-v2
- Project resources: https://mqom.org/resources.html
- License: MIT License for MQOM code.
- The upstream project notes that third-party components may be licensed differently.
- Bundled Rijndael/AES code adapted from BearSSL is under the MIT License and retains the copyright notice of Thomas Pornin.
- Bundled Keccak/SHA-3 code originates from XKCP and remains under XKCP's CC0/public-domain terms.

### XKCP code bundled across candidates

- Keccak/SHA-3 code originating from XKCP is bundled in MIRATH, PERK, RYDE, and MQOM.
- XKCP identifies this code as CC0/public domain; preserve any file-level notices and consult https://github.com/XKCP/XKCP/blob/master/LICENSE for the authoritative terms.

## Bundled constant-time analysis toolchain

### `toolchain/ct-tools/valgrind-git`

- Upstream: https://sourceware.org/git/valgrind.git
- Project: Valgrind, including Memcheck.
- License: GNU General Public License, version 3, for the Valgrind distribution; the modified source-file headers permit version 3 or later. Documentation is distributed under the GNU Free Documentation License 1.2. See `COPYING`, `COPYING.DOCS`, `VEX/LICENSE.GPL`, and source-file headers for the authoritative terms and exceptions.
- This source tree includes the KyberSlash variable-latency-instruction patch and its companion `VALGRIND_TRY_OPTS` option-handling patch. Existing code, build, and documentation files changed by those patches carry dated modification notices.
- `none/tests/cmdline1.stdout.exp` and `none/tests/cmdline2.stdout.exp` were also changed by the companion patch. They are listed here rather than annotated internally because they are exact-output test fixtures and adding comments would invalidate the tests.
- Patch-added test files retain the patch's upstream licensing terms.
- Valgrind code remains under GPL-3.0 or GPL-3.0-or-later as indicated by `COPYING` and the applicable file headers; its documentation remains under GFDL 1.2. Neither is covered by the repository-level MIT License.

### `toolchain/ct-tools/compcert`

- Upstream: https://compcert.org/
- Project: CompCert 3.17.
- Copyright: Institut National de Recherche en Informatique et en Automatique (INRIA) and AbsInt Angewandte Informatik GmbH.
- Primary license: INRIA Non-Commercial License Agreement for educational, research, or evaluation use; commercial use requires a separate agreement with AbsInt.
- Section 4 requires redistribution of the software and derivative works under the same terms and conditions.
- Some files are separately available under LGPL or BSD-3-Clause terms. See the bundled `LICENSE` file for the authoritative file-by-file scope.

### `toolchain/ct-tools/compcert-ct`

- Project: constant-time-preserving CompCert by Barthe et al., derived from CompCert 3.4.
- Copyright: Institut National de Recherche en Informatique et en Automatique (INRIA) and AbsInt Angewandte Informatik GmbH.
- Primary license: INRIA Non-Commercial License Agreement for educational, research, or evaluation use; commercial use requires a separate agreement with AbsInt.
- Section 4 requires redistribution of the software and derivative works under the same terms and conditions.
- Some files are separately available under GPL, LGPL, or BSD-3-Clause terms. See the bundled `LICENSE` file for the authoritative file-by-file scope.

### `toolchain/ct-tools/timecop`

- Project: Timecop helper headers used by the candidate constant-time harnesses.
- `src/poison.h` is adapted from Timecop's `poison.h`, which was released into the public domain by its authors.

## Artifact-generated data

- Valgrind/Timecop logs, analysis outputs, and measurements under directories such as `amd64-logs`, `arm64-logs`, `valgrind_logs*`, and `analysis` were generated for this artifact and are original artifact data rather than bundled third-party source code.
- Candidate KAT files and test vectors remain subject to the license or notice of the candidate package that supplies them, including the NIST notices described above where applicable.
