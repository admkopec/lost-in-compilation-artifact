#define mbedtls_printf printf
#include "sha512.c"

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

int main(void)
{
  unsigned char output[64];

  for(int i = 0; i < 128; i++) {
    input[i] = (unsigned char) 42;
  }

  mbedtls_sha512(input, 128, output, 0);

  return 0;
}
