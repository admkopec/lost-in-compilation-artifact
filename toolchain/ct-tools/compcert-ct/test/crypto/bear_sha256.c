#include "bearssl.h"
#include "inner.h"
#include "dec32be.c"
#include "enc32be.c"
#include "sha2small.c"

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


int main(void) {
  br_sha256_context mc;
  size_t n = 1024;
  char data[1024];
  unsigned char res[br_sha256_SIZE];

  for (int i = 0; i < n; i++) {
    data[i] = (unsigned char) 42;
  }

  br_sha256_init(&mc);
  br_sha256_update(&mc, data, n);
  br_sha256_out(&mc, res);

  return 0;
}
