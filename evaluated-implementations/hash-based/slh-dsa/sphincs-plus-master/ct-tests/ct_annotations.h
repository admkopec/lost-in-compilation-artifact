#pragma once

#if defined(SLH_CT_TESTING) && !defined(SLH_CT_NO_VALGRIND)
#include "poison.h"
#define SLH_CT_SECRET(ptr, len) poison((ptr), (len))
#define SLH_CT_PUBLIC(ptr, len) unpoison((ptr), (len))
#else
#define SLH_CT_SECRET(ptr, len) ((void)(ptr), (void)(len))
#define SLH_CT_PUBLIC(ptr, len) ((void)(ptr), (void)(len))
#endif
