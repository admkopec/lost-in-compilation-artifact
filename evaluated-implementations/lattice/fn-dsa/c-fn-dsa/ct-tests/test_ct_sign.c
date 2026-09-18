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
	static const uint8_t message[] = "FN-DSA constant-time signing test";
	int logn = parse_logn(argc, argv);
	if (logn == 0) {
		fprintf(stderr, "usage: %s [9|10]\n", argv[0]);
		return 2;
	}

	size_t n = (size_t)1 << logn;
	size_t sk_len = FNDSA_SIGN_KEY_SIZE(logn);
	size_t vk_len = FNDSA_VRFY_KEY_SIZE(logn);
	size_t sig_len = FNDSA_SIGNATURE_SIZE(logn);
	size_t ktmp_len = 22 * n + 31;
	size_t stmp_len = 59 * n + 31;
	uint8_t key_seed[32];
	uint8_t sign_seed[40];
	uint8_t *sk = malloc(sk_len);
	uint8_t *vk = malloc(vk_len);
	uint8_t *sig = malloc(sig_len);
	uint8_t *tmp = malloc(stmp_len);
	if (sk == NULL || vk == NULL || sig == NULL || tmp == NULL) {
		return 2;
	}
	for (size_t i = 0; i < sizeof key_seed; i ++) {
		key_seed[i] = (uint8_t)(0x39u + 29u * i);
	}
	for (size_t i = 0; i < sizeof sign_seed; i ++) {
		sign_seed[i] = (uint8_t)(0xC3u + 11u * i);
	}

	/* Fixture setup is public; only the operation under test is poisoned. */
	if (!fndsa_keygen_seeded_temp(logn, key_seed, sizeof key_seed,
			sk, vk, tmp, ktmp_len)) {
		fprintf(stderr, "fixture keygen failed\n");
		return 1;
	}

	CT_SECRET(sk, sk_len);
	/* sign_wrapper declassifies only the public tag and tr=H(PK) tail. */
	CT_SECRET(sign_seed, sizeof sign_seed);

	size_t actual = fndsa_sign_seeded_temp(sk, sk_len,
		NULL, 0, FNDSA_HASH_ID_RAW, message, sizeof message - 1,
		sign_seed, sizeof sign_seed, sig, sig_len, tmp, stmp_len);

	/* The completed signature and returned length are public outputs. */
	CT_PUBLIC(&actual, sizeof actual);
	if (actual != sig_len) {
		fprintf(stderr, "sign failed for logn=%d (got %zu, want %zu)\n",
			logn, actual, sig_len);
		return 1;
	}
	CT_PUBLIC(sig, actual);
	volatile uint8_t sink = sig[0] ^ sig[actual - 1];
	printf("sign logn=%d bytes=%zu public-check=%u\n",
		logn, actual, (unsigned)sink);

	free(tmp);
	free(sig);
	free(vk);
	free(sk);
	return 0;
}
