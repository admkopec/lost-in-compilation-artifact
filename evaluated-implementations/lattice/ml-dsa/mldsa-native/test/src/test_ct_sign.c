/*
 * Copyright (c) The mldsa-native project authors
 * SPDX-License-Identifier: Apache-2.0 OR ISC OR MIT
 */

#include <stddef.h>
#include <stdint.h>

#include "mldsa_native.h"
#include "poison.h"
#include "test_namespace.h"
#include "toolchain_randombytes.h"

#define TIMECOP_NUMBER_OF_EXECUTION 1
#define MAX_MESSAGE_LENGTH 3300

int main(void)
{
  uint8_t pk[MLDSA_PK_BYTES];
  uint8_t sk[MLDSA_SK_BYTES];
  uint8_t sig[MLDSA_SIG_BYTES];
  uint8_t msg[MAX_MESSAGE_LENGTH];
  unsigned int i;

  for (i = 0; i < TIMECOP_NUMBER_OF_EXECUTION; i++)
  {
    size_t mlen = 33 * ((size_t)i + 1);

    if (mld_sign_keypair(pk, sk) != 0)
    {
      return 1;
    }

    (void)ct_randombytes(msg, mlen);

    poison(sk, sizeof(sk));
    if (mld_sign_signature(sig, msg, mlen, NULL, 0, sk) != 0)
    {
      unpoison(sk, sizeof(sk));
      return 1;
    }
    unpoison(sk, sizeof(sk));
  }

  return 0;
}
