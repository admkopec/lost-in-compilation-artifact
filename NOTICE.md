# NOTICE

This repository contains third-party post-quantum signature implementations used for evaluation and experimentation.

The implementations listed below remain the work of their respective authors, submitters, and maintainers. This file is provided as an attribution and license index only. The original license files, copyright notices, source-file headers, and other notices distributed with each implementation remain authoritative and should be preserved.

Where an implementation contains code from multiple upstream projects, the individual files may be subject to different licenses. Consult the `LICENSE`, `LICENSES`, `COPYING`, `NOTICE`, README, and source-file headers within the corresponding implementation directory before redistribution or reuse.

## Lattice-based implementations

### ML-DSA

#### `evaluated-implementations/lattice/ml-dsa/itzmeanjan-ml-dsa`

- Upstream: https://github.com/itzmeanjan/ml-dsa
- Project: `itzmeanjan/ml-dsa`
- License: MIT License
- Upstream license file: `LICENSE`

#### `evaluated-implementations/lattice/ml-dsa/mldsa-native`

- Upstream: https://github.com/pq-code-package/mldsa-native
- Project: `pq-code-package/mldsa-native`
- License: Apache-2.0 OR ISC OR MIT
- SPDX expression used by the upstream project: `Apache-2.0 OR ISC OR MIT`

#### `evaluated-implementations/lattice/ml-dsa/pqcrystals-dilithium`

- Upstream: https://github.com/pq-crystals/dilithium
- Project: `pq-crystals/dilithium`
- License: Public Domain / CC0 or Apache License 2.0
- Upstream license file: `LICENSE`
- Some bundled cryptographic primitives may carry their own notices in source-file headers.

#### `evaluated-implementations/lattice/ml-dsa/masked-dilithium`

- Upstream: https://github.com/fragerar/tches24_masked_Dilithium
- Project: masked Dilithium implementation accompanying *Improved High-Order Masked Generation of Masking Vector and Rejection Sampling in Dilithium*
- License: No explicit top-level license was identified in the public upstream repository.

### FN-DSA / Falcon

#### `evaluated-implementations/lattice/fn-dsa/c-fn-dsa`

- Upstream: https://github.com/pornin/c-fn-dsa
- Project: `pornin/c-fn-dsa`
- License: The Unlicense
- Upstream license file: `LICENSE`

#### `evaluated-implementations/lattice/fn-dsa/masked-falcon`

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
- License: MIT OR Apache-2.0
- Upstream license file: `LICENSE`

#### `evaluated-implementations/hash-based/slh-dsa/sphincs-plus-master`

- Upstream: https://github.com/itzmeanjan/sphincs-plus
- Project: `itzmeanjan/sphincs-plus`
- License: BSD 3-Clause License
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
- License: No explicit top-level license was identified in the public upstream repository. 

### `evaluated-implementations/mpc-in-the-head/ryde-v2.1.0`

- Upstream project: RYDE
- Upstream resources: https://pqc-ryde.org/resources.html
- Source: RYDE submission package v2.1.0.
- License: No explicit top-level license was identified in the public upstream repository.

### `evaluated-implementations/mpc-in-the-head/mqom-v2.1`

- Upstream project: MQOM
- Upstream: https://github.com/mqom/mqom-v2
- Project resources: https://mqom.org/resources.html
- License: MIT License for MQOM code.
- The upstream project notes that third-party components may be licensed differently.
- In particular, bundled code originating from projects such as XKCP and BearSSL remains subject to the license notices in the corresponding files.