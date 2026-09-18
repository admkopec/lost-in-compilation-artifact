#include <stdlib.h>
#include "bearssl.h"
#include "inner.h"
#include "des_support.c"
#include "des_ct_cbcenc.c"
#include "des_ct_cbcdec.c"
#include "des_ct.c"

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

static void
test_DES_generic(char *name,
	const br_block_cbcenc_class *ve,
	const br_block_cbcdec_class *vd,
	int with_MC, int with_CBC, int iteration)
{
	size_t u;

  unsigned char key[24];
  unsigned char plain[8];
  unsigned char buf[8];
  unsigned char iv[8];
  size_t key_len;
  br_des_gen_cbcenc_keys v_ec;
  br_des_gen_cbcdec_keys v_dc;
  const br_block_cbcenc_class **ec;
  const br_block_cbcdec_class **dc;

  ec = &v_ec.vtable;
  dc = &v_dc.vtable;
  for (int i = 0; i < 24; i++) {
    key[i] = (unsigned char) (i+iteration);
  }
  key_len = 16;
  for (int i = 0; i < 8; i++) {
    plain[i] = (unsigned char) (i+iteration);
  }
  ve->init(ec, key, key_len);
  memcpy(buf, plain, sizeof plain);
  memset(iv, 0, sizeof iv);
  ve->run(ec, iv, buf, sizeof buf);
  vd->init(dc, key, key_len);
  memset(iv, 0, sizeof iv);
  vd->run(dc, iv, buf, sizeof buf);

}

static void
test_DES_ct(int iteration)
{
	test_DES_generic("DES_ct",
                   &br_des_ct_cbcenc_vtable,
                   &br_des_ct_cbcdec_vtable,
                   1, 1, iteration);
}

int
main(int argc, char* argv[]) {
  if (argc != 2) {
    printf("Usage: %s <number of tests>\n", argv[0]);
    return -1;
  }
  int n = atoi(argv[1]);
  for (int i = 0; i < n; i++)
    test_DES_ct(i);
  return 0;
}
