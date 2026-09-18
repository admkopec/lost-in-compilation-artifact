#include "ct_random.hpp"
#include "ct_annotations.h"

static std::uint64_t ct_rng_state = UINT64_C(0x6a09e667f3bcc909);

void slh_ct_randombytes(std::uint8_t *out, std::size_t out_len) {
  for (std::size_t i = 0; i < out_len; i++) {
    ct_rng_state ^= ct_rng_state << 13;
    ct_rng_state ^= ct_rng_state >> 7;
    ct_rng_state ^= ct_rng_state << 17;
    out[i] = static_cast<std::uint8_t>(ct_rng_state);
  }
  SLH_CT_SECRET(out, out_len);
}
