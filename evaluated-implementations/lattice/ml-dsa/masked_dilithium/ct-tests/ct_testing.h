#ifndef MASKED_DILITHIUM_CT_TESTING_H
#define MASKED_DILITHIUM_CT_TESTING_H

#include <stddef.h>

#ifdef MASKED_DILITHIUM_CT_TESTING
#include "poison.h"

#define MASKED_DILITHIUM_CT_SECRET(ptr, len) poison((ptr), (len))
#define MASKED_DILITHIUM_CT_DECLASSIFY(ptr, len) unpoison((ptr), (len))
#else
#define MASKED_DILITHIUM_CT_SECRET(ptr, len) \
  do {                                       \
    (void)(ptr);                             \
    (void)(len);                             \
  } while(0)
#define MASKED_DILITHIUM_CT_DECLASSIFY(ptr, len) \
  do {                                           \
    (void)(ptr);                                 \
    (void)(len);                                 \
  } while(0)
#endif

/*
 * Key/nonce noninterference profile: the RNG still returns poisoned data, but
 * consumers use this marker when a word is solely an independent sharing,
 * refreshing, blinding, or ISW mask.
 */
#define MASKED_DILITHIUM_CT_INDEPENDENT_MASK(ptr, len) \
  MASKED_DILITHIUM_CT_DECLASSIFY((ptr), (len))

static inline int masked_dilithium_ct_declassify_value(int value) {
  MASKED_DILITHIUM_CT_DECLASSIFY(&value, sizeof(value));
  return value;
}

#endif
