CCOMP=../../ccomp -L../../runtime
PROGS=bear_aes_ct curve25519-donna salsa20x snowx tea mbedtls_sha256 nacl_sha256

all: $(PROGS)

$(CCOMP)__bear_aes_ct: bear_aes_ct.c
	$(CCOMP) -I BearSSL_test/ $< -o $<

bear_des_ct: bear_des_ct.c
	$(CCOMP) -I BearSSL_test/ $< -o $@

bear_sha1: bear_sha1.c
	$(CCOMP) -I BearSSL_test/ $< -o $@

bear_sha256: bear_sha256.c
	$(CCOMP) -I BearSSL_test/ $< -o $@

curve25519-donna: curve25519-donna.c
	$(CCOMP) $< -o $@

mbedtls_sha1: mbedtls_sha1.c
	$(CCOMP) -I mbedtls/ $< -o $@

mbedtls_sha256: mbedtls_sha256.c
	$(CCOMP) -I mbedtls/ $< -o $@

mbedtls_sha512: mbedtls_sha512.c
	$(CCOMP) -I mbedtls/ $< -o $@

nacl_chacha20: nacl_chacha20.c
	$(CCOMP) -I libsodium/ -I libsodium/chacha20 $< -o $@

nacl_sha256: nacl_sha256.c
	$(CCOMP) -I libsodium/ -I libsodium/sha256 $< -o $@

nacl_sha512: nacl_sha512.c
	$(CCOMP) -I libsodium/ -I libsodium/sha512 $< -o $@

salsa20x: salsa20/salsa20.c
	$(CCOMP) -I salsa20/ $< -o $@

snowx: snow/snow-2.0.c
	$(CCOMP) -I snow/ $< -o $@

tea: tea.c
	$(CCOMP) $< -o $@

clean:
	$(RM) $(PROGS)
