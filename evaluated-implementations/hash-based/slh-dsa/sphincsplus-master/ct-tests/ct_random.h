#ifndef SLH_CT_RANDOM_H
#define SLH_CT_RANDOM_H

#include <stddef.h>
#include <stdint.h>

int slh_ct_randombytes(uint8_t *out, size_t out_len);
int slh_ct_randombytes_void(void *out, size_t out_len);

#endif

