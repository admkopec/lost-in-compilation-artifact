CCOMP=../../CompCert-3.4/ccomp -L../../CompCert-3.4/runtime
PROGS=curve25519-donna tea bear_des_ct bear_sha1 bear_sha256 salsa20 snow-2.0 mbedtls_sha1 mbedtls_sha256 mbedtls_sha512 nacl_chacha20 nacl_sha256 nacl_sha512
DIR=../../test

all: $(PROGS)

curve25519-donna: $(DIR)/curve25519-donna-test.c
	$(CCOMP) $< -o $@

tea: $(DIR)/tea-test.c
	$(CCOMP) $< -o $@

bear_aes_ct: $(DIR)/bear_aes_ct-test.c
	$(CCOMP) -I $(DIR)/BearSSL_test/ $< -o $<

bear_des_ct: $(DIR)/bear_des_ct-test.c
	$(CCOMP) -I $(DIR)/BearSSL_test/ $< -o $@

bear_sha1: $(DIR)/bear_sha1-test.c
	$(CCOMP) -I $(DIR)/BearSSL_test/ $< -o $@

bear_sha256: $(DIR)/bear_sha256-test.c
	$(CCOMP) -I $(DIR)/BearSSL_test/ $< -o $@

salsa20: $(DIR)/salsa20/salsa20-test.c
	$(CCOMP) -I $(DIR)/salsa20/ $< -o $@

snow-2.0: $(DIR)/snow/snow-2.0-test.c
	$(CCOMP) -I $(DIR)/snow/ $< -o $@

mbedtls_sha1: $(DIR)/mbedtls_sha1-test.c
	$(CCOMP) -I $(DIR)/mbedtls/ $< -o $@

mbedtls_sha256: $(DIR)/mbedtls_sha256-test.c
	$(CCOMP) -I $(DIR)/mbedtls/ $< -o $@

mbedtls_sha512: $(DIR)/mbedtls_sha512-test.c
	$(CCOMP) -I $(DIR)/mbedtls/ $< -o $@

nacl_chacha20: $(DIR)/nacl_chacha20-test.c
	$(CCOMP) -I $(DIR)/libsodium/ -I $(DIR)/libsodium/chacha20 $< -o $@

nacl_sha256: $(DIR)/nacl_sha256-test.c
	$(CCOMP) -I $(DIR)/libsodium/ -I $(DIR)/libsodium/sha256 $< -o $@

nacl_sha512: $(DIR)/nacl_sha512-test.c
	$(CCOMP) -I $(DIR)/libsodium/ -I $(DIR)/libsodium/sha512 $< -o $@


clean:
	$(RM) $(PROGS)
