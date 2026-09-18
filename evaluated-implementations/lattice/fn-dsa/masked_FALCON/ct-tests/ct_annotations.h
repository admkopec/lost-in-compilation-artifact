#ifndef MASKED_FNDSA_CT_TEST_ANNOTATIONS_H
#define MASKED_FNDSA_CT_TEST_ANNOTATIONS_H

#if defined FNDSA_CT_TESTING
#include "poison.h"
#define CT_SECRET(ptr, len)   poison((ptr), (len))
#define CT_PUBLIC(ptr, len)   unpoison((ptr), (len))
#else
#define CT_SECRET(ptr, len)   do { (void)(ptr); (void)(len); } while (0)
#define CT_PUBLIC(ptr, len)   do { (void)(ptr); (void)(len); } while (0)
#endif

#endif
