#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "fndsa.h"
#include "ct_annotations.h"

static int
parse_logn(int argc, char **argv)
{
	int logn = argc > 1 ? atoi(argv[1]) : FNDSA_LOGN_512;
	return (logn == FNDSA_LOGN_512 || logn == FNDSA_LOGN_1024) ? logn : 0;
}

int
main(int argc, char **argv)
{
	int logn = parse_logn(argc, argv);
	if (logn == 0) {
		fprintf(stderr, "usage: %s [9|10]\n", argv[0]);
		return 2;
	}

	size_t n = (size_t)1 << logn;
	size_t sk_len = FNDSA_SIGN_KEY_SIZE(logn);
	size_t vk_len = FNDSA_VRFY_KEY_SIZE(logn);
	size_t tmp_len = 22 * n + 31;
	uint8_t seed[32];
	uint8_t *sk = malloc(sk_len);
	uint8_t *vk = malloc(vk_len);
	uint8_t *tmp = malloc(tmp_len);
	if (sk == NULL || vk == NULL || tmp == NULL) {
		return 2;
	}
	for (size_t i = 0; i < sizeof seed; i ++) {
		seed[i] = (uint8_t)(0xA5u + 17u * i);
	}

	/* FIPS 206 key-generation entropy is secret input. */
	CT_SECRET(seed, sizeof seed);
	int ok = fndsa_keygen_seeded_temp(logn, seed, sizeof seed,
		sk, vk, tmp, tmp_len);

	/* API status and the verifying key are public outputs. */
	CT_PUBLIC(&ok, sizeof ok);
	CT_PUBLIC(vk, vk_len);
	if (!ok) {
		fprintf(stderr, "keygen failed for logn=%d\n", logn);
		return 1;
	}
	volatile uint8_t sink = vk[0] ^ vk[vk_len - 1];
	printf("keygen logn=%d ok=%d public-check=%u\n",
		logn, ok, (unsigned)sink);

	free(tmp);
	free(vk);
	free(sk);
	return 0;
}
