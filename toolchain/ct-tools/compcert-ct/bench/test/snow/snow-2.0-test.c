/* snow-2.0.c */

/*
 * SNOW 2.0.
 *
 * ECRYPT wrapper around SNOW 2.0 code written by Patrik Ekdahl &
 * Thomas Johansson.
 * see http://www.it.lth.se/cryptology/snow/
 *
 * Author: Christophe De Canni\`ere, K.U.Leuven.
 */

/* ------------------------------------------------------------------------- */

#include <stdio.h>
#include <stdlib.h>
#include "snow.h"
#include "ecrypt-sync.h"
#include "snow2_fast.c"

/* ------------------------------------------------------------------------- */

void ECRYPT_init(void)
{ }

/* ------------------------------------------------------------------------- */

void ECRYPT_keysetup(
  ECRYPT_ctx* ctx,
  const u8* key,
  u32 keysize,
  u32 ivsize)
{
  u32 i;

  for (i = 0; i < keysize / 8; ++i)
    ctx->key[i] = key[i];

  ctx->keysize = keysize;
}

/* ------------------------------------------------------------------------- */

void ECRYPT_ivsetup(
  ECRYPT_ctx* ctx,
  const u8* iv)
{
  snow_loadkey_fast(ctx,
    U8TO32_LITTLE(iv),
    U8TO32_LITTLE(iv + 4),
    U8TO32_LITTLE(iv + 8),
    U8TO32_LITTLE(iv + 12));
}

/* ------------------------------------------------------------------------- */

void ECRYPT_process_bytes(
  int action,
  ECRYPT_ctx* ctx,
  const u8* input,
  u8* output,
  u32 msglen)
{
  u32 i;
  u32 keystream[16];

  for ( ; msglen >= 64; msglen -= 64, input += 64, output += 64)
    {
      snow_keystream_fast(ctx, keystream);

      for (i = 0; i < 16; ++i)
	((u32*)output)[i] = ((u32*)input)[i] ^ U32TO32_LITTLE(keystream[i]);
    }

  if (msglen > 0)
    {
      snow_keystream_fast(ctx, keystream);

      for (i = 0; i < msglen; i ++)
	output[i] = input[i] ^ ((u8*)keystream)[i];
    }
}

/* ------------------------------------------------------------------------- */

#define memset_uchar(tab, val, size)            \
  do {                                          \
    u8 * const d = tab;                         \
    const int max = size;                       \
    const u8 z = val;                           \
    for (int i = 0; i < max; ++i) d[i] = z;     \
  } while(0)

#define ECRYPT_BLOCKLENGTH 64
#define LONG_TEST_STREAM_SIZEB /* 0x20000 */ 0x040
#define TEST_CHUNK 64

#define NONZEROSIZE(s) (((s) <= 0) ? 4 : (s))

#define MAXKEYSIZEB NONZEROSIZE((ECRYPT_KEYSIZE + 7) / 8)
#define MAXIVSIZEB NONZEROSIZE((128 + 7) / 8)

u32 keysize;
u8 key[32];
ECRYPT_ctx ctx;

u8 iv[MAXIVSIZEB];
u8 plaintext[LONG_TEST_STREAM_SIZEB];
u8 ciphertext[LONG_TEST_STREAM_SIZEB];
u8 xored[TEST_CHUNK];
int msglen;
int vector;

void encrypt_and_check()
{
  unsigned int i;

  memset_uchar(ciphertext, 0, sizeof(ciphertext));
  ECRYPT_ivsetup(&ctx, iv);
  ECRYPT_process_bytes(0, &ctx, plaintext, ciphertext, msglen);

}

void test ()
{
  int i, v;

  memset_uchar(plaintext, 0, sizeof(plaintext));
  memset_uchar(ciphertext, 0, sizeof(ciphertext));

  /* check key stream */
  msglen = LONG_TEST_STREAM_SIZEB;

  v = 0;
  for (v = 0; v < 4; v++)
    { for (i = 0; i < sizeof(key); i++)
        { key[i] = (i * 0x53 + v * 5) & 0xFF; }

      for (i = 0; i < sizeof(iv); i++)
        { iv[i] = (i * 0x67 + v * 9 + 13) & 0xFF;}

      encrypt_and_check();
    }

}



int main(int argc, char* argv[]) {
  if (argc != 2) {
    printf("Usage: %s <number of tests>\n", argv[0]);
    return -1;
  }
  int n = atoi(argv[1]);
  for (int i = 0; i < n; i++)
    test();
  return 0;
}
