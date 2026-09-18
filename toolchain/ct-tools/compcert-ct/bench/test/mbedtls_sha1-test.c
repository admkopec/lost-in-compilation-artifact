#define mbedtls_printf printf
#include <stdlib.h>
#include <stdio.h>
#include "sha1.c"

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
}

unsigned char input[128];

void test(int iteration)
{
  unsigned char output[20];

  for(int i = 0; i < 128; i++) {
    input[i] = (unsigned char) (i+iteration);
  }

  mbedtls_sha1(input, 128, output);
}


int main(int argc, char* argv[]) {
  if (argc != 2) {
    printf("Usage: %s <number of tests>\n", argv[0]);
    return -1;
  }
  int n = atoi(argv[1]);
  for (int i = 0; i < n; i++)
    test(i);
  return 0;
}
