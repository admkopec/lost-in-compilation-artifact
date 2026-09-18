#include <stdlib.h>
#include <stdio.h>
#include "stream_chacha20_ref.c"

unsigned char key[crypto_stream_chacha20_KEYBYTES];
unsigned char nonce[crypto_stream_chacha20_NONCEBYTES];
unsigned char out[256];

void *memcpy(void *dest, void const *src, size_t n)
{
  // Typecast src and dest addresses to (char *)
  char *csrc = (char *)src;
  char *cdest = (char *)dest;

  // Copy contents of src[] to dest[]
  for (int i=0; i<n; i++)
    cdest[i] = csrc[i];
}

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

int main(int argc, char* argv[]) {
  if (argc != 2) {
    printf("Usage: %s <number of tests>\n", argv[0]);
    return -1;
  }
  int n = atoi(argv[1]);
  for (int i = 0; i < n; i++)
    crypto_stream_chacha20_ref(out, sizeof out, nonce, key);
  return 0;
}
