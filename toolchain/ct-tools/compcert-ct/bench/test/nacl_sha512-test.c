#include <stdlib.h>
#include <stdio.h>
#include "hash_sha512.c"

typedef unsigned char uint8;

unsigned char out[64];
unsigned char in[256];
int inlen = sizeof in - 1U;

void *memcpy(void *dest, void const *src, size_t n)
{
  // Typecast src and dest addresses to (char *)
  uint8 *csrc = (uint8 *)src;
  uint8 *cdest = (uint8 *)dest;

  // Copy contents of src[] to dest[]
  for (int i=0; i<n; i++)
    cdest[i] = csrc[i];
}

void
sodium_memzero(void *const pnt, const size_t len)
{
  memset(pnt, 0U, len);
}

int main(int argc, char* argv[]) {
  if (argc != 2) {
    printf("Usage: %s <number of tests>\n", argv[0]);
    return -1;
  }
  int n = atoi(argv[1]);
  for (int i = 0; i < n; i++)
    crypto_hash_sha512(out, in, inlen);
  return 0;
}
