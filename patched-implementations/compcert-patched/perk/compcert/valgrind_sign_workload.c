/* Valgrind/Memcheck constant-time harness for PERK signing. */

#include <stddef.h>
#include <stdint.h>
#include <stdio.h>

#include <valgrind/memcheck.h>
#include <valgrind/valgrind.h>

#include "api.h"
#include "rng.h"

#define MESSAGE_LENGTH 33U
#define SEED_LENGTH 48U
#define PRIVATE_KEY_PREFIX_LENGTH \
    (CRYPTO_SECRETKEYBYTES - CRYPTO_PUBLICKEYBYTES)

static void make_seed(unsigned char seed[SEED_LENGTH], unsigned char domain) {
    size_t i;

    for (i = 0; i < SEED_LENGTH; ++i) {
        seed[i] = (unsigned char)(domain ^ (unsigned char)(17U * i));
    }
}

int main(void) {
    unsigned char message[MESSAGE_LENGTH];
    unsigned char public_key[CRYPTO_PUBLICKEYBYTES];
    unsigned char secret_key[CRYPTO_SECRETKEYBYTES];
    unsigned char signed_message[CRYPTO_BYTES + MESSAGE_LENGTH];
    unsigned char seed[SEED_LENGTH];
    size_t signed_length = 0;
    size_t i;
    int status;

    if (!RUNNING_ON_VALGRIND) {
        fputs("run this binary under Valgrind/Memcheck\n", stderr);
        return 77;
    }

    for (i = 0; i < MESSAGE_LENGTH; ++i) {
        message[i] = (unsigned char)(0xA5U ^ (unsigned char)(29U * i));
    }

    make_seed(seed, 0x11U);
    randombytes_init(seed, NULL, 256);
    if (crypto_sign_keypair(public_key, secret_key) != 0) {
        fputs("crypto_sign_keypair failed\n", stderr);
        return 2;
    }

    /* Keep signing randomness defined: this run tracks key dependence only. */
    make_seed(seed, 0x22U);
    randombytes_init(seed, NULL, 256);

    /* PERK appends the public key to the private-key encoding. */
    VALGRIND_MAKE_MEM_UNDEFINED(secret_key, PRIVATE_KEY_PREFIX_LENGTH);
    status = crypto_sign(signed_message, &signed_length, message,
                         MESSAGE_LENGTH, secret_key);
    VALGRIND_MAKE_MEM_DEFINED(secret_key, PRIVATE_KEY_PREFIX_LENGTH);

    /* Declassify outputs before the harness itself branches or reports. */
    VALGRIND_MAKE_MEM_DEFINED(&status, sizeof(status));
    VALGRIND_MAKE_MEM_DEFINED(&signed_length, sizeof(signed_length));
    VALGRIND_MAKE_MEM_DEFINED(signed_message, sizeof(signed_message));

    if (status != 0) {
        fputs("crypto_sign failed\n", stderr);
        return 3;
    }
    puts("valgrind-sign-ok");
    return 0;
}
