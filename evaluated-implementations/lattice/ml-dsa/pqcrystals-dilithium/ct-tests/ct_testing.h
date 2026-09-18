#ifndef DILITHIUM_CT_TESTING_H
#define DILITHIUM_CT_TESTING_H

#include <stddef.h>

#ifdef DILITHIUM_CT_TESTING
#include "poison.h"

#define DILITHIUM_CT_SECRET(ptr, len) poison((ptr), (len))
#define DILITHIUM_CT_DECLASSIFY(ptr, len) unpoison((ptr), (len))
#else
#define DILITHIUM_CT_SECRET(ptr, len) \
  do {                                \
    (void)(ptr);                      \
    (void)(len);                      \
  } while(0)
#define DILITHIUM_CT_DECLASSIFY(ptr, len) \
  do {                                    \
    (void)(ptr);                          \
    (void)(len);                          \
  } while(0)
#endif

static inline int dilithium_ct_declassify_value(int value) {
  DILITHIUM_CT_DECLASSIFY(&value, sizeof(value));
  return value;
}

#endif
