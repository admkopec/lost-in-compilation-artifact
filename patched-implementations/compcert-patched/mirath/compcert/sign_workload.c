/*
 * Deterministic MIRATH signing workload shared by every compiler variant.
 *
 * Only the crypto_sign calls are timed. Key generation, DRBG setup, warm-up,
 * verification, and result reporting stay outside the measured interval.
 */
#define _POSIX_C_SOURCE 200809L

#include <errno.h>
#include <inttypes.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#include "api.h"
#include "rng.h"

#define MESSAGE_LENGTH 64U
#define SEED_LENGTH 48U

static int parse_count(const char *text, uint64_t *value) {
    char *end = NULL;
    unsigned long long parsed;

    errno = 0;
    parsed = strtoull(text, &end, 10);
    if (errno != 0 || end == text || *end != '\0') {
        return -1;
    }
    *value = (uint64_t)parsed;
    return 0;
}

static void make_seed(unsigned char seed[SEED_LENGTH], uint64_t sample,
                      unsigned char domain) {
    size_t i;

    for (i = 0; i < SEED_LENGTH; ++i) {
        uint64_t shift = (uint64_t)(i & 7U) * 8U;
        seed[i] = (unsigned char)(domain ^ (unsigned char)(17U * i) ^
                                  (unsigned char)(sample >> shift));
    }
}

static uint64_t monotonic_ns(void) {
    struct timespec now;
#ifdef CLOCK_MONOTONIC_RAW
    const clockid_t clock_id = CLOCK_MONOTONIC_RAW;
#else
    const clockid_t clock_id = CLOCK_MONOTONIC;
#endif

    if (clock_gettime(clock_id, &now) != 0) {
        perror("clock_gettime");
        exit(2);
    }
    return (uint64_t)now.tv_sec * UINT64_C(1000000000) +
           (uint64_t)now.tv_nsec;
}

static uint64_t fnv1a64(const unsigned char *data, size_t length) {
    uint64_t hash = UINT64_C(14695981039346656037);
    size_t i;

    for (i = 0; i < length; ++i) {
        hash ^= data[i];
        hash *= UINT64_C(1099511628211);
    }
    return hash;
}

int main(int argc, char **argv) {
    unsigned char message[MESSAGE_LENGTH];
    unsigned char opened[MESSAGE_LENGTH];
    unsigned char public_key[CRYPTO_PUBLICKEYBYTES];
    unsigned char secret_key[CRYPTO_SECRETKEYBYTES];
    unsigned char signed_message[CRYPTO_BYTES + MESSAGE_LENGTH];
    unsigned char seed[SEED_LENGTH];
    unsigned long long opened_length = 0;
    unsigned long long signed_length = 0;
    uint64_t warmup_count;
    uint64_t iteration_count;
    uint64_t sample;
    uint64_t start;
    uint64_t elapsed;
    uint64_t i;
    uint64_t signature_hash;
    int sign_status = 0;

    if (argc != 4 || parse_count(argv[1], &warmup_count) != 0 ||
        parse_count(argv[2], &iteration_count) != 0 ||
        parse_count(argv[3], &sample) != 0 || iteration_count == 0) {
        fprintf(stderr, "usage: %s WARMUPS ITERATIONS SAMPLE_ID\n", argv[0]);
        return 2;
    }

    for (i = 0; i < MESSAGE_LENGTH; ++i) {
        message[i] = (unsigned char)(0xA5U ^ (unsigned char)(29U * i) ^
                                     (unsigned char)(sample >> ((i & 7U) * 8U)));
    }

    make_seed(seed, sample, 0x11U);
    randombytes_init(seed, NULL, 256);
    if (crypto_sign_keypair(public_key, secret_key) != 0) {
        fputs("crypto_sign_keypair failed\n", stderr);
        return 3;
    }

    make_seed(seed, sample, 0x22U);
    randombytes_init(seed, NULL, 256);
    for (i = 0; i < warmup_count; ++i) {
        if (crypto_sign(signed_message, &signed_length, message, MESSAGE_LENGTH,
                        secret_key) != 0) {
            fputs("warm-up crypto_sign failed\n", stderr);
            return 4;
        }
    }

    /* Every implementation times the same DRBG stream after warm-up. */
    make_seed(seed, sample, 0x33U);
    randombytes_init(seed, NULL, 256);
    start = monotonic_ns();
    for (i = 0; i < iteration_count; ++i) {
        sign_status |= crypto_sign(signed_message, &signed_length, message,
                                   MESSAGE_LENGTH, secret_key);
    }
    elapsed = monotonic_ns() - start;

    if (sign_status != 0) {
        fputs("timed crypto_sign failed\n", stderr);
        return 5;
    }
    if (crypto_sign_open(opened, &opened_length, signed_message, signed_length,
                         public_key) != 0 || opened_length != MESSAGE_LENGTH ||
        memcmp(opened, message, MESSAGE_LENGTH) != 0) {
        fputs("post-benchmark verification failed\n", stderr);
        return 6;
    }

    signature_hash = fnv1a64(signed_message, (size_t)signed_length);
    printf("{\"sample\":%" PRIu64 ",\"iterations\":%" PRIu64
           ",\"elapsed_ns\":%" PRIu64 ",\"ns_per_sign\":%.3f"
           ",\"signature_hash\":\"%016" PRIx64 "\"}\n",
           sample, iteration_count, elapsed,
           (double)elapsed / (double)iteration_count, signature_hash);
    return 0;
}
