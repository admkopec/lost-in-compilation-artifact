#ifndef MASKED_FALCON_CT_H
#define MASKED_FALCON_CT_H

#include <stddef.h>

/*
 * Independent masks are declassified immediately after generation.  This
 * does not declassify the sensitive value represented by the complete set of
 * shares.  Sampler randomness uses a different API and stays poisoned.
 */
#if defined MASKED_FALCON_CT_TESTING
#include "poison.h"
#define MASKED_FALCON_CT_SECRET(ptr, len)       poison((ptr), (len))
#define MASKED_FALCON_CT_PUBLIC(ptr, len)       unpoison((ptr), (len))
#define MASKED_FALCON_CT_INDEPENDENT_MASK(ptr, len) \
	unpoison((ptr), (len))
#if defined MASKED_FALCON_CT_ALLOW_REJECTION_LEAKAGE
#define MASKED_FALCON_CT_REJECTION(ptr, len)    unpoison((ptr), (len))
#else
#define MASKED_FALCON_CT_REJECTION(ptr, len) \
	do { (void)(ptr); (void)(len); } while (0)
#endif
#else
#define MASKED_FALCON_CT_SECRET(ptr, len) \
	do { (void)(ptr); (void)(len); } while (0)
#define MASKED_FALCON_CT_PUBLIC(ptr, len) \
	do { (void)(ptr); (void)(len); } while (0)
#define MASKED_FALCON_CT_INDEPENDENT_MASK(ptr, len) \
	do { (void)(ptr); (void)(len); } while (0)
#define MASKED_FALCON_CT_REJECTION(ptr, len) \
	do { (void)(ptr); (void)(len); } while (0)
#endif

#endif
