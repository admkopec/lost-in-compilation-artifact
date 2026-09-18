#include "hash_sha256.c"
#include <stdio.h>
#include <stdlib.h>

unsigned char out[64];
unsigned char in[256];
int inlen = sizeof in - 1U;

void *memset(void *s, int c, size_t n)
{
  unsigned char* p=s;
  while(n--)
    *p++ = (unsigned char)c;
  return s;
}

void
sodium_memzero(void *const pnt, const size_t len)
{
  memset(pnt, 0U, len);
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


int main(int argc, char* argv[]) {
  if (argc != 2) {
    printf("Usage: %s <number of tests>\n", argv[0]);
    return -1;
  }
  int n = atoi(argv[1]);
  for (int i = 0; i < n; i++)
    crypto_hash_sha256(out, in, inlen);
  return 0;
}
