#include <stdlib.h>
#include "valgrind.h"

volatile int storage;

void storage_init(char c)
{
  storage = 100/(1|c);
}

int main()
{
  char *x = malloc(1);
  VALGRIND_CLO_CHANGE("--variable-latency-errors=yes");
  storage_init(x[0]);
  free(x);
  return 0;
}
