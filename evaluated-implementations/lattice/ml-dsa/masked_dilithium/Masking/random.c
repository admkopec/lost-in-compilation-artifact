#include "random.h"
#include "../ct-tests/ct_testing.h"

#if RNG_MODE == 1
static unsigned x=123456789, y=362436069, z=521288629;
#endif


uint32_t rand32(){
  uint32_t result;

#ifdef COUNT
  count_rand++;
#endif


#if RNG_MODE == 1
  unsigned t;

  x ^= x << 16;
  x ^= x >> 5;
  x ^= x << 1;

  t = x;
  x = y;
  y = z;
  z = t ^ x ^ y; 
  result = z;
#elif RNG_MODE == 2
  result = rand();
#elif RNG_MODE == 0
  result = 0;
#endif

  MASKED_DILITHIUM_CT_SECRET(&result, sizeof(result));
  return result;
}

uint16_t rand16(){
  return (uint16_t)rand32()&(0xFFFF);
}

uint64_t rand64(){

  return ((uint64_t)rand32() << 32) + (uint64_t)rand32();
}
