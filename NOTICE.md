# NOTICE

This repository contains the scripts, patches, documentation, and results for
the *Lost in Compilation* artifact. The implementations and tools used by the
artifact are obtained from their upstream repositories or release packages by
`prepare_sources.py`.

The repository-level MIT License covers the artifact author's original
contributions, including original additions in patch files. It does not
relicense upstream source reproduced in patch context or the source trees to
which the patches are applied. The license files and source headers supplied by
each upstream project are authoritative.

- The fixed RYDE patch adds dated change notices to all 18 modified
  `binary_matrix.c` files.
- The CompCert PERK patch retains the NIST notice and adds dated change notices
  to all 18 modified `rng.c` files.
- The Valgrind working tree is reconstructed from its pinned submodule, the
  official 2024 KyberSlash patch, and the local build-compatibility patches. It
  remains under Valgrind's upstream terms.
- `toolchain/ct-tools/timecop/src/poison.h` is inspired by Timecop.
- Logs, analysis outputs, and measurements under `results/` were generated for
  this artifact.
