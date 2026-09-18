# include <stdio.h>
#include <stdlib.h>
#define mbedtls_printf printf
#include "sha256.c"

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
  char *csrc = (char *)src;
  char *cdest = (char *)dest;

  // Copy contents of src[] to dest[]
  for (int i=0; i<n; i++)
    cdest[i] = csrc[i];

  return dest;
}

unsigned char test_input[128];

int main(int argc, char* argv[]) {

  if (argc != 2) {
    printf("Usage: %s <number of tests>\n", argv[0]);
    return -1;
  }
  int n = atoi(argv[1]);
  for (int k = 0; k < n; k++) {
    unsigned char sha256sum[32];

    for(int i = 0; i < 128; i++) {
      test_input[i] = (unsigned char) (i+k);
    }

    mbedtls_sha256(test_input, 128, sha256sum, 0);
  }

  return 0;
}
