#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>

#include "api.h"
#include "ct_annotations.h"
#include "ct_random.h"

#if defined(SLH_CT_SIGN)
static void fixture_bytes(uint8_t *out, size_t out_len) {
    size_t i;
    for (i = 0; i < out_len; i++) out[i] = (uint8_t)(0xa5u ^ (uint8_t)i);
}
#endif

int main(void) {
    uint8_t seed[CRYPTO_SEEDBYTES];
    uint8_t *pk = malloc(CRYPTO_PUBLICKEYBYTES);
    uint8_t *sk = malloc(CRYPTO_SECRETKEYBYTES);
    int rc = 1;
    if (pk == NULL || sk == NULL) goto out;
#if defined(SLH_CT_KEYGEN)
    (void)slh_ct_randombytes(seed, sizeof seed);
    rc = crypto_sign_seed_keypair(pk, sk, seed);
    SLH_CT_PUBLIC(pk, CRYPTO_PUBLICKEYBYTES);
#elif defined(SLH_CT_SIGN)
    {
        static const uint8_t message[] = "ctgrind masked SPHINCS+ fixture";
        uint8_t *sig = malloc(CRYPTO_BYTES);
        size_t siglen = 0;
        if (sig == NULL) goto out;
        fixture_bytes(seed, sizeof seed);
        if (crypto_sign_seed_keypair(pk, sk, seed) != 0) {
            free(sig);
            goto out;
        }
        SLH_CT_SECRET(sk, CRYPTO_SECRETKEYBYTES);
        rc = crypto_sign_signature(sig, &siglen, message,
                                   sizeof message - 1, sk);
        SLH_CT_PUBLIC(sig, siglen);
        free(sig);
    }
#else
#error "define SLH_CT_KEYGEN or SLH_CT_SIGN"
#endif
out:
    free(sk);
    free(pk);
    return rc != 0;
}
