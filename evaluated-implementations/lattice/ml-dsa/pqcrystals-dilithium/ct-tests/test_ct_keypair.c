#include <stdint.h>

#include "params.h"
#include "sign.h"

int main(void) {
  uint8_t pk[CRYPTO_PUBLICKEYBYTES];
  uint8_t sk[CRYPTO_SECRETKEYBYTES];

  return crypto_sign_keypair(pk, sk);
}
