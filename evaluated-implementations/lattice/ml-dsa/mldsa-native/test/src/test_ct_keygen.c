/*
 * Copyright (c) The mldsa-native project authors
 * SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
 */

#include <stdint.h>

#include "mldsa_native.h"
#include "test_namespace.h"
#include "toolchain_randombytes.h"

int main(void)
{
  uint8_t pk[MLDSA_PK_BYTES];
  uint8_t sk[MLDSA_SK_BYTES];

  return mld_sign_keypair(pk, sk) == 0 ? 0 : 1;
}
