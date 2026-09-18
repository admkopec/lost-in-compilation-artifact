#include <stddef.h>
#include <stdint.h>

#include "poison.h"
#include "params.h"
#include "sign.h"

int main(void) {
  static const uint8_t message[] =
      "ct-grind checks signing with a secret key and secret signing randomness";
  uint8_t pk[CRYPTO_PUBLICKEYBYTES];
  uint8_t sk[CRYPTO_SECRETKEYBYTES];
  uint8_t sig[CRYPTO_BYTES];
  size_t siglen = 0;
  int rc;

  rc = crypto_sign_keypair(pk, sk);
  if(rc != 0)
    return rc;

  poison(sk, sizeof(sk));
  rc = crypto_sign_signature(sig, &siglen, message, sizeof(message) - 1,
                             NULL, 0, sk);
  unpoison(sk, sizeof(sk));

  return rc;
}
