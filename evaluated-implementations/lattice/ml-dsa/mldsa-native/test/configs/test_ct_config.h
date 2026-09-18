/*
 * Copyright (c) The mldsa-native project authors
 * SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
 */

#ifndef TEST_CT_CONFIG_H
#define TEST_CT_CONFIG_H

#include "mldsa_native_config.h"

#define MLD_CONFIG_CUSTOM_RANDOMBYTES
#if !defined(__ASSEMBLER__)
#include <stddef.h>
#include <stdint.h>

#include "poison.h"

/*
 * toolchain_randombytes.h provides a non-static function definition.  The
 * ct-test entry point includes it once; library translation units only need
 * the declaration below.
 */
void ct_randombytes(uint8_t *ptr, size_t len);

static inline int mld_randombytes(uint8_t *ptr, size_t len)
{
  (void)ct_randombytes(ptr, len);
  poison(ptr, len);
  return 0;
}
#endif /* !__ASSEMBLER__ */

#endif /* !TEST_CT_CONFIG_H */
