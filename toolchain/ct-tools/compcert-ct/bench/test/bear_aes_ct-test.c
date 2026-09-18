#include <stdlib.h>
#include "bearssl.h"
#include "inner.h"
#include "aes_ct_enc.c"
#include "aes_ct_dec.c"
#include "aes_ct_cbcenc.c"
#include "aes_ct_cbcdec.c"
#include "aes_ct.c"

#define printf(...)
#define fflush(...)
#define fprintf(...)
#define exit(...)

void *memset(void *s, int c, size_t n)
{
  unsigned char* p=s;
  while(n--)
    *p++ = (unsigned char)c;
  return s;
}

void *memcpy(void *dest, void const *src, size_t n)
{
  // Typecast src and dest addresses to (char *)
  unsigned char *csrc = (unsigned char *)src;
  unsigned char *cdest = (unsigned char *)dest;

  // Copy contents of src[] to dest[]
  for (int i=0; i<n; i++)
    cdest[i] = csrc[i];

  return dest;
}

static size_t
hextobin(unsigned char *dst, const char *src)
{
	size_t num;
	unsigned acc;
	int z;

	num = 0;
	z = 0;
	acc = 0;
	while (*src != 0) {
		int c = *src ++;
		if (c >= '0' && c <= '9') {
			c -= '0';
		} else if (c >= 'A' && c <= 'F') {
			c -= ('A' - 10);
		} else if (c >= 'a' && c <= 'f') {
			c -= ('a' - 10);
		} else {
			continue;
		}
		if (z) {
			*dst ++ = (acc << 4) + c;
			num ++;
		} else {
			acc = c;
		}
		z = !z;
	}
	return num;
}

static const char* KAT_AES_key = "000102030405060708090a0b0c0d0e0f";
static const char* KAT_AES_plain = "00112233445566778899aabbccddeeff";
static const char* KAT_AES_cipher =	"69c4e0d86a7b0430d8cdb78070b4c55a";

static void
test_AES_generic(char *name,
	const br_block_cbcenc_class *ve,
	const br_block_cbcdec_class *vd,
	const br_block_ctr_class *vc,
	int with_MC, int with_CBC)
{
	size_t u;

  unsigned char key[32];
  unsigned char plain[16];
  unsigned char cipher[16];
  unsigned char buf[16];
  unsigned char iv[16];
  size_t key_len;
  br_aes_gen_cbcenc_keys v_ec;
  br_aes_gen_cbcdec_keys v_dc;
  const br_block_cbcenc_class **ec;
  const br_block_cbcdec_class **dc;

  ec = &v_ec.vtable;
  dc = &v_dc.vtable;
  //key_len = hextobin(key, KAT_AES_key);
  for (int i = 0; i < 32; i++) {
    key[i] = (unsigned char) 42;
  }
  key_len = 16;
  hextobin(plain, KAT_AES_plain);
  hextobin(cipher, KAT_AES_cipher);
  ve->init(ec, key, key_len);
  memcpy(buf, plain, sizeof plain);
  memset(iv, 0, sizeof iv);
  ve->run(ec, iv, buf, sizeof buf);
  vd->init(dc, key, key_len);
  memset(iv, 0, sizeof iv);
  vd->run(dc, iv, buf, sizeof buf);

}

static void
test_AES_ct(void)
{
	test_AES_generic("AES_ct",
                   &br_aes_ct_cbcenc_vtable,
                   &br_aes_ct_cbcdec_vtable,
                   &br_aes_ct_ctr_vtable,
                   1, 1);
}

int
main(int argc, char* argv[]) {
  if (argc != 2) {
    printf("Usage: %s <number of tests>\n", argv[0]);
    return -1;
  }
  int n = atoi(argv[1]);
  for (int i = 0; i < n; i++)
    test_AES_ct();
  return 0;
}
