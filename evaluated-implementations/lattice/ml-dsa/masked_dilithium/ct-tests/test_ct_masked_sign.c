#include <stddef.h>
#include <stdint.h>

#include "ct_testing.h"
#include "masked_sign.h"
#include "masking_interface.h"
#include "packing.h"
#include "params.h"
#include "sign.h"

int main(void) {
  static const uint8_t message[] =
      "ct-grind checks masked signing with secret key material and randomness";
  uint8_t pk[CRYPTO_PUBLICKEYBYTES];
  uint8_t sk[CRYPTO_SECRETKEYBYTES];
  uint8_t sig[CRYPTO_BYTES];
  uint8_t seedbuf[2 * SEEDBYTES + 3 * CRHBYTES];
  uint8_t masked_key[SEEDBYTES * N_SHARES];
  uint8_t *rho = seedbuf;
  uint8_t *tr = rho + SEEDBYTES;
  uint8_t *key = tr + CRHBYTES;
  masked_polyvecl ms1;
  masked_polyveck ms2;
  polyvecl s1;
  polyveck s2;
  polyveck t0;
  size_t siglen = 0;
  int rc;

  rc = crypto_sign_keypair(pk, sk);
  if(rc != 0)
    return rc;

  /*
   * Keep the complete encoded secret key secret at the harness boundary.
   * masked_crypto_sign_signature declassifies only rho and tr after unpacking.
   */
  MASKED_DILITHIUM_CT_SECRET(sk, sizeof(sk));
  unpack_sk(rho, tr, key, &t0, &s1, &s2, sk);
  mask_bitstring(masked_key, key, SEEDBYTES);
  mask_polyvecl(&ms1, &s1);
  mask_polyveck(&ms2, &s2);

  (void)masked_crypto_sign_signature(sig, &siglen, message,
                                     sizeof(message) - 1, seedbuf, &ms1,
                                     &ms2, &t0, masked_key);

  MASKED_DILITHIUM_CT_DECLASSIFY(sk, sizeof(sk));
  (void)pk;
  return siglen == CRYPTO_BYTES ? 0 : 1;
}
