/* Valgrind client-request bridge for CompCert-built PERK objects. */

#include <stddef.h>

#include <valgrind/memcheck.h>

void perk_timecop_unpoison(void *address, size_t length) {
    (void)VALGRIND_MAKE_MEM_DEFINED(address, length);
}
