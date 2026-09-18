#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>

#include "slh_dsa.h"
#include "slh_param.h"
#include "ct_annotations.h"
#include "ct_random.h"

#ifndef SLH_CT_PARAM
#define SLH_CT_PARAM slh_dsa_shake_128f
#endif

#if defined(SLH_CT_SIGN)
static int fixture_randombytes(uint8_t *out, size_t out_len) {
    size_t i;
    for (i = 0; i < out_len; i++) out[i] = (uint8_t)(0xa5u ^ (uint8_t)i);
    return 1;
}
#endif

int main(void) {
    const slh_param_t *prm = &SLH_CT_PARAM;
    const size_t sk_sz = slh_sk_sz(prm);
    const size_t pk_sz = slh_pk_sz(prm);
    uint8_t *sk = malloc(sk_sz);
    uint8_t *pk = malloc(pk_sz);
    int rc = 1;

    if (sk == NULL || pk == NULL) goto out;
#if defined(SLH_CT_KEYGEN)
    rc = slh_keygen(sk, pk, slh_ct_randombytes, prm);
    SLH_CT_PUBLIC(pk, pk_sz);
#elif defined(SLH_CT_SIGN)
    {
        static const uint8_t message[] = "ctgrind SLH-DSA fixture";
        const size_t sig_sz = slh_sig_sz(prm);
        uint8_t addrnd[32];
        uint8_t *sig = malloc(sig_sz);
        size_t got;
        if (sig == NULL || sk_sz / 4 > sizeof addrnd) goto out;
        if (slh_keygen(sk, pk, fixture_randombytes, prm) != 0) {
            free(sig);
            goto out;
        }
        (void)slh_ct_randombytes(addrnd, sk_sz / 4);
        SLH_CT_SECRET(sk, sk_sz);
        got = slh_sign(sig, message, sizeof message - 1, NULL, 0,
                       sk, addrnd, prm);
        rc = got != sig_sz;
        SLH_CT_PUBLIC(sig, got);
        free(sig);
    }
#else
#error "define SLH_CT_KEYGEN or SLH_CT_SIGN"
#endif
out:
    free(pk);
    free(sk);
    return rc;
}
