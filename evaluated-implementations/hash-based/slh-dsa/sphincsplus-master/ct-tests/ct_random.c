#include "ct_random.h"
#include "ct_annotations.h"

static uint64_t ct_rng_state = UINT64_C(0x6a09e667f3bcc909);

int slh_ct_randombytes(uint8_t *out, size_t out_len) {
    size_t i;
    for (i = 0; i < out_len; i++) {
        ct_rng_state ^= ct_rng_state << 13;
        ct_rng_state ^= ct_rng_state >> 7;
        ct_rng_state ^= ct_rng_state << 17;
        out[i] = (uint8_t)ct_rng_state;
    }
    /* Repeatable test entropy is still secret for information-flow checks. */
    SLH_CT_SECRET(out, out_len);
    return 1;
}

int slh_ct_randombytes_void(void *out, size_t out_len) {
    return slh_ct_randombytes((uint8_t *)out, out_len);
}

